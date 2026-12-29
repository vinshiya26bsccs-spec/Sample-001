import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/store.dart';
import '../core/widgets.dart';
import '../models/models.dart';

class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final items = [...s.notes]..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return Scaffold(
      appBar: AppBar(title: const Text('Notes & announcements')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('New note')),
      body: items.isEmpty
          ? const EmptyState(icon: Icons.note_outlined, title: 'No notes yet', subtitle: 'Write announcements and family notes here.')
          : ListView.builder(itemCount: items.length, itemBuilder: (_, i) {
              final n = items[i];
              return Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: ListTile(
                  leading: Icon(n.kind == 'Announcement' ? Icons.campaign : Icons.note_outlined),
                  title: Text(n.pinned ? '📌 ${n.title}' : n.title),
                  subtitle: Text('${n.body}\n${s.memberName(n.authorId)} • ${fmtDay(n.updatedAt)} • ${n.kind}', maxLines: 4),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) async {
                      if (v == 'pin') { n.pinned = !n.pinned; await s.saveNote(n); }
                      if (v == 'edit') await _edit(context, n);
                      if (v == 'delete' && await confirmDelete(context, 'note "${n.title}"')) { s.deleteNote(n.id); if (context.mounted) snack(context, 'Note deleted'); }
                    },
                    itemBuilder: (_) => [PopupMenuItem(value: 'pin', child: Text(n.pinned ? 'Unpin' : 'Pin')), const PopupMenuItem(value: 'edit', child: Text('Edit')), const PopupMenuItem(value: 'delete', child: Text('Delete'))],
                  ),
                ));
            }),
    );
  }

  Future<void> _edit(BuildContext context, [Note? existing]) async {
    final s = context.store;
    final titleC = TextEditingController(text: existing?.title ?? '');
    final bodyC = TextEditingController(text: existing?.body ?? '');
    var kind = existing?.kind ?? 'Note';
    final ok = await showDialog<bool>(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: Text(existing == null ? 'New note' : 'Edit note'),
      content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: titleC, autofocus: true, decoration: const InputDecoration(labelText: 'Title *')),
        const SizedBox(height: 12),
        TextField(controller: bodyC, maxLines: 5, decoration: const InputDecoration(labelText: 'Content *')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: kind, decoration: const InputDecoration(labelText: 'Type'), items: const ['Note', 'Announcement'].map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(), onChanged: (v) => setLocal(() => kind = v ?? 'Note')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save'))],
    )));
    if (ok == true && titleC.text.trim().isNotEmpty && bodyC.text.trim().isNotEmpty) {
      final n = existing ?? Note(id: newId(), title: '', body: '', authorId: s.me?.id ?? '', updatedAt: DateTime.now());
      n.title = titleC.text.trim(); n.body = bodyC.text.trim(); n.kind = kind; n.updatedAt = DateTime.now();
      await s.saveNote(n, isNew: existing == null);
      if (context.mounted) snack(context, 'Note saved');
    }
    titleC.dispose(); bodyC.dispose();
  }
}

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key});
  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  String _albumId = '';

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final albums = s.albums;
    final effective = _albumId.isEmpty ? (albums.isEmpty ? '' : albums.first.id) : _albumId;
    final photos = s.photos.where((p) => effective.isEmpty || p.albumId == effective).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Family photos')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _addPhoto(context), icon: const Icon(Icons.add_a_photo), label: const Text('Add photo')),
      body: Column(children: [
        SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
          for (final a in albums)
            Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text('📁 ${a.name} (${s.photos.where((p) => p.albumId == a.id).length})'), selected: a.id == effective, onSelected: (_) => setState(() => _albumId = a.id))),
          ActionChip(avatar: const Icon(Icons.create_new_folder, size: 18), label: const Text('New album'), onPressed: () async {
            final n = await askText(context, title: 'Album name', hint: 'e.g. Holiday 2026');
            if (n != null) { await s.addAlbum(n); if (context.mounted) snack(context, 'Album "$n" created'); }
          }),
        ])),
        Expanded(
          child: photos.isEmpty
              ? const EmptyState(icon: Icons.photo_library_outlined, title: 'No photos in this album yet', subtitle: 'Tap “Add photo” to pick from your gallery or camera.')
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8),
                  itemCount: photos.length,
                  itemBuilder: (_, i) {
                    final p = photos[i];
                    return GestureDetector(
                      onTap: () => _view(context, p),
                      child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(p.base64Data), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.grey, child: Icon(Icons.broken_image)))),
                    );
                  },
                ),
        ),
      ]),
    );
  }

  Future<void> _addPhoto(BuildContext context) async {
    final s = context.store;
    if (s.albums.isEmpty) { snack(context, 'Create an album first'); return; }
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(context: context, builder: (_) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(context, ImageSource.gallery)),
      ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take a photo'), onTap: () => Navigator.pop(context, ImageSource.camera)),
    ])));
    if (source == null) return;
    final picked = await picker.pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 60);
    if (picked == null || !context.mounted) return;
    final bytes = await picked.readAsBytes();
    final captionC = TextEditingController();
    var albumId = _albumId.isNotEmpty && s.albums.any((a) => a.id == _albumId) ? _albumId : s.albums.first.id;
    final ok = await showDialog<bool>(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: const Text('Add photo'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(bytes, height: 180, fit: BoxFit.cover)),
        const SizedBox(height: 12),
        TextField(controller: captionC, decoration: const InputDecoration(labelText: 'Caption')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: albumId, decoration: const InputDecoration(labelText: 'Album'), items: s.albums.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(), onChanged: (v) => setLocal(() => albumId = v ?? albumId)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save photo'))],
    )));
    if (ok == true) {
      await s.addPhoto(Photo(id: newId(), albumId: albumId, caption: captionC.text.trim(), base64Data: base64Encode(bytes), takenAt: DateTime.now()));
      if (context.mounted) snack(context, 'Photo added to ${s.albums.firstWhere((a) => a.id == albumId).name}');
    }
    captionC.dispose();
  }

  void _view(BuildContext context, Photo p) {
    final s = context.store;
    final albumName = s.albums.where((a) => a.id == p.albumId).map((a) => a.name).firstOrNull ?? 'Album';
    showDialog(context: context, builder: (_) => AlertDialog(
      contentPadding: EdgeInsets.zero,
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Image.memory(base64Decode(p.base64Data), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox(height: 200, child: Icon(Icons.broken_image, size: 64))),
        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.caption.isEmpty ? 'No caption' : p.caption, style: Theme.of(context).textTheme.titleMedium),
          Text('$albumName • ${fmtDay(p.takenAt)}'),
        ])),
      ]),
      actions: [
        TextButton.icon(onPressed: () async { if (await confirmDelete(context, 'photo')) { s.deletePhoto(p.id); if (context.mounted) Navigator.pop(context); } }, icon: const Icon(Icons.delete_outline), label: const Text('Delete')),
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    ));
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
