import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/widgets.dart';
import '../models/models.dart';
import 'home.dart';

Future<void> showAddChoreDialog(BuildContext context) async {
  final s = context.store;
  await showDialog(context: context, builder: (_) => ChoreForm(store: s));
}

class ChoresScreen extends StatefulWidget {
  const ChoresScreen({super.key});
  @override
  State<ChoresScreen> createState() => _ChoresScreenState();
}

class _ChoresScreenState extends State<ChoresScreen> {
  String _filter = 'All'; // All | Today | Overdue | Done | History
  String _memberFilter = '';

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    var chores = s.chores.where((c) {
      if (_memberFilter.isNotEmpty && c.assignedTo != _memberFilter) return false;
      return switch (_filter) {
        'Today' => isSameDay(c.due, now) && !c.done,
        'Overdue' => !c.done && c.due.isBefore(todayStart),
        'Done' => c.done,
        _ => true,
      };
    }).toList()
      ..sort((a, b) {
        if (a.done != b.done) return a.done ? 1 : -1;
        return a.due.compareTo(b.due);
      });

    final doneCount = s.chores.where((c) => c.done).length;
    final total = s.chores.length;

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Progress today', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: total == 0 ? 0 : doneCount / total, minHeight: 8, borderRadius: BorderRadius.circular(8)),
          const SizedBox(height: 6),
          Text('$doneCount of $total chores completed'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final f in const ['All', 'Today', 'Overdue', 'Done'])
              FilterChip(label: Text(f), selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
            FilterChip(label: const Text('History'), selected: _filter == 'History', onSelected: (_) => setState(() => _filter = 'History')),
          ]),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _memberFilter.isEmpty ? null : _memberFilter,
            hint: const Text('All family members'),
            decoration: const InputDecoration(labelText: 'Filter by member', isDense: true),
            items: [const DropdownMenuItem(value: '', child: Text('All family members')), ...s.members.map((m) => DropdownMenuItem(value: m.id, child: Text('${m.emoji} ${m.name}')))],
            onChanged: (v) => setState(() => _memberFilter = v ?? ''),
          ),
        ]))),
      ),
      Expanded(
        child: _filter == 'History'
            ? (s.history.isEmpty
                ? const EmptyState(icon: Icons.history, title: 'No completed chores yet', subtitle: 'Completed chores will appear here.')
                : ListView.builder(itemCount: s.history.length, itemBuilder: (_, i) {
                    final h = s.history[i];
                    return ListTile(leading: const Icon(Icons.check_circle, color: Colors.green), title: Text(h.choreTitle), subtitle: Text('by ${s.memberName(h.memberId)} • ${fmtDay(h.completedAt)} ${fmtTime(h.completedAt)}'));
                  }))
            : (chores.isEmpty
                ? const EmptyState(icon: Icons.checklist, title: 'No chores here', subtitle: 'Tap + to create and assign a chore.')
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: chores.length,
                    itemBuilder: (_, i) {
                      final c = chores[i];
                      final overdue = !c.done && c.due.isBefore(todayStart);
                      return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          leading: Checkbox(value: c.done, onChanged: (v) { if (v == true) { s.completeChore(c); snack(context, '"${c.title}" done 🎉'); } else { s.reopenChore(c); } }),
                          title: Text(c.title, style: TextStyle(decoration: c.done ? TextDecoration.lineThrough : null)),
                          subtitle: Text('${s.memberName(c.assignedTo)} • due ${fmtDate(c.due)}${overdue ? ' • OVERDUE' : ''}\n${c.priority} priority${c.recurrence == 'None' ? '' : ' • repeats ${c.recurrence}'}${c.notes.isEmpty ? '' : ' • ${c.notes}'}'),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'edit') await showDialog(context: context, builder: (_) => ChoreForm(store: s, existing: c));
                              if (v == 'delete' && await confirmDelete(context, 'chore "${c.title}"')) { s.deleteChore(c.id); if (context.mounted) snack(context, 'Chore deleted'); }
                            },
                            itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
                          ),
                        ));
                    },
                  )),
      ),
    ]);
  }
}

class ChoreForm extends StatefulWidget {
  final AppStore store; final Chore? existing;
  const ChoreForm({super.key, required this.store, this.existing});
  @override
  State<ChoreForm> createState() => _ChoreFormState();
}

class _ChoreFormState extends State<ChoreForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late DateTime _due;
  late String _memberId, _recurrence, _priority;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _due = e?.due ?? DateTime.now();
    _memberId = e?.assignedTo ?? widget.store.me?.id ?? '';
    if (!widget.store.members.any((m) => m.id == _memberId)) _memberId = widget.store.members.isEmpty ? '' : widget.store.members.first.id;
    _recurrence = e?.recurrence ?? 'None';
    _priority = e?.priority ?? 'Medium';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return AlertDialog(
      title: Text(widget.existing == null ? 'Create chore' : 'Edit chore'),
      content: SizedBox(width: 420, child: Form(key: _form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: _title, autofocus: true, decoration: const InputDecoration(labelText: 'Chore title *'), validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async { final d = await pickDate(context, _due); if (d != null) setState(() => _due = d); },
          icon: const Icon(Icons.calendar_today, size: 18), label: Text('Due ${fmtDay(_due)}')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _memberId.isEmpty ? null : _memberId,
          decoration: const InputDecoration(labelText: 'Assign to'),
          items: s.members.map((m) => DropdownMenuItem(value: m.id, child: Text('${m.emoji} ${m.name}'))).toList(),
          onChanged: (v) => setState(() => _memberId = v ?? _memberId),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _priority, decoration: const InputDecoration(labelText: 'Priority'),
          items: const ['Low', 'Medium', 'High'].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) => setState(() => _priority = v ?? 'Medium'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _recurrence, decoration: const InputDecoration(labelText: 'Repeat'),
          items: const ['None', 'Daily', 'Weekly', 'Monthly'].map((p) => DropdownMenuItem(value: p, child: Text(p == 'None' ? 'Does not repeat' : p))).toList(),
          onChanged: (v) => setState(() => _recurrence = v ?? 'None'),
        ),
      ])))),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final c = Chore(id: widget.existing?.id ?? newId(), title: _title.text.trim(), notes: _notes.text.trim(), assignedTo: _memberId, priority: _priority, recurrence: _recurrence, due: _due, done: widget.existing?.done ?? false);
    if (widget.existing == null) { widget.store.addChore(c); } else { widget.store.updateChore(c); }
    Navigator.pop(context);
    snack(context, widget.existing == null ? 'Chore created' : 'Chore updated');
  }
  @override
  void dispose() { _title.dispose(); _notes.dispose(); super.dispose(); }
}
