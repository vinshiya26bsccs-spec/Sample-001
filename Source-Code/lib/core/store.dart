import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import 'notify.dart';

const _key = 'family_hub_v1';

/// Offline-first store. All data lives in one JSON document in
/// SharedPreferences (local persistence). "Sync" = the document is saved
/// locally on every mutation; a manual backup export/import (JSON via
/// clipboard) is how a workspace moves between devices — there is no cloud
/// server in this build (see README "Backend limitations").
class AppStore extends ChangeNotifier {
  bool loaded = false;
  bool onboarded = false;
  String workspaceName = 'My Family';
  String workspaceCode = '';
  String currentMemberId = '';
  int themeModeIndex = 0; // 0 system, 1 light, 2 dark
  int localOnlySeed = 0;
  int pendingChanges = 0;
  DateTime? lastBackupAt;

  List<Member> members = [];
  List<CalEvent> events = [];
  List<Chore> chores = [];
  List<ChoreHistory> history = [];
  List<ShopList> shopLists = [];
  List<Note> notes = [];
  List<Album> albums = [];
  List<Photo> photos = [];
  List<AppNotification> notifications = [];

  Member? get me {
    for (final m in members) { if (m.id == currentMemberId) return m; }
    return members.isEmpty ? null : members.first;
  }
  String memberName(String id) {
    for (final m in members) { if (m.id == id) return m.name; }
    return 'Family';
  }
  int get unread => notifications.where((n) => !n.read).length;

  // ---------- persistence ----------
  Map<String, dynamic> toJson() => {
        'onboarded': onboarded, 'workspaceName': workspaceName, 'workspaceCode': workspaceCode,
        'currentMemberId': currentMemberId, 'themeModeIndex': themeModeIndex,
        'pendingChanges': pendingChanges,
        'lastBackupAt': lastBackupAt?.toIso8601String(),
        'members': members.map((e) => e.toJson()).toList(),
        'events': events.map((e) => e.toJson()).toList(),
        'chores': chores.map((e) => e.toJson()).toList(),
        'history': history.map((e) => e.toJson()).toList(),
        'shopLists': shopLists.map((e) => e.toJson()).toList(),
        'notes': notes.map((e) => e.toJson()).toList(),
        'albums': albums.map((e) => e.toJson()).toList(),
        'photos': photos.map((e) => e.toJson()).toList(),
        'notifications': notifications.map((e) => e.toJson()).toList(),
      };

