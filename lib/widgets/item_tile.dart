import 'dart:io';
import 'package:flutter/material.dart';
import '../models/item.dart';
import '../models/category.dart';

class ItemTile extends StatelessWidget {
  final Item item;
  final Category category;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const ItemTile({
    super.key,
    required this.item,
    required this.category,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSold = item.status == 'sold';
    final Color statusColor = isSold ? const Color(0xFF64748B) : const Color(0xFF10B981);

    String daysSince = '';
    try {
      final bought = DateTime.parse(item.buyDate);
      final diff = DateTime.now().difference(bought).inDays;
      daysSince = diff == 0 ? 'Today' : '$diff day${diff == 1 ? '' : 's'} ago';
    } catch (_) {}

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: onTap,
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: item.photoPath != null
              ? Image.file(
                  File(item.photoPath!),
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _placeholder(),
                )
              : _placeholder(),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A), fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Text(category.icon, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 4),
                Text(
                  category.name,
                  style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF475569)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Bought: \$${item.buyPrice.toStringAsFixed(2)} • $daysSince',
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isSold ? 'Sold' : 'Active',
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded, color: Colors.transparent), // Hidden but maintains spacing, we rely on swipe or detail page for delete
              onPressed: () {},
            ),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(Icons.image_outlined, color: Color(0xFF94A3B8), size: 28),
    );
  }
}
