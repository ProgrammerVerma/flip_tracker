import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/category.dart';
import '../widgets/stat_card.dart';
import '../widgets/item_tile.dart';
import 'add_edit_item_screen.dart';
import 'item_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  double _totalProfit = 0;
  int _activeCount = 0;
  int _totalFlipped = 0;
  String _bestCategory = '—';
  List<Item> _recentItems = [];
  Map<int, Category> _categoryMap = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;

    final allItems = await db.getAllItems();
    final allSales = await db.getAllSales();
    final categories = await db.getAllCategories();

    final catMap = <int, Category>{};
    for (var c in categories) {
      catMap[c.id] = c;
    }

    double profit = 0;
    for (var s in allSales) {
      profit += s.profit;
    }

    final active = allItems.where((i) => i.status == 'active').length;
    final flipped = allItems.where((i) => i.status == 'sold').length;

    // Best category: category with most sold items
    final Map<int, int> catSoldCount = {};
    for (var item in allItems.where((i) => i.status == 'sold')) {
      catSoldCount[item.categoryId] = (catSoldCount[item.categoryId] ?? 0) + 1;
    }

    String bestCat = '—';
    if (catSoldCount.isNotEmpty) {
      final bestId = catSoldCount.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
      bestCat = catMap[bestId]?.name ?? '—';
    }

    // Recent 5 items
    final recent = allItems.take(5).toList();

    setState(() {
      _totalProfit = profit;
      _activeCount = active;
      _totalFlipped = flipped;
      _bestCategory = bestCat;
      _recentItems = recent;
      _categoryMap = catMap;
      _loading = false;
    });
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
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF10B981),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditItemScreen()),
          ).then((_) => _loadData());
        },
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : SafeArea(
              child: RefreshIndicator(
                color: const Color(0xFF10B981),
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Overview',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Track your hustle',
                              style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: const Icon(Icons.dashboard_rounded, color: Color(0xFF10B981)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        StatCard(
                          label: 'Total Profit',
                          value: '\$${_totalProfit.toStringAsFixed(2)}',
                          color: _totalProfit >= 0 ? const Color(0xFF10B981) : Colors.redAccent,
                          icon: Icons.trending_up_rounded,
                        ),
                        StatCard(
                          label: 'Active Items',
                          value: '$_activeCount',
                          color: const Color(0xFF3B82F6),
                          icon: Icons.inventory_2_rounded,
                        ),
                        StatCard(
                          label: 'Items Flipped',
                          value: '$_totalFlipped',
                          color: const Color(0xFFF59E0B),
                          icon: Icons.check_circle_rounded,
                        ),
                        StatCard(
                          label: 'Best Category',
                          value: _bestCategory,
                          color: const Color(0xFF8B5CF6),
                          icon: Icons.emoji_events_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Recent Flips',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_recentItems.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.inbox_rounded, size: 48, color: const Color(0xFF94A3B8).withOpacity(0.5)),
                            const SizedBox(height: 16),
                            const Text(
                              'No items yet. Tap + to add your first flip!',
                              style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      ...(_recentItems.map((item) {
                        final cat =
                            _categoryMap[item.categoryId] ??
                            Category(id: 0, name: 'Unknown', icon: '📦');
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: ItemTile(
                            item: item,
                            category: cat,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ItemDetailScreen(item: item),
                                ),
                              ).then((_) => _loadData());
                            },
                            onDelete: () => _confirmDelete(item),
                          ),
                        );
                      })),
                      const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
    );
  }
}
