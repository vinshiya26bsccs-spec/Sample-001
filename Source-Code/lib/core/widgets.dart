import 'package:flutter/material.dart';
import 'store.dart';

class EmptyState extends StatelessWidget {
  final IconData icon; final String title; final String? subtitle;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ]),
      );
}

class SectionHeader extends StatelessWidget {
  final String title; final VoidCallback? onAdd; final String? addLabel;
  const SectionHeader({super.key, required this.title, this.onAdd, this.addLabel});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 8, 8),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          if (onAdd != null)
            TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: Text(addLabel ?? 'Add')),
        ]),
      );
}

Future<String?> askText(BuildContext context, {required String title, String hint = '', String initial = '', String? Function(String)? validator}) async {
  final c = TextEditingController(text: initial);
  final formKey = GlobalKey<FormState>();
  final result = await showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: c, autofocus: true, maxLines: 1,
          decoration: InputDecoration(labelText: title, hintText: hint),
          validator: (v) {
            final t = (v ?? '').trim();
            if (t.isEmpty) return 'Required';
            return validator?.call(t);
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () { if (formKey.currentState!.validate()) Navigator.pop(context, c.text.trim()); },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  c.dispose();
  return result;
}

Future<DateTime?> pickDate(BuildContext context, DateTime initial) async {
  return showDatePicker(context: context, initialDate: initial, firstDate: DateTime(2020), lastDate: DateTime(2100));
}

Future<TimeOfDay?> pickTime(BuildContext context, TimeOfDay initial) async {
  return showTimePicker(context: context, initialTime: initial);
}

Future<bool> confirmDelete(BuildContext context, String what) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text('Delete $what?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ),
  );
  return ok ?? false;
}

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

/// Avatar circle with member emoji + initials background.
class MemberAvatar extends StatelessWidget {
  final String emoji; final String name; final double radius;
  const MemberAvatar({super.key, required this.emoji, required this.name, this.radius = 20});
  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        child: Text(emoji, style: TextStyle(fontSize: radius * 0.9)),
      );
}

extension StoreWatch on BuildContext {
  AppStore get store => AppStoreProvider.of(this);
}

class AppStoreProvider extends InheritedWidget {
  final AppStore store;
  const AppStoreProvider({super.key, required this.store, required super.child});
  static AppStore of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<AppStoreProvider>();
    assert(w != null, 'AppStoreProvider missing');
    return w!.store;
  }
  @override
  bool updateShouldNotify(AppStoreProvider old) => store != old.store;
}
