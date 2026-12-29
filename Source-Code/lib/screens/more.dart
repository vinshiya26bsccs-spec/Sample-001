import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/store.dart';
import '../core/widgets.dart';
import 'family.dart';
import 'notes_photos.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    Widget tile(IconData icon, String title, String subtitle, VoidCallback onTap) => ListTile(
          leading: CircleAvatar(child: Icon(icon, size: 20)),
          title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: onTap,
        );
    return ListView(children: [
      Card(margin: const EdgeInsets.all(16), child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
        MemberAvatar(emoji: s.me?.emoji ?? '🧑', name: s.me?.name ?? '?', radius: 28),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.me?.name ?? 'Family member', style: Theme.of(context).textTheme.titleLarge),
          Text('${s.me?.role ?? ''} • ${s.workspaceName}'),
          Text('Code ${s.workspaceCode}'),
        ])),
      ]))),
      tile(Icons.group, 'Family & roles', '${s.members.length} members • invites & profiles', () => _push(context, const FamilyScreen())),
      tile(Icons.note_alt_outlined, 'Notes & announcements', '${s.notes.length} notes', () => _push(context, const NotesScreen())),
      tile(Icons.photo_library_outlined, 'Photo gallery', '${s.photos.length} photos • ${s.albums.length} albums', () => _push(context, const PhotosScreen())),
      tile(Icons.notifications_outlined, 'Notifications', s.unread == 0 ? 'All caught up' : '${s.unread} unread', () => _push(context, const NotificationsScreen())),
      tile(Icons.search, 'Global search', 'Events, chores, shopping, notes, members', () => _push(context, const SearchScreen())),
      tile(Icons.sync, 'Backup & sync (offline)', '${s.pendingChanges} change(s) since last backup${s.lastBackupAt == null ? '' : ' • last ${fmtDay(s.lastBackupAt!)}'}', () => _push(context, const BackupScreen())),
      tile(Icons.settings_outlined, 'Settings & appearance', 'Theme, profile, about', () => _push(context, const SettingsScreen())),
      const Padding(padding: EdgeInsets.all(16), child: Text('Family Hub Board works fully offline on this device. Use Backup & sync to export/import your workspace JSON between phones.', style: TextStyle(fontSize: 13))),
    ]);
  }
  void _push(BuildContext context, Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}
class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), actions: [
        TextButton(onPressed: () { s.markAllRead(); }, child: const Text('Mark all read', style: TextStyle(color: Colors.white))),
      ]),
      body: s.notifications.isEmpty
          ? const EmptyState(icon: Icons.notifications_none, title: 'No notifications yet', subtitle: 'Event reminders, completed chores and new notes will appear here — and as system notifications when scheduled.')
          : ListView.builder(itemCount: s.notifications.length, itemBuilder: (_, i) {
              final n = s.notifications[i];
              return ListTile(
                leading: Icon(n.read ? Icons.notifications_none : Icons.notifications_active, color: n.read ? null : Theme.of(context).colorScheme.primary),
                title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.normal : FontWeight.bold)),
                subtitle: Text('${n.body}\n${fmtDay(n.at)} ${fmtTime(n.at)}'),
              );
            }),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}
class _SearchScreenState extends State<SearchScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final q = _q.trim().toLowerCase();
    final results = <Widget>[];
    if (q.isNotEmpty) {
      for (final e in s.events) { if (e.title.toLowerCase().contains(q) || e.location.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.event), title: Text(e.title), subtitle: Text('Event • ${fmtDay(e.start)} ${fmtTime(e.start)}'))); }
      for (final c in s.chores) { if (c.title.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.check_circle_outline), title: Text(c.title), subtitle: Text('Chore • ${s.memberName(c.assignedTo)} • due ${fmtDate(c.due)}${c.done ? ' • done' : ''}'))); }
      for (final l in s.shopLists) { for (final i in l.items) { if (i.name.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.shopping_cart), title: Text(i.name), subtitle: Text('Shopping • ${l.name} • ${i.category}'))); } }
      for (final n in s.notes) { if (n.title.toLowerCase().contains(q) || n.body.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.note_outlined), title: Text(n.title), subtitle: Text('Note • ${n.kind}'))); }
      for (final m in s.members) { if (m.name.toLowerCase().contains(q) || m.role.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.person_outline), title: Text(m.name), subtitle: Text('Member • ${m.role}'))); }
      for (final p in s.photos) { if (p.caption.toLowerCase().contains(q)) results.add(ListTile(leading: const Icon(Icons.photo_outlined), title: Text(p.caption), subtitle: Text('Photo • ${fmtDay(p.takenAt)}'))); }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Search family hub')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: TextField(autofocus: true, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search everything', hintText: 'Try “dinner”, “milk”, “Mia”…'), onChanged: (v) => setState(() => _q = v))),
        Expanded(child: q.isEmpty
            ? const EmptyState(icon: Icons.search, title: 'Search across your family hub', subtitle: 'Events, chores, shopping items, notes, members and photo captions.')
            : results.isEmpty
                ? EmptyState(icon: Icons.search_off, title: 'No results for “$_q”')
                : ListView(children: results)),
      ]),
    );
  }
}

