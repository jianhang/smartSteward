import 'package:flutter/material.dart';
import '../services/api.dart';

class ShoppingPage extends StatefulWidget {
  const ShoppingPage({super.key});
  @override
  State<ShoppingPage> createState() => _ShoppingPageState();
}

class _ShoppingPageState extends State<ShoppingPage> {
  List<dynamic> _items = [];
  bool _loading = true;
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await ApiClient.getShopping();
      if (mounted) setState(() { _items = List.from(result); _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    await ApiClient.addShopping(text);
    _ctrl.clear();
    _load();
  }

  Future<void> _toggle(String id, bool p) async {
    await ApiClient.toggleShopping(id, !p);
    _load();
  }

  Future<void> _delete(String id) async {
    await ApiClient.deleteShopping(id);
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    final theme = Theme.of(ctx);
    final purchased = _items.where((i) => i['isPurchased'] == true).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('购物清单${_items.isNotEmpty ? ' ($purchased/${_items.length})' : ''}'),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: const InputDecoration(
                      hintText: '输入要买的，点添加',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(onPressed: _add, child: const Text('添加')),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.shopping_cart_outlined, size: 64, color: theme.colorScheme.outlineVariant),
                            const SizedBox(height: 12),
                            Text('购物清单是空的', style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
                            const SizedBox(height: 4),
                            Text('在上面输入后点添加', style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _items.length,
                        itemBuilder: (_, idx) {
                          final i = _items[idx];
                          final done = i['isPurchased'] == true;
                          return Card(
                            child: ListTile(
                              leading: Checkbox(value: done, onChanged: (_) => _toggle('${i['id']}', done)),
                              title: Text('${i['name']}', style: done ? const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey) : null),
                              trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20), onPressed: () => _delete('${i['id']}')),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
