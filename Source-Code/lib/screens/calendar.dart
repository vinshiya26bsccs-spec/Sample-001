import 'package:flutter/material.dart';
import '../core/store.dart';
import '../core/widgets.dart';
import '../models/models.dart';
import 'home.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  DateTime? _selected;
  @override
  void initState() { super.initState(); _month = DateTime(DateTime.now().year, DateTime.now().month); _selected = DateTime.now(); }

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final first = DateTime(_month.year, _month.month, 1);
    final leading = (first.weekday - 1); // Mon-first
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final cells = <DateTime?>[...List.filled(leading, null), for (var d = 1; d <= daysInMonth; d++) DateTime(_month.year, _month.month, d)];
    while (cells.length % 7 != 0) cells.add(null);
    final dayEvents = s.events.where((e) => _selected != null && isSameDay(e.start, _selected!)).toList()..sort((a, b) => a.start.compareTo(b.start));

    return ListView(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Row(children: [
          IconButton(icon: const Icon(Icons.chevron_left), tooltip: 'Previous month', onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
          Expanded(child: Text('${_monthName(_month.month)} ${_month.year}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge)),
          IconButton(icon: const Icon(Icons.chevron_right), tooltip: 'Next month', onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
          TextButton(onPressed: () => setState(() { _month = DateTime(DateTime.now().year, DateTime.now().month); _selected = DateTime.now(); }), child: const Text('Today')),
        ]),
      ),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Row(children: [
        Expanded(child: Text('Mon', textAlign: TextAlign.center)), Expanded(child: Text('Tue', textAlign: TextAlign.center)),
        Expanded(child: Text('Wed', textAlign: TextAlign.center)), Expanded(child: Text('Thu', textAlign: TextAlign.center)),
        Expanded(child: Text('Fri', textAlign: TextAlign.center)), Expanded(child: Text('Sat', textAlign: TextAlign.center)),
        Expanded(child: Text('Sun', textAlign: TextAlign.center)),
      ])),
      Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: GridView.builder(
        shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
        itemCount: cells.length,
        itemBuilder: (_, i) {
          final d = cells[i];
          if (d == null) return const SizedBox();
          final sel = _selected != null && isSameDay(d, _selected!);
          final hasEvent = s.events.any((e) => isSameDay(e.start, d));
          final isToday = isSameDay(d, DateTime.now());
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _selected = d),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: sel ? Theme.of(context).colorScheme.primary : null,
                border: Border.all(color: isToday && !sel ? Theme.of(context).colorScheme.primary : Colors.transparent),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w600, color: sel ? Colors.white : null)),
                if (hasEvent) Text('•', style: TextStyle(color: sel ? Colors.white : Theme.of(context).colorScheme.secondary, fontSize: 14, height: 0.6)),
              ]),
            ),
          );
        },
      ))),
      if (dayEvents.isEmpty)
        EmptyState(icon: Icons.event_outlined, title: 'No events on ${fmtDay(_selected ?? DateTime.now())}', subtitle: 'Tap + to add one.')
      else
        for (final e in dayEvents)
          Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.event),
              title: Text(e.title),
              subtitle: Text('${fmtTime(e.start)}–${fmtTime(e.end)}${e.location.isEmpty ? '' : ' • ${e.location}'}\n${s.memberName(e.memberId)} • ${e.category} • Reminder ${e.reminderMinutes} min before${e.notes.isEmpty ? '' : '\n${e.notes}'}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') await _editEvent(context, e);
                  if (v == 'delete' && await confirmDelete(context, 'event "${e.title}"')) { s.deleteEvent(e.id); if (context.mounted) snack(context, 'Event deleted'); }
                },
                itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))],
              ),
            )),
      const SizedBox(height: 90),
    ]);
  }

  String _monthName(int m) => const ['January','February','March','April','May','June','July','August','September','October','November','December'][m - 1];

  Future<void> _editEvent(BuildContext context, CalEvent e) async {
    final s = context.store;
    await showDialog(context: context, builder: (_) => _EventForm(store: s, existing: e));
  }

  Future<void> openAdd(BuildContext context) async {
    final s = context.store;
    await showDialog(context: context, builder: (_) => _EventForm(store: s, initialDate: _selected ?? DateTime.now()));
  }
}

