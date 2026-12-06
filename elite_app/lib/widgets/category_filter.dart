import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/fabric_provider.dart';

class CategoryFilter extends StatelessWidget {
  const CategoryFilter({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = [
      {'key': 'all', 'label': 'جميع الألوان'},
      {'key': 'neutral', 'label': 'ألوان محايدة'},
      {'key': 'warm', 'label': 'ألوان دافئة'},
      {'key': 'cold', 'label': 'ألوان باردة'},
    ];

    return Consumer<FabricProvider>(
      builder: (context, provider, _) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: categories.map((cat) {
            final isSelected = provider.selectedCategory == cat['key'];
            return Padding(
              padding: const EdgeInsets.only(left: 8),
              child: GestureDetector(
                onTap: () => provider.setCategory(cat['key']!),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? EliteTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: isSelected ? EliteTheme.primary : EliteTheme.border),
                  ),
                  child: Text(
                    cat['label']!,
                    style: TextStyle(
                      color: isSelected ? Colors.white : EliteTheme.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
