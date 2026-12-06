import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/order_provider.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<OrderProvider>(context, listen: false).loadOrders();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلباتي')),
      body: Consumer<OrderProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator(color: EliteTheme.primary));
          }
          if (provider.orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 80, color: EliteTheme.textMuted),
                  SizedBox(height: 16),
                  Text('لا توجد طلبات', style: TextStyle(fontSize: 18, color: EliteTheme.textMuted)),
                ],
              ),
            );
          }
          return RefreshIndicator(
            color: EliteTheme.primary,
            onRefresh: () => provider.loadOrders(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.orders.length,
              itemBuilder: (context, index) {
                final order = provider.orders[index];
                return GestureDetector(
                  onTap: () => Navigator.pushNamed(context, '/order-detail', arguments: order.id),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: EliteTheme.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('طلب #${order.id}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            _statusBadge(order.status, order.statusAr),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${order.createdAt.day}/${order.createdAt.month}/${order.createdAt.year}',
                              style: const TextStyle(color: EliteTheme.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _miniStepper(order.statusIndex),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _statusBadge(String status, String label) {
    Color bg, fg;
    switch (status) {
      case 'pending': bg = const Color(0xFFFEF3C7); fg = const Color(0xFF92400E); break;
      case 'accepted': bg = const Color(0xFFDBEAFE); fg = const Color(0xFF1E40AF); break;
      case 'cutting': bg = const Color(0xFFE0E7FF); fg = const Color(0xFF3730A3); break;
      case 'delivering': bg = const Color(0xFFFED7AA); fg = const Color(0xFFC2410C); break;
      case 'delivered': bg = const Color(0xFFD1FAE5); fg = const Color(0xFF065F46); break;
      default: bg = Colors.grey.shade200; fg = Colors.grey.shade700;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _miniStepper(int currentIndex) {
    return Row(
      children: List.generate(5, (i) {
        final isActive = i <= currentIndex;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: isActive ? EliteTheme.primary : EliteTheme.border,
                  shape: BoxShape.circle,
                ),
              ),
              if (i < 4)
                Expanded(
                  child: Container(
                    height: 2,
                    color: i < currentIndex ? EliteTheme.primary : EliteTheme.border,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
