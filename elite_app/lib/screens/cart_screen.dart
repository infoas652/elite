import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/cart_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('السلة')),
      body: Consumer<CartProvider>(
        builder: (context, cart, _) {
          if (cart.items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: EliteTheme.textMuted),
                  SizedBox(height: 16),
                  Text('السلة فارغة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: EliteTheme.textMuted)),
                  SizedBox(height: 8),
                  Text('أضف أقمشة من المتجر', style: TextStyle(color: EliteTheme.textMuted)),
                ],
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length,
                  itemBuilder: (context, index) {
                    final item = cart.items[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: EliteTheme.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56, height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: EliteTheme.border),
                              image: item.imageUrl != null
                                  ? DecorationImage(image: NetworkImage(item.imageUrl!), fit: BoxFit.cover)
                                  : null,
                              color: item.imageUrl == null ? EliteTheme.border : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.colorName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                                Text('${item.fabricName}  |  ${item.colorCode}', style: const TextStyle(color: EliteTheme.textMuted, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text('${item.meters.toStringAsFixed(1)} متر',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EliteTheme.primary)),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => cart.removeItem(item.fabricColorId),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: EliteTheme.danger.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.delete_outline, color: EliteTheme.danger, size: 18),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('إجمالي الأمتار', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        Text('${cart.totalMeters.toStringAsFixed(1)} م',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: EliteTheme.primary)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${cart.itemCount} أصناف', style: const TextStyle(color: EliteTheme.textMuted, fontSize: 13)),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _placeOrder(context),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: const Text('تأكيد الطلب', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _placeOrder(BuildContext context) async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      Navigator.pushNamed(context, '/login');
      return;
    }
    final cart = Provider.of<CartProvider>(context, listen: false);
    final orderProvider = Provider.of<OrderProvider>(context, listen: false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: EliteTheme.primary)),
    );

    final orderId = await orderProvider.placeOrder(cart.toOrderJson());
    Navigator.pop(context);

    if (orderId != null) {
      cart.clear();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: EliteTheme.success, size: 64),
              const SizedBox(height: 16),
              const Text('تم إرسال طلبك بنجاح!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('رقم الطلب: $orderId', style: const TextStyle(color: EliteTheme.textMuted)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.pushNamed(context, '/orders');
                  },
                  child: const Text('تتبع الطلب'),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(orderProvider.error ?? 'حدث خطأ'),
          backgroundColor: EliteTheme.danger,
        ),
      );
    }
  }
}