class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & sync')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Icon(Icons.cloud_off_outlined, size: 56),
        const SizedBox(height: 12),
        Text('Offline-first storage', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('All data is stored locally on this device (SharedPreferences) and saved instantly after every change — the app works with no connection. There is no cloud server in this build, so ${s.pendingChanges} change(s) are “pending” until you export a backup. Export copies your whole workspace as JSON; paste it into Import on another phone with Family Hub Board to continue there.'),
        const SizedBox(height: 16),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Workspace: ${s.workspaceName}'),
          Text('Invite code: ${s.workspaceCode}'),
          Text('Members: ${s.members.length} • Events: ${s.events.length} • Chores: ${s.chores.length} • Photos: ${s.photos.length}'),
          Text('Pending changes: ${s.pendingChanges}'),
          Text('Last backup: ${s.lastBackupAt == null ? 'never' : '${fmtDay(s.lastBackupAt!)} ${fmtTime(s.lastBackupAt!)}'}'),
        ]))),
        const SizedBox(height: 16),
        FilledButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: s.exportBackup())); s.markSynced(); if (context.mounted) snack(context, 'Backup JSON copied to clipboard and marked synced'); }, icon: const Icon(Icons.upload), label: const Text('Export backup (copy JSON)')),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => _import(context), icon: const Icon(Icons.download), label: const Text('Import backup (paste JSON)')),
        const SizedBox(height: 8),
        TextButton(onPressed: () async { await s.markSynced(); if (context.mounted) snack(context, 'Marked synced (local save confirmed)'); }, child: const Text('Mark as synced')),
      ]),
    );
  }
  Future<void> _import(BuildContext context) async {
    final s = context.store;
    final c = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Import workspace backup'),
      content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Paste a Family Hub backup JSON. This replaces the current workspace on this device.'),
        const SizedBox(height: 12),
        TextField(controller: c, maxLines: 8, decoration: const InputDecoration(labelText: 'Backup JSON')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Import'))],
    ));
    if (ok == true) {
      final success = s.importBackup(c.text);
      if (context.mounted) snack(context, success ? 'Backup imported — workspace restored' : 'Import failed: invalid Family Hub backup JSON');
    }
    c.dispose();
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        const SectionHeader(title: 'Appearance'),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 8, children: [
          for (var i = 0; i < 3; i++)
            ChoiceChip(label: Text(const ['System', 'Light', 'Dark'][i]), selected: s.themeModeIndex == i, onSelected: (_) => s.setThemeMode(i)),
        ])),
        const SectionHeader(title: 'Privacy & security'),
        const ListTile(leading: Icon(Icons.lock_outline), title: Text('Local-only data'), subtitle: Text('No account, no tracking, no server. Data never leaves this device unless you export a backup yourself. Keep your backup JSON private — it contains your whole workspace, including photos (encoded).')),
        const ListTile(leading: Icon(Icons.shield_outlined), title: Text('Roles'), subtitle: Text('Admins manage members and content; Members contribute; Children see family content with simpler access. Role checks are enforced in this app\'s UI.')),
        const SectionHeader(title: 'About'),
        const ListTile(leading: Icon(Icons.info_outline), title: Text('Family Hub Board 1.0.0'), subtitle: Text('A shared family calendar, chores, shopping, notes and photos — offline-first for Android.')),
      ]),
    );
  }
}
