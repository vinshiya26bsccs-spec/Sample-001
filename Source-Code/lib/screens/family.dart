import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/widgets.dart';
import '../models/models.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final me = s.me;
    return ListView(children: [
      Card(margin: const EdgeInsets.all(16), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.workspaceName, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text('Invite code: ${s.workspaceCode}', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        const Text('Share this code with family. On a device that already has this workspace (e.g. after importing a backup), they can join with it from More → Join workspace.'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          FilledButton.icon(onPressed: () { Clipboard.setData(ClipboardData(text: s.workspaceCode)); snack(context, 'Invite code copied: ${s.workspaceCode}'); }, icon: const Icon(Icons.copy), label: const Text('Copy code')),
          OutlinedButton.icon(onPressed: () => _join(context), icon: const Icon(Icons.group_add), label: const Text('Join workspace')),
        ]),
      ]))),
      const SectionHeader(title: 'Family members'),
      if (s.members.isEmpty) const EmptyState(icon: Icons.group_outlined, title: 'No members yet')
      else
        for (final m in s.members)
          Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: MemberAvatar(emoji: m.emoji, name: m.name),
              title: Text('${m.name}${m.id == s.currentMemberId ? ' (you)' : ''}'),
              subtitle: Text(m.role),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: const Icon(Icons.edit), tooltip: 'Edit profile', onPressed: () => _edit(context, m)),
                if (me?.isAdmin == true && m.id != s.currentMemberId)
                  IconButton(icon: const Icon(Icons.person_remove_outlined), tooltip: 'Remove member', onPressed: () async { if (await confirmDelete(context, 'member "${m.name}"')) { s.removeMember(m.id); if (context.mounted) snack(context, 'Member removed'); } }),
              ]),
            )),
      const SectionHeader(title: 'Switch profile'),
      const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Use the family member whose phone this is. Changes are recorded under the active profile.')),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        for (final m in s.members)
          Padding(padding: const EdgeInsets.only(left: 8), child: ChoiceChip(label: Text('${m.emoji} ${m.name}'), selected: m.id == s.currentMemberId, onSelected: (_) { s.setCurrentMember(m.id); snack(context, 'Active profile: ${m.name}'); })),
      ]),
      const SizedBox(height: 24),
    ]);
  }

  Future<void> _join(BuildContext context) async {
    final s = context.store;
    final codeC = TextEditingController();
    final nameC = TextEditingController();
    var role = 'Member';
    final ok = await showDialog<bool>(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: const Text('Join workspace'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: codeC, autofocus: true, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: 'Invite code *', hintText: 'e.g. ${s.workspaceCode}')),
        const SizedBox(height: 12),
        TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Your name *')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Role'), items: const ['Member', 'Child', 'Admin'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(), onChanged: (v) => setLocal(() => role = v ?? 'Member')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Join'))],
    )));
    if (ok == true && codeC.text.trim().isNotEmpty && nameC.text.trim().isNotEmpty) {
      final err = s.joinWithCode(codeC.text, nameC.text, role);
      if (context.mounted) snack(context, err ?? 'Welcome to ${s.workspaceName}, ${nameC.text.trim()}!');
    }
    codeC.dispose(); nameC.dispose();
  }

  Future<void> _edit(BuildContext context, Member m) async {
    final s = context.store;
    final nameC = TextEditingController(text: m.name);
    var role = m.role;
    var emoji = m.emoji;
    await showDialog(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: Text('Edit ${m.name}'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameC, decoration: const InputDecoration(labelText: 'Name')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Role'), items: const ['Admin', 'Member', 'Child'].map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(), onChanged: (v) => setLocal(() => role = v ?? 'Member')),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [for (final e in const ['🧑','👩','👨','👧','👦','🧒','👵','👴']) ChoiceChip(label: Text(e), selected: emoji == e, onSelected: (_) => setLocal(() => emoji = e))]),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () { final updated = m.copy(); updated.name = nameC.text.trim().isEmpty ? m.name : nameC.text.trim(); updated.role = role; updated.emoji = emoji; s.updateMember(updated); Navigator.pop(ctx); snack(context, 'Profile updated'); }, child: const Text('Save')),
      ],
    )));
    nameC.dispose();
  }
}
