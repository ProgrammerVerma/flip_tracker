import 'package:flutter/material.dart';

class CategoryTile extends StatelessWidget {
  final String categoryName;
  final int itemsSold;
  final double totalProfit;

  const CategoryTile({
    super.key,
    required this.categoryName,
    required this.itemsSold,
    required this.totalProfit,
  });

  @override
  Widget build(BuildContext context) {
    final bool isPositive = totalProfit >= 0;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
      color: Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xFF10B981).withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.category_rounded, color: Color(0xFF10B981), size: 24),
        ),
        title: Text(
          categoryName,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A), fontSize: 16),
        ),
        subtitle: Text(
          '$itemsSold item${itemsSold == 1 ? '' : 's'} sold',
          style: const TextStyle(color: Color(0xFF64748B)),
        ),
        trailing: Text(
          '\$${totalProfit.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: isPositive ? const Color(0xFF10B981) : Colors.redAccent,
          ),
        ),
      ),
    );
  }
}
