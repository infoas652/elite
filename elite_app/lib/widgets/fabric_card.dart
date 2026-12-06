import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/fabric.dart';

class FabricCard extends StatelessWidget {
  final Fabric fabric;

  const FabricCard({super.key, required this.fabric});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/fabric', arguments: {
        'fabricId': fabric.id,
        'fabricName': fabric.nameAr,
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: EliteTheme.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: fabric.imageUrl != null
                  ? Image.network(
                      fabric.imageUrl!,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _placeholder(),
                    )
                  : _placeholder(),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(fabric.nameAr, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                        if (fabric.descriptionAr != null && fabric.descriptionAr!.isNotEmpty)
                          Text(fabric.descriptionAr!, style: const TextStyle(color: EliteTheme.textMuted, fontSize: 13)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: EliteTheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.arrow_back_ios, color: EliteTheme.primary, size: 18),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      height: 160,
      color: EliteTheme.background,
      child: const Center(
        child: Icon(Icons.image_outlined, size: 48, color: EliteTheme.textMuted),
      ),
    );
  }
}
