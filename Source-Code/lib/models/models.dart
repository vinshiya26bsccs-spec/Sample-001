import 'dart:math';

final _rng = Random();
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${_rng.nextInt(1 << 32).toRadixString(16)}';

DateTime parseDate(Object? v, [DateTime? fallback]) {
  if (v is String) return DateTime.tryParse(v) ?? fallback ?? DateTime.now();
  return fallback ?? DateTime.now();
}

class Member {
  String id, name, role, emoji, color;
  Member({required this.id, required this.name, required this.role, this.emoji = '👨', this.color = '#FF6B6B'});
  factory Member.fromJson(Map<String, dynamic> j) => Member(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Member',
        role: j['role'] as String? ?? 'Member',
        emoji: j['emoji'] as String? ?? '👨',
        color: j['color'] as String? ?? '#FF6B6B',
      );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'role': role, 'emoji': emoji, 'color': color};
  Member copy() => Member(id: id, name: name, role: role, emoji: emoji, color: color);
  bool get isAdmin => role == 'Admin';
}

class CalEvent {
  String id, title, notes, location, memberId, category;
  DateTime start, end;
  int reminderMinutes;
  CalEvent({required this.id, required this.title, this.notes = '', this.location = '', required this.memberId, this.category = 'Family', required this.start, required this.end, this.reminderMinutes = 60});
  factory CalEvent.fromJson(Map<String, dynamic> j) => CalEvent(
        id: j['id'] as String, title: j['title'] as String? ?? '',
        notes: j['notes'] as String? ?? '', location: j['location'] as String? ?? '',
        memberId: j['memberId'] as String? ?? '', category: j['category'] as String? ?? 'Family',
        start: parseDate(j['start']), end: parseDate(j['end']),
        reminderMinutes: (j['reminderMinutes'] as num?)?.toInt() ?? 60,
      );
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'notes': notes, 'location': location, 'memberId': memberId, 'category': category, 'start': start.toIso8601String(), 'end': end.toIso8601String(), 'reminderMinutes': reminderMinutes};
}

class Chore {
  String id, title, notes, assignedTo, recurrence, priority;
  DateTime due;
  bool done;
  Chore({required this.id, required this.title, this.notes = '', required this.assignedTo, this.recurrence = 'None', this.priority = 'Medium', required this.due, this.done = false});
  factory Chore.fromJson(Map<String, dynamic> j) => Chore(
        id: j['id'] as String, title: j['title'] as String? ?? '', notes: j['notes'] as String? ?? '',
        assignedTo: j['assignedTo'] as String? ?? '', recurrence: j['recurrence'] as String? ?? 'None',
        priority: j['priority'] as String? ?? 'Medium', due: parseDate(j['due']), done: j['done'] as bool? ?? false,
      );
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'notes': notes, 'assignedTo': assignedTo, 'recurrence': recurrence, 'priority': priority, 'due': due.toIso8601String(), 'done': done};
  Chore nextOccurrence() {
    var d = due;
    switch (recurrence) {
      case 'Daily': d = d.add(const Duration(days: 1)); break;
      case 'Weekly': d = d.add(const Duration(days: 7)); break;
      case 'Monthly': d = DateTime(d.year, d.month + 1, d.day, d.hour, d.minute); break;
      default: break;
    }
    return Chore(id: newId(), title: title, notes: notes, assignedTo: assignedTo, recurrence: recurrence, priority: priority, due: d);
  }
}

class ChoreHistory {
  String id, choreTitle, memberId;
  DateTime completedAt;
  ChoreHistory({required this.id, required this.choreTitle, required this.memberId, required this.completedAt});
  factory ChoreHistory.fromJson(Map<String, dynamic> j) => ChoreHistory(id: j['id'] as String, choreTitle: j['title'] as String? ?? '', memberId: j['memberId'] as String? ?? '', completedAt: parseDate(j['at']));
  Map<String, dynamic> toJson() => {'id': id, 'title': choreTitle, 'memberId': memberId, 'at': completedAt.toIso8601String()};
}

class ShopItem {
  String id, name, category, addedBy;
  int qty;
  bool bought;
  ShopItem({required this.id, required this.name, this.category = 'General', this.qty = 1, this.bought = false, this.addedBy = ''});
  factory ShopItem.fromJson(Map<String, dynamic> j) => ShopItem(id: j['id'] as String, name: j['name'] as String? ?? '', category: j['category'] as String? ?? 'General', qty: (j['qty'] as num?)?.toInt() ?? 1, bought: j['bought'] as bool? ?? false, addedBy: j['addedBy'] as String? ?? '');
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'category': category, 'qty': qty, 'bought': bought, 'addedBy': addedBy};
}

class ShopList {
  String id, name;
  List<ShopItem> items;
  ShopList({required this.id, required this.name, List<ShopItem>? items}) : items = items ?? [];
  factory ShopList.fromJson(Map<String, dynamic> j) => ShopList(id: j['id'] as String, name: j['name'] as String? ?? 'List', items: ((j['items'] as List?) ?? []).map((e) => ShopItem.fromJson(Map<String, dynamic>.from(e as Map))).toList());
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'items': items.map((e) => e.toJson()).toList()};
}

class Note {
  String id, title, body, authorId, kind;
  bool pinned;
  DateTime updatedAt;
  Note({required this.id, required this.title, required this.body, required this.authorId, this.kind = 'Note', this.pinned = false, required this.updatedAt});
  factory Note.fromJson(Map<String, dynamic> j) => Note(id: j['id'] as String, title: j['title'] as String? ?? '', body: j['body'] as String? ?? '', authorId: j['authorId'] as String? ?? '', kind: j['kind'] as String? ?? 'Note', pinned: j['pinned'] as bool? ?? false, updatedAt: parseDate(j['updatedAt']));
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'authorId': authorId, 'kind': kind, 'pinned': pinned, 'updatedAt': updatedAt.toIso8601String()};
}

class Album {
  String id, name;
  Album({required this.id, required this.name});
  factory Album.fromJson(Map<String, dynamic> j) => Album(id: j['id'] as String, name: j['name'] as String? ?? 'Album');
  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Photo {
  String id, albumId, caption, base64Data;
  DateTime takenAt;
  Photo({required this.id, required this.albumId, required this.caption, required this.base64Data, required this.takenAt});
  factory Photo.fromJson(Map<String, dynamic> j) => Photo(id: j['id'] as String, albumId: j['albumId'] as String? ?? '', caption: j['caption'] as String? ?? '', base64Data: j['data'] as String? ?? '', takenAt: parseDate(j['takenAt']));
  Map<String, dynamic> toJson() => {'id': id, 'albumId': albumId, 'caption': caption, 'data': base64Data, 'takenAt': takenAt.toIso8601String()};
}

class AppNotification {
  String id, title, body, kind;
  DateTime at;
  bool read;
  AppNotification({required this.id, required this.title, required this.body, this.kind = 'info', required this.at, this.read = false});
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(id: j['id'] as String, title: j['title'] as String? ?? '', body: j['body'] as String? ?? '', kind: j['kind'] as String? ?? 'info', at: parseDate(j['at']), read: j['read'] as bool? ?? false);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'kind': kind, 'at': at.toIso8601String(), 'read': read};
}