  void fromJson(Map<String, dynamic> j) {
    onboarded = j['onboarded'] as bool? ?? false;
    workspaceName = j['workspaceName'] as String? ?? 'My Family';
    workspaceCode = j['workspaceCode'] as String? ?? '';
    currentMemberId = j['currentMemberId'] as String? ?? '';
    themeModeIndex = (j['themeModeIndex'] as num?)?.toInt() ?? 0;
    pendingChanges = (j['pendingChanges'] as num?)?.toInt() ?? 0;
    lastBackupAt = j['lastBackupAt'] == null ? null : DateTime.tryParse(j['lastBackupAt'].toString());
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
        ((j[k] as List?) ?? []).map((e) => f(Map<String, dynamic>.from(e as Map))).toList();
    members = list('members', Member.fromJson);
    events = list('events', CalEvent.fromJson);
    chores = list('chores', Chore.fromJson);
    history = list('history', ChoreHistory.fromJson);
    shopLists = list('shopLists', ShopList.fromJson);
    notes = list('notes', Note.fromJson);
    albums = list('albums', Album.fromJson);
    photos = list('photos', Photo.fromJson);
    notifications = list('notifications', AppNotification.fromJson);
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) {
        _seed();
      } else {
        fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (members.isEmpty) _seed();
      }
    } catch (_) {
      _seed();
    }
    loaded = true;
    await _save();
    _rescheduleAll();
    notifyListeners();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(toJson()));
    } catch (_) {}
  }

  /// Persist + bump the offline outbox counter. Every mutation goes here.
  Future<void> commit() async {
    pendingChanges++;
    await _save();
    notifyListeners();
  }

  void pushNotification(String title, String body, {String kind = 'info', bool systemShow = false}) {
    notifications.insert(0, AppNotification(id: newId(), title: title, body: body, kind: kind, at: DateTime.now()));
    if (notifications.length > 100) notifications = notifications.sublist(0, 100);
    if (systemShow) NotifyService.showNow(title, body);
  }

  void _rescheduleAll() {
    for (final e in events) {
      NotifyService.schedule('ev-${e.id}', e.title, '${e.location.isEmpty ? '' : '${e.location} • '}Starts ${fmtTime(e.start)}', e.start.subtract(Duration(minutes: e.reminderMinutes)));
    }
    for (final c in chores.where((c) => !c.done)) {
      NotifyService.schedule('ch-${c.id}', 'Chore due: ${c.title}', 'Assigned to ${memberName(c.assignedTo)}', DateTime(c.due.year, c.due.month, c.due.day, 9));
    }
  }

  // ---------- seed (first run only) ----------
  void _seed() {
    final now = DateTime.now();
    final alex = Member(id: newId(), name: 'Alex', role: 'Admin', emoji: '🧑', color: '#FF6B6B');
    final sam = Member(id: newId(), name: 'Sam', role: 'Member', emoji: '👩', color: '#4ECDC4');
    final mia = Member(id: newId(), name: 'Mia', role: 'Child', emoji: '👧', color: '#FFA62B');
    final jordan = Member(id: newId(), name: 'Jordan', role: 'Member', emoji: '👦', color: '#6C8CFF');
    members = [alex, sam, mia, jordan];
    currentMemberId = alex.id;
    workspaceName = 'The Thompson Family';
    workspaceCode = _makeCode();
    final albumId = newId();
    albums = [Album(id: albumId, name: 'Family Moments')];
    events = [
      CalEvent(id: newId(), title: 'Family dinner', notes: 'Pasta night', location: 'Home', memberId: sam.id, category: 'Food', start: now.add(const Duration(days: 1, hours: 3)), end: now.add(const Duration(days: 1, hours: 5))),
      CalEvent(id: newId(), title: 'Mia’s football game', location: 'Riverside Park', memberId: mia.id, category: 'Sport', start: now.add(const Duration(days: 3, hours: 2)), end: now.add(const Duration(days: 3, hours: 4))),
      CalEvent(id: newId(), title: 'Dentist appointment', location: 'Smile Clinic', memberId: alex.id, category: 'Health', start: now.add(const Duration(days: 5, hours: 1)), end: now.add(const Duration(days: 5, hours: 2))),
    ];
    chores = [
      Chore(id: newId(), title: 'Wash the dishes', assignedTo: mia.id, recurrence: 'Daily', priority: 'Medium', due: now),
      Chore(id: newId(), title: 'Take out the trash', assignedTo: jordan.id, recurrence: 'Weekly', priority: 'Low', due: now.add(const Duration(days: 2))),
      Chore(id: newId(), title: 'Vacuum living room', assignedTo: sam.id, recurrence: 'Weekly', priority: 'High', due: now.add(const Duration(days: 1))),
      Chore(id: newId(), title: 'Water the plants', assignedTo: alex.id, recurrence: 'None', priority: 'Low', due: now.subtract(const Duration(days: 1))),
    ];
    shopLists = [
      ShopList(id: newId(), name: 'Weekly groceries', items: [
        ShopItem(id: newId(), name: 'Milk', category: 'Dairy', qty: 2, addedBy: sam.id),
        ShopItem(id: newId(), name: 'Eggs', category: 'Dairy', qty: 1, addedBy: alex.id),
        ShopItem(id: newId(), name: 'Bread', category: 'Bakery', qty: 1, addedBy: jordan.id),
        ShopItem(id: newId(), name: 'Apples', category: 'Produce', qty: 6, addedBy: mia.id),
      ]),
      ShopList(id: newId(), name: 'Household', items: [
        ShopItem(id: newId(), name: 'Dish soap', category: 'Cleaning', qty: 1, addedBy: sam.id),
      ]),
    ];
    notes = [
      Note(id: newId(), title: 'Welcome to Family Hub!', body: 'Create a workspace, add events and chores, build shopping lists together, and keep family photos in albums. Everything works offline on this device; export a backup from More → Backup & sync to move data to another phone.', authorId: alex.id, kind: 'Announcement', pinned: true, updatedAt: now),
      Note(id: newId(), title: 'Weekend plan', body: 'Park on Saturday morning, then lunch at Grandma’s. Bring Mia’s football kit.', authorId: sam.id, kind: 'Note', updatedAt: now),
    ];
    photos = [];
    history = [];
    notifications = [
      AppNotification(id: newId(), title: 'Welcome to Family Hub Board', body: 'Your offline family workspace is ready. Tap More to invite family members.', kind: 'info', at: now),
    ];
  }

  String _makeCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  // ---------- workspace / members ----------
  Future<void> completeOnboarding(String yourName, String familyName) async {
    final me = Member(id: newId(), name: yourName.trim(), role: 'Admin', emoji: '🧑');
    members = [me];
    currentMemberId = me.id;
    workspaceName = familyName.trim();
    workspaceCode = _makeCode();
    onboarded = true;
    albums = [Album(id: newId(), name: 'Family Moments')];
    pushNotification('Workspace created', '“$workspaceName” is ready. Share code $workspaceCode with family to invite them.');
    await commit();
  }

  /// Returns error message or null on success. Joining with the code of the
  /// workspace already on this device adds the new member locally; joining a
  /// different workspace requires importing its backup first (see README).
  String? joinWithCode(String code, String name, String role) {
    if (code.trim().toUpperCase() != workspaceCode.toUpperCase()) {
      return 'That code does not match the workspace on this device. Ask the family admin for a backup export, import it, then join with the code.';
    }
    members.add(Member(id: newId(), name: name.trim(), role: role, emoji: role == 'Child' ? '🧒' : '👤'));
    pushNotification('New member joined', '$name joined $workspaceName as $role.');
    commit();
    return null;
  }

  Future<void> setCurrentMember(String id) async { currentMemberId = id; await commit(); }
  Future<void> updateMember(Member m) async {
    final i = members.indexWhere((e) => e.id == m.id);
    if (i >= 0) members[i] = m;
    await commit();
  }
  Future<void> removeMember(String id) async {
    members.removeWhere((e) => e.id == id);
    if (currentMemberId == id && members.isNotEmpty) currentMemberId = members.first.id;
    pushNotification('Member removed', '${memberName(id)} was removed from the workspace.');
    await commit();
  }

  // ---------- events ----------
  Future<void> addEvent(CalEvent e) async {
    events.add(e);
    pushNotification('Event added', '${e.title} • ${fmtDate(e.start)} ${fmtTime(e.start)}');
    await commit();
    NotifyService.schedule('ev-${e.id}', e.title, e.location, e.start.subtract(Duration(minutes: e.reminderMinutes)));
  }
  Future<void> updateEvent(CalEvent e) async {
    final i = events.indexWhere((x) => x.id == e.id);
    if (i >= 0) events[i] = e;
    await commit();
    NotifyService.schedule('ev-${e.id}', e.title, e.location, e.start.subtract(Duration(minutes: e.reminderMinutes)));
  }
  Future<void> deleteEvent(String id) async {
    events.removeWhere((e) => e.id == id);
    await commit();
    NotifyService.cancel('ev-$id');
  }

  // ---------- chores ----------
  Future<void> addChore(Chore c) async { chores.add(c); await commit(); NotifyService.schedule('ch-${c.id}', 'Chore due: ${c.title}', 'Assigned to ${memberName(c.assignedTo)}', DateTime(c.due.year, c.due.month, c.due.day, 9)); }
  Future<void> updateChore(Chore c) async { final i = chores.indexWhere((x) => x.id == c.id); if (i >= 0) chores[i] = c; await commit(); }
  Future<void> deleteChore(String id) async { chores.removeWhere((c) => c.id == id); await commit(); NotifyService.cancel('ch-$id'); }

  Future<void> completeChore(Chore c) async {
    c.done = true;
    history.insert(0, ChoreHistory(id: newId(), choreTitle: c.title, memberId: c.assignedTo, completedAt: DateTime.now()));
    pushNotification('Chore completed', '${c.title} — done by ${memberName(c.assignedTo)}.', kind: 'chore');
    if (c.recurrence != 'None') {
      final next = c.nextOccurrence();
      chores.add(next);
      NotifyService.schedule('ch-${next.id}', 'Chore due: ${next.title}', 'Assigned to ${memberName(next.assignedTo)}', DateTime(next.due.year, next.due.month, next.due.day, 9));
    }
    await commit();
    NotifyService.cancel('ch-${c.id}');
  }
  Future<void> reopenChore(Chore c) async { c.done = false; await commit(); }

  // ---------- shopping / notes / photos ----------
  Future<void> addShopList(String name) async { shopLists.add(ShopList(id: newId(), name: name)); await commit(); }
  Future<void> addShopItem(String listId, ShopItem item) async {
    shopLists.firstWhere((l) => l.id == listId).items.add(item);
    await commit();
  }
  Future<void> saveNote(Note n, {bool isNew = false}) async {
    if (isNew) { notes.insert(0, n); } else { final i = notes.indexWhere((x) => x.id == n.id); if (i >= 0) notes[i] = n; }
    pushNotification(isNew ? 'Note added' : 'Note updated', n.title, kind: 'note');
    await commit();
  }
  Future<void> deleteNote(String id) async { notes.removeWhere((n) => n.id == id); await commit(); }
  Future<void> addAlbum(String name) async { albums.add(Album(id: newId(), name: name)); await commit(); }
  Future<void> deleteAlbum(String id) async {
    albums.removeWhere((a) => a.id == id);
    photos.removeWhere((p) => p.albumId == id);
    await commit();
  }
  Future<void> addPhoto(Photo p) async { photos.insert(0, p); await commit(); }
  Future<void> deletePhoto(String id) async { photos.removeWhere((p) => p.id == id); await commit(); }

  // ---------- notifications / theme / sync ----------
  Future<void> markAllRead() async { for (final n in notifications) { n.read = true; } await commit(); }
  Future<void> setThemeMode(int i) async { themeModeIndex = i; await _save(); notifyListeners(); }

  String exportBackup() {
    lastBackupAt = DateTime.now();
    return jsonEncode(toJson());
  }
  bool importBackup(String raw) {
    try {
      final j = jsonDecode(raw.trim()) as Map<String, dynamic>;
      if (!j.containsKey('members')) return false;
      fromJson(j);
      pendingChanges = 0;
      loaded = true;
      _save();
      notifyListeners();
      return true;
    } catch (_) { return false; }
  }
  Future<void> markSynced() async { pendingChanges = 0; lastBackupAt = DateTime.now(); await _save(); notifyListeners(); }
}

String fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
String fmtTime(DateTime d) {
  final h = d.hour.toString().padLeft(2, '0');
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m';
}
String fmtDay(DateTime d) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${days[d.weekday - 1]} ${d.day} ${months[d.month - 1]}';
}