/// FAB helper used by the shell for the Calendar tab.
Future<void> showAddEventDialog(BuildContext context) async {
  final s = context.store;
  await showDialog(context: context, builder: (_) => _EventForm(store: s));
}
class _EventForm extends StatefulWidget {
  final AppStore store; final CalEvent? existing; final DateTime? initialDate;
  const _EventForm({required this.store, this.existing, this.initialDate});
  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _location = TextEditingController(text: widget.existing?.location ?? '');
  late final _notes = TextEditingController(text: widget.existing?.notes ?? '');
  late DateTime _start;
  late DateTime _end;
  late String _memberId;
  late String _category;
  late int _reminder;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _start = e?.start ?? _withTime(widget.initialDate ?? DateTime.now(), 10, 0);
    _end = e?.end ?? _start.add(const Duration(hours: 1));
    _memberId = e?.memberId ?? widget.store.me?.id ?? '';
    if (!widget.store.members.any((m) => m.id == _memberId)) _memberId = widget.store.members.isEmpty ? '' : widget.store.members.first.id;
    _category = e?.category ?? 'Family';
    _reminder = e?.reminderMinutes ?? 60;
  }
  DateTime _withTime(DateTime d, int h, int m) => DateTime(d.year, d.month, d.day, h, m);

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add event' : 'Edit event'),
      content: SizedBox(width: 420, child: Form(key: _form, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: _title, autofocus: true, decoration: const InputDecoration(labelText: 'Title *'), validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null),
        const SizedBox(height: 12),
        TextFormField(controller: _location, decoration: const InputDecoration(labelText: 'Location')),
        const SizedBox(height: 12),
        TextFormField(controller: _notes, maxLines: 2, decoration: const InputDecoration(labelText: 'Notes')),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () async { final d = await pickDate(context, _start); if (d != null) setState(() { _start = DateTime(d.year, d.month, d.day, _start.hour, _start.minute); if (_end.isBefore(_start)) _end = _start.add(const Duration(hours: 1)); }); }, icon: const Icon(Icons.calendar_today, size: 18), label: Text(fmtDate(_start)))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: () async { final t = await pickTime(context, TimeOfDay.fromDateTime(_start)); if (t != null) setState(() => _start = DateTime(_start.year, _start.month, _start.day, t.hour, t.minute)); }, icon: const Icon(Icons.schedule, size: 18), label: Text(fmtTime(_start)))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () async { final d = await pickDate(context, _end); if (d != null) setState(() => _end = DateTime(d.year, d.month, d.day, _end.hour, _end.minute)); }, icon: const Icon(Icons.calendar_today, size: 18), label: Text('Ends ${fmtDate(_end)}'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(onPressed: () async { final t = await pickTime(context, TimeOfDay.fromDateTime(_end)); if (t != null) setState(() => _end = DateTime(_end.year, _end.month, _end.day, t.hour, t.minute)); }, icon: const Icon(Icons.schedule, size: 18), label: Text(fmtTime(_end)))),
        ]),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _memberId.isEmpty ? null : _memberId,
          decoration: const InputDecoration(labelText: 'Family member'),
          items: s.members.map((m) => DropdownMenuItem(value: m.id, child: Text('${m.emoji} ${m.name}'))).toList(),
          onChanged: (v) => setState(() => _memberId = v ?? _memberId),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _category,
          decoration: const InputDecoration(labelText: 'Category'),
          items: const ['Family','Food','Sport','Health','School','Work','Other'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _category = v ?? 'Family'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(
          value: _reminder,
          decoration: const InputDecoration(labelText: 'Remind me'),
          items: const [0, 15, 30, 60, 1440].map((r) => DropdownMenuItem(value: r, child: Text(r == 0 ? 'No reminder' : r == 1440 ? '1 day before' : '$r minutes before'))).toList(),
          onChanged: (v) => setState(() => _reminder = v ?? 60),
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
    if (_end.isBefore(_start)) { snack(context, 'End time must be after start time'); return; }
    final e = CalEvent(id: widget.existing?.id ?? newId(), title: _title.text.trim(), location: _location.text.trim(), notes: _notes.text.trim(), memberId: _memberId, category: _category, start: _start, end: _end, reminderMinutes: _reminder);
    if (widget.existing == null) { widget.store.addEvent(e); } else { widget.store.updateEvent(e); }
    Navigator.pop(context);
    snack(context, widget.existing == null ? 'Event added' : 'Event updated');
  }
  @override
  void dispose() { _title.dispose(); _location.dispose(); _notes.dispose(); super.dispose(); }
}
