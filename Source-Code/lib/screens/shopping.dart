import 'package:flutter/material.dart';
import '../core/widgets.dart';
import '../models/models.dart';

class ShoppingScreen extends StatefulWidget {
  const ShoppingScreen({super.key});
  @override
  State<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends State<ShoppingScreen> {
  String _query = '';
  String _category = '';
  bool _hideBought = false;
  String _sort = 'Name';

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final categories = <String>{};
    for (final l in s.shopLists) { for (final i in l.items) { categories.add(i.category); } }

    return ListView(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search items…', labelText: 'Search'),
            onChanged: (v) => setState(() => _query = v.toLowerCase()),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilterChip(label: const Text('All categories'), selected: _category.isEmpty, onSelected: (_) => setState(() => _category = '')),
            for (final c in categories.sorted) FilterChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c)),
            FilterChip(label: const Text('Hide bought'), selected: _hideBought, onSelected: (v) => setState(() => _hideBought = v)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            const Text('Sort: '),
            DropdownButton<String>(value: _sort, items: const ['Name', 'Category', 'Quantity'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _sort = v ?? 'Name')),
          ]),
          Row(children: [
            TextButton.icon(onPressed: () async { final n = await askText(context, title: 'New list name', hint: 'e.g. Weekly groceries'); if (n != null) { s.addShopList(n); if (context.mounted) snack(context, 'List "$n" created'); } }, icon: const Icon(Icons.add), label: const Text('New list')),
            TextButton(onPressed: () => setState(() { _query = ''; _category = ''; _hideBought = false; }), child: const Text('Clear filters')),
          ]),
        ]),
      ),
      if (s.shopLists.isEmpty) const EmptyState(icon: Icons.shopping_cart_outlined, title: 'No shopping lists yet', subtitle: 'Create a list to start shopping together.')
      else
        for (final list in s.shopLists)
          Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), child: Column(children: [
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: Text(list.name, style: Theme.of(context).textTheme.titleMedium),
              subtitle: Text('${list.items.where((i) => i.bought).length}/${list.items.length} bought'),
              trailing: IconButton(icon: const Icon(Icons.add_shopping_cart), tooltip: 'Add item', onPressed: () => _addItem(context, list)),
            ),
            ..._sortedItems(list).map((item) => _itemTile(context, list, item)),
            if (_visibleItems(list).isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No items match — add one with +')),
          ])),
      const SizedBox(height: 90),
    ]);
  }

  List<ShopItem> _visibleItems(ShopList list) {
    var items = list.items.where((i) {
      if (_hideBought && i.bought) return false;
      if (_category.isNotEmpty && i.category != _category) return false;
      if (_query.isNotEmpty && !i.name.toLowerCase().contains(_query)) return false;
      return true;
    }).toList();
    items = _sorted(items);
    return items;
  }

  List<ShopItem> _sortedItems(ShopList list) => _visibleItems(list);
  List<ShopItem> _sorted(List<ShopItem> items) {
    final copy = [...items];
    switch (_sort) {
      case 'Category': copy.sort((a, b) => a.category.compareTo(b.category)); break;
      case 'Quantity': copy.sort((a, b) => b.qty.compareTo(a.qty)); break;
      default: copy.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }
    copy.sort((a, b) => (a.bought ? 1 : 0).compareTo(b.bought ? 1 : 0));
    return copy;
  }

  Widget _itemTile(BuildContext context, ShopList list, ShopItem item) {
    final s = context.store;
    return ListTile(
      leading: Checkbox(value: item.bought, onChanged: (v) { item.bought = v ?? false; s.commit(); }),
      title: Text(item.name, style: TextStyle(decoration: item.bought ? TextDecoration.lineThrough : null)),
      subtitle: Text('${item.category} • qty ${item.qty} • added by ${s.memberName(item.addedBy)}'),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: const Icon(Icons.remove_circle_outline), tooltip: 'Decrease quantity', onPressed: () { if (item.qty > 1) item.qty--; s.commit(); }),
        Text('${item.qty}'),
        IconButton(icon: const Icon(Icons.add_circle_outline), tooltip: 'Increase quantity', onPressed: () { item.qty++; s.commit(); }),
        IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'Remove item', onPressed: () { list.items.remove(item); s.commit(); snack(context, '"${item.name}" removed'); }),
      ]),
    );
  }

  Future<void> _addItem(BuildContext context, ShopList list) async {
    final s = context.store;
    final nameC = TextEditingController();
    final qtyC = TextEditingController(text: '1');
    var category = 'General';
    final ok = await showDialog<bool>(context: context, builder: (_) => StatefulBuilder(builder: (ctx, setLocal) => AlertDialog(
      title: Text('Add item to ${list.name}'),
      content: SizedBox(width: 380, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameC, autofocus: true, decoration: const InputDecoration(labelText: 'Item name *')),
        const SizedBox(height: 12),
        TextField(controller: qtyC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: category, decoration: const InputDecoration(labelText: 'Category'), items: const ['General','Produce','Dairy','Bakery','Meat','Frozen','Cleaning','Pantry'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(), onChanged: (v) => setLocal(() => category = v ?? 'General')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add'))],
    )));
    if (ok == true && nameC.text.trim().isNotEmpty) {
      final qty = int.tryParse(qtyC.text) ?? 1;
      await s.addShopItem(list.id, ShopItem(id: newId(), name: nameC.text.trim(), category: category, qty: qty < 1 ? 1 : qty, addedBy: s.me?.id ?? ''));
      if (context.mounted) snack(context, 'Item added — visible to everyone using this workspace');
    }
    nameC.dispose(); qtyC.dispose();
  }
}

extension _SortedStrings on Iterable<String> {
  List<String> get sorted => [...this]..sort();
}
