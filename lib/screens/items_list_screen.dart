import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/category.dart';
import '../widgets/item_tile.dart';
import 'add_edit_item_screen.dart';
import 'item_detail_screen.dart';
import 'pickup_map_screen.dart';

class ItemsListScreen extends StatefulWidget {
  const ItemsListScreen({super.key});

  @override
  State<ItemsListScreen> createState() => _ItemsListScreenState();
}

class _ItemsListScreenState extends State<ItemsListScreen> {
  List<Item> _items = [];
  Map<int, Category> _categoryMap = {};
  String _filter = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;
    List<Item> items;
    if (_filter == 'Active') {
      items = await db.getItemsByStatus('active');
    } else if (_filter == 'Sold') {
      items = await db.getItemsByStatus('sold');
    } else {
      items = await db.getAllItems();
    }

    final categories = await db.getAllCategories();
    final catMap = <int, Category>{};
    for (var c in categories) {
      catMap[c.id] = c;
    }

    setState(() {
      _items = items;
      _categoryMap = catMap;
      _loading = false;
    });
  }

  void _setFilter(String filter) {
    setState(() => _filter = filter);
    _loadData();
  }

  void _confirmDelete(Item item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete "${item.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final db = DatabaseHelper.instance;
              final sale = await db.getSaleByItemId(item.id!);
              if (sale != null) await db.deleteSale(sale.id!);
              final loc = await db.getPickupLocationByItemId(item.id!);
              if (loc != null) await db.deletePickupLocation(loc.id!);
              await db.deleteItem(item.id!);
              _loadData();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Items'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            tooltip: 'Pickup Map',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PickupMapScreen()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1E88E5),
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditItemScreen()),
          ).then((_) => _loadData());
        },
      ),
      body: Column(
        children: [
          // Filter row
          Container(
            color: const Color(0xFF1E88E5).withValues(alpha: 0.05),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final label in ['All', 'Active', 'Sold'])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: TextButton(
                      onPressed: () => _setFilter(label),
                      style: TextButton.styleFrom(
                        foregroundColor: _filter == label
                            ? const Color(0xFF1E88E5)
                            : Colors.grey,
                        backgroundColor: _filter == label
                            ? const Color(0xFF1E88E5).withValues(alpha: 0.12)
                            : null,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(label),
                    ),
                  ),
              ],
            ),
          ),
          // List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inbox, size: 64, color: Colors.grey[300]),
                            const SizedBox(height: 12),
                            Text(
                              'No ${_filter == 'All' ? '' : '${_filter.toLowerCase()} '}items found.',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final cat =
                              _categoryMap[item.categoryId] ??
                              Category(id: 0, name: 'Unknown', icon: '📦');
                          return ItemTile(
                            item: item,
                            category: cat,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ItemDetailScreen(item: item),
                                ),
                              ).then((_) => _loadData());
                            },
                            onDelete: () => _confirmDelete(item),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
