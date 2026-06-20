import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/sale.dart';
import '../models/category.dart';
import 'add_edit_item_screen.dart';
import 'mark_as_sold_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final Item item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late Item _item;
  Category? _category;
  Sale? _sale;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;

    // Reload the item from DB in case it changed
    final freshItem = await db.getItemById(_item.id!);
    if (freshItem != null) _item = freshItem;

    final cat = await db.getCategoryById(_item.categoryId);
    Sale? sale;
    if (_item.status == 'sold') {
      sale = await db.getSaleByItemId(_item.id!);
    }

    setState(() {
      _category = cat;
      _sale = sale;
      _loading = false;
    });
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Delete "${_item.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final db = DatabaseHelper.instance;
              if (_sale != null) await db.deleteSale(_sale!.id!);
              final loc =
                  await db.getPickupLocationByItemId(_item.id!);
              if (loc != null) await db.deletePickupLocation(loc.id!);
              await db.deleteItem(_item.id!);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      return DateFormat('MMM d, yyyy').format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  Widget _detailRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_item.name),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditItemScreen(item: _item),
                ),
              ).then((_) => _loadData());
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Photo
                  if (_item.photoPath != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_item.photoPath!),
                        width: double.infinity,
                        height: 220,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 220,
                          color: Colors.grey[200],
                          child: const Icon(Icons.image, size: 80, color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.image, size: 80, color: Colors.grey),
                    ),
                  const SizedBox(height: 20),

                  // Status badge
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _item.status == 'active'
                              ? Colors.green.withValues(alpha: 0.15)
                              : Colors.grey.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _item.status == 'active' ? 'Active' : 'Sold',
                          style: TextStyle(
                            color: _item.status == 'active'
                                ? Colors.green
                                : Colors.grey[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Item details card
                  Card(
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
                            'Item Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          _detailRow('Name', _item.name),
                          _detailRow(
                            'Category',
                            _category != null
                                ? '${_category!.icon} ${_category!.name}'
                                : '—',
                          ),
                          _detailRow(
                            'Buy Price',
                            '\$${_item.buyPrice.toStringAsFixed(2)}',
                          ),
                          _detailRow('Buy Date', _formatDate(_item.buyDate)),
                          _detailRow('Platform', _item.buyPlatform),
                          if (_item.notes != null && _item.notes!.isNotEmpty)
                            _detailRow('Notes', _item.notes!),
                          if (_item.pickupLat != null &&
                              _item.pickupLng != null)
                            _detailRow(
                              'Pickup',
                              '${_item.pickupLat!.toStringAsFixed(4)}, ${_item.pickupLng!.toStringAsFixed(4)}',
                            ),
                        ],
                      ),
                    ),
                  ),

                  // Sale info if sold
                  if (_item.status == 'sold' && _sale != null) ...[
                    const SizedBox(height: 16),
                    Card(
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
                              'Sale Details',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Divider(),
                            _detailRow(
                              'Sell Price',
                              '\$${_sale!.sellPrice.toStringAsFixed(2)}',
                            ),
                            _detailRow(
                              'Sell Date',
                              _formatDate(_sale!.sellDate),
                            ),
                            _detailRow('Platform', _sale!.sellPlatform),
                            _detailRow(
                              'Profit',
                              '\$${_sale!.profit.toStringAsFixed(2)}',
                              valueColor: _sale!.profit >= 0
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            _detailRow(
                              'ROI',
                              '${_sale!.roi.toStringAsFixed(1)}%',
                              valueColor: _sale!.roi >= 0
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            if (_sale!.buyerNotes != null &&
                                _sale!.buyerNotes!.isNotEmpty)
                              _detailRow('Buyer Notes', _sale!.buyerNotes!),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Mark as Sold button (only for active items)
                  if (_item.status == 'active')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  MarkAsSoldScreen(item: _item),
                            ),
                          ).then((_) => _loadData());
                        },
                        icon: const Icon(Icons.sell),
                        label: const Text(
                          'Mark as Sold',
                          style: TextStyle(fontSize: 16),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
