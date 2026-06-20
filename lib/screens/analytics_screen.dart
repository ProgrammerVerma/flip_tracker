import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/sale.dart';
import '../models/item.dart';
import '../models/category.dart';
import '../widgets/category_tile.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _startDateController = TextEditingController();
  final _endDateController = TextEditingController();

  bool _filtersApplied = false;
  bool _loading = false;

  double _totalProfit = 0;
  int _itemsSold = 0;
  double _avgRoi = 0;
  List<Map<String, dynamic>> _categoryBreakdown = [];

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _applyFilter() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final db = DatabaseHelper.instance;
    final allSales = await db.getAllSales();
    final allItems = await db.getAllItems();
    final categories = await db.getAllCategories();

    final Map<int, Item> itemMap = {for (var i in allItems) i.id!: i};
    final Map<int, Category> catMap = {for (var c in categories) c.id: c};

    final start = DateTime.parse(_startDateController.text.trim());
    final end = DateTime.parse(_endDateController.text.trim());

    // Filter sales within the date range (inclusive)
    final List<Sale> filteredSales = allSales.where((sale) {
      final saleDate = DateTime.parse(sale.sellDate);
      return !saleDate.isBefore(start) &&
          !saleDate.isAfter(end.add(const Duration(days: 1)));
    }).toList();

    double totalProfit = 0;
    double totalRoi = 0;
    for (var s in filteredSales) {
      totalProfit += s.profit;
      totalRoi += s.roi;
    }
    final avgRoi =
        filteredSales.isNotEmpty ? totalRoi / filteredSales.length : 0.0;

    // Category breakdown
    final Map<int, List<Sale>> salesByCategory = {};
    for (var sale in filteredSales) {
      final item = itemMap[sale.itemId];
      if (item == null) continue;
      final catId = item.categoryId;
      salesByCategory.putIfAbsent(catId, () => []).add(sale);
    }

    final List<Map<String, dynamic>> breakdown = [];
    salesByCategory.forEach((catId, sales) {
      final catName = catMap[catId]?.name ?? 'Unknown';
      final profit = sales.fold<double>(0, (sum, s) => sum + s.profit);
      breakdown.add({
        'categoryName': catName,
        'itemsSold': sales.length,
        'totalProfit': profit,
      });
    });

    // Sort by profit descending
    breakdown.sort(
      (a, b) => (b['totalProfit'] as double).compareTo(a['totalProfit'] as double),
    );

    setState(() {
      _totalProfit = totalProfit;
      _itemsSold = filteredSales.length;
      _avgRoi = avgRoi;
      _categoryBreakdown = breakdown;
      _filtersApplied = true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date range form
            Form(
              key: _formKey,
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Filter by Date Range',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _startDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Start Date *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.date_range),
                        ),
                        onTap: () => _pickDate(_startDateController),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Start date is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _endDateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'End Date *',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.date_range),
                        ),
                        onTap: () => _pickDate(_endDateController),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'End date is required';
                          }
                          if (_startDateController.text.isNotEmpty) {
                            final start = DateTime.tryParse(
                              _startDateController.text.trim(),
                            );
                            final end = DateTime.tryParse(val.trim());
                            if (start != null &&
                                end != null &&
                                end.isBefore(start)) {
                              return 'End date must be after start date';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _applyFilter,
                          icon: const Icon(Icons.filter_list),
                          label: const Text('Apply Filter'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E88E5),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Results
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_filtersApplied) ...[
              const SizedBox(height: 20),
              const Text(
                'Results',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),

              // Summary cards
              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'Total Profit',
                      '\$${_totalProfit.toStringAsFixed(2)}',
                      _totalProfit >= 0 ? Colors.green : Colors.red,
                      Icons.trending_up,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryCard(
                      'Items Sold',
                      '$_itemsSold',
                      Colors.blue,
                      Icons.sell,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _summaryCard(
                      'Avg ROI',
                      '${_avgRoi.toStringAsFixed(1)}%',
                      _avgRoi >= 0 ? Colors.orange : Colors.red,
                      Icons.percent,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              if (_categoryBreakdown.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No sales in this date range.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else ...[
                const Text(
                  'By Category',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ..._categoryBreakdown.map(
                  (data) => CategoryTile(
                    categoryName: data['categoryName'] as String,
                    itemsSold: data['itemsSold'] as int,
                    totalProfit: data['totalProfit'] as double,
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
