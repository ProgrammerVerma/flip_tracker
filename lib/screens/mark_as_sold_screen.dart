import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/item.dart';
import '../models/sale.dart';

class MarkAsSoldScreen extends StatefulWidget {
  final Item item;

  const MarkAsSoldScreen({super.key, required this.item});

  @override
  State<MarkAsSoldScreen> createState() => _MarkAsSoldScreenState();
}

class _MarkAsSoldScreenState extends State<MarkAsSoldScreen> {
  final _formKey = GlobalKey<FormState>();

  final _sellPriceController = TextEditingController();
  final _sellDateController = TextEditingController();
  final _sellPlatformController = TextEditingController();
  final _buyerNotesController = TextEditingController();

  double _previewProfit = 0;
  double _previewRoi = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _sellDateController.text =
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    _sellPriceController.addListener(_updatePreview);
  }

  @override
  void dispose() {
    _sellPriceController.removeListener(_updatePreview);
    _sellPriceController.dispose();
    _sellDateController.dispose();
    _sellPlatformController.dispose();
    _buyerNotesController.dispose();
    super.dispose();
  }

  void _updatePreview() {
    final d = double.tryParse(_sellPriceController.text.trim());
    if (d != null && d > 0) {
      setState(() {
        _previewProfit = d - widget.item.buyPrice;
        _previewRoi =
            ((d - widget.item.buyPrice) / widget.item.buyPrice) * 100;
      });
    } else {
      setState(() {
        _previewProfit = 0;
        _previewRoi = 0;
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      _sellDateController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final sellPrice = double.parse(_sellPriceController.text.trim());
    final profit = sellPrice - widget.item.buyPrice;
    final roi = ((sellPrice - widget.item.buyPrice) / widget.item.buyPrice) * 100;
    final now = DateTime.now().toIso8601String();

    final sale = Sale(
      itemId: widget.item.id!,
      sellPrice: sellPrice,
      sellDate: _sellDateController.text.trim(),
      sellPlatform: _sellPlatformController.text.trim(),
      profit: profit,
      roi: roi,
      buyerNotes: _buyerNotesController.text.trim().isEmpty
          ? null
          : _buyerNotesController.text.trim(),
      createdAt: now,
    );

    final db = DatabaseHelper.instance;
    await db.insertSale(sale);

    // Update item status to 'sold'
    final updatedItem = Item(
      id: widget.item.id,
      name: widget.item.name,
      categoryId: widget.item.categoryId,
      buyPrice: widget.item.buyPrice,
      buyDate: widget.item.buyDate,
      buyPlatform: widget.item.buyPlatform,
      photoPath: widget.item.photoPath,
      pickupLat: widget.item.pickupLat,
      pickupLng: widget.item.pickupLng,
      notes: widget.item.notes,
      status: 'sold',
      createdAt: widget.item.createdAt,
    );
    await db.updateItem(updatedItem);

    setState(() => _saving = false);
    if (mounted) {
      // Pop twice: back to detail, then back to list
      Navigator.pop(context);
      Navigator.pop(context);
    }
  }

  InputDecoration _buildInputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: const Color(0xFF10B981)),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF10B981), width: 2),
      ),
      labelStyle: const TextStyle(color: Color(0xFF64748B)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Mark as Sold'),
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF10B981)))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Item info header
                    Card(
                      elevation: 0,
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.inventory_2_rounded,
                              color: Color(0xFF3B82F6)),
                        ),
                        title: Text(
                          widget.item.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                        ),
                        subtitle: Text(
                          'Bought for \$${widget.item.buyPrice.toStringAsFixed(2)}',
                          style: const TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Sell price
                    TextFormField(
                      controller: _sellPriceController,
                      decoration: _buildInputDecoration('Sell Price (\$) *', Icons.attach_money),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Sell price is required';
                        }
                        final d = double.tryParse(val.trim());
                        if (d == null || d <= 0) {
                          return 'Enter a valid price greater than 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Live profit preview
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: _previewProfit >= 0
                            ? const Color(0xFF10B981).withOpacity(0.05)
                            : Colors.redAccent.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _previewProfit >= 0
                              ? const Color(0xFF10B981).withOpacity(0.5)
                              : Colors.redAccent.withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              const Text('Profit',
                                  style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(
                                '\$${_previewProfit.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                  color: _previewProfit >= 0
                                      ? const Color(0xFF10B981)
                                      : Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                          Container(width: 1, height: 40, color: const Color(0xFFE2E8F0)),
                          Column(
                            children: [
                              const Text('ROI',
                                  style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(
                                '${_previewRoi.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                  color: _previewRoi >= 0
                                      ? const Color(0xFF10B981)
                                      : Colors.redAccent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Sell date
                    TextFormField(
                      controller: _sellDateController,
                      readOnly: true,
                      decoration: _buildInputDecoration('Sell Date *', Icons.calendar_today),
                      onTap: _pickDate,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Sell date is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Sell platform
                    TextFormField(
                      controller: _sellPlatformController,
                      decoration: _buildInputDecoration('Sell Platform *', Icons.storefront),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Sell platform is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Buyer notes
                    TextFormField(
                      controller: _buyerNotesController,
                      decoration: _buildInputDecoration('Buyer Notes (optional)', Icons.notes),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 40),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF10B981),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'CONFIRM SALE',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
