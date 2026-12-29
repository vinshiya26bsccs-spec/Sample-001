import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../core/widgets.dart';
import '../models/models.dart';

class HomeScreen extends StatelessWidget {
  final void Function(int tab) goTab;
  const HomeScreen({super.key, required this.goTab});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final now = DateTime.now();
    final todayEvents = s.events.where((e) => isSameDay(e.start, now)).toList()..sort((a, b) => a.start.compareTo(b.start));
    final upcoming = s.events.where((e) => e.start.isAfter(now)).toList()..sort((a, b) => a.start.compareTo(b.start));
    final dueToday = s.chores.where((c) => !c.done && isSameDay(c.due, now)).toList();
    final overdue = s.chores.where((c) => !c.done && c.due.isBefore(DateTime(now.year, now.month, now.day))).toList();
    final openShop = s.shopLists.fold<int>(0, (a, l) => a + l.items.where((i) => !i.bought).length);
    final pinned = s.notes.where((n) => n.pinned).toList();

    return ListView(
      children: [
        Container(
          decoration: const BoxDecoration(gradient: brandGradient),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('👋 Hello, ${s.me?.name ?? 'there'}!', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(s.workspaceName, style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 6),
            Text('${fmtDay(now)} • ${s.members.length} family members • ${s.pendingChanges} unsynced change(s)',
                style: const TextStyle(color: Colors.white)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(spacing: 10, runSpacing: 10, children: [
            _quick(context, Icons.event, 'Add event', () => goTab(1)),
            _quick(context, Icons.check_circle, 'Add chore', () => goTab(2)),
            _quick(context, Icons.shopping_cart, 'Shopping ($openShop)', () => goTab(3)),
            _quick(context, Icons.photo_library, 'Photos', () => goTab(4)),
          ]),
        ),
        SectionHeader(title: 'Today', onAdd: () => goTab(1), addLabel: 'Calendar'),
        if (todayEvents.isEmpty && dueToday.isEmpty)
          const EmptyState(icon: Icons.wb_sunny_outlined, title: 'Nothing scheduled today', subtitle: 'Add an event or chore to get started.')
        else ...[
          for (final e in todayEvents) _eventTile(context, e),
          for (final c in dueToday) _choreTile(context, c),
        ],
        if (overdue.isNotEmpty) ...[
          SectionHeader(title: 'Overdue chores (${overdue.length})'),
          for (final c in overdue) _choreTile(context, c, overdue: true),
        ],
        SectionHeader(title: 'Coming up', onAdd: () => goTab(1), addLabel: 'See all'),
        if (upcoming.isEmpty)
          const EmptyState(icon: Icons.event_busy, title: 'No upcoming events')
        else
          for (final e in upcoming.take(3)) _eventTile(context, e),
        if (pinned.isNotEmpty) ...[
          const SectionHeader(title: 'Pinned announcements'),
          for (final n in pinned.take(2))
            Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(leading: const Icon(Icons.push_pin), title: Text(n.title), subtitle: Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis))),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _quick(BuildContext context, IconData icon, String label, VoidCallback onTap) => ActionChip(
        avatar: Icon(icon, size: 18), label: Text(label), onPressed: onTap,
      );

  Widget _eventTile(BuildContext context, CalEvent e) {
    final s = context.store;
    return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(child: Text(e.category.isEmpty ? '📅' : e.category[0])),
        title: Text(e.title),
        subtitle: Text('${fmtDay(e.start)} ${fmtTime(e.start)}${e.location.isEmpty ? '' : ' • ${e.location}'} • ${s.memberName(e.memberId)}'),
        trailing: const Icon(Icons.event),
      ));
  }

  Widget _choreTile(BuildContext context, Chore c, {bool overdue = false}) {
    final s = context.store;
    return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: IconButton(
          icon: const Icon(Icons.check_circle_outline),
          tooltip: 'Mark done',
          onPressed: () { s.completeChore(c); snack(context, '"${c.title}" marked done'); },
        ),
        title: Text(c.title, style: overdue ? const TextStyle(color: Colors.red) : null),
        subtitle: Text('${s.memberName(c.assignedTo)} • due ${fmtDate(c.due)} • ${c.priority}${c.recurrence == 'None' ? '' : ' • ${c.recurrence}'}'),
        trailing: overdue ? const Chip(label: Text('Overdue'), visualDensity: VisualDensity.compact) : null,
      ));
  }
}

bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
