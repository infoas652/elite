import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/order.dart';
import '../providers/order_provider.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    final provider = Provider.of<OrderProvider>(context, listen: false);
    final order = await provider.getOrder(widget.orderId);
    setState(() { _order = order; _isLoading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('طلب #${widget.orderId}')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: EliteTheme.primary))
          : _order == null
              ? const Center(child: Text('لم يتم العثور على الطلب'))
              : RefreshIndicator(
                  color: EliteTheme.primary,
                  onRefresh: _loadOrder,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildStatusStepper(),
                        const SizedBox(height: 24),
                        const Text('تفاصيل الطلب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        ...(_order!.items ?? []).map((item) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: EliteTheme.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44, height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: EliteTheme.border),
                                  image: item.colorImage != null
                                      ? DecorationImage(image: NetworkImage(item.colorImage!), fit: BoxFit.cover)
                                      : null,
                                  color: item.colorImage == null ? EliteTheme.border : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${item.colorName ?? ""} (${item.colorCode ?? ""})',
                                        style: const TextStyle(fontWeight: FontWeight.w600)),
                                    Text(item.fabricName ?? '', style: const TextStyle(color: EliteTheme.textMuted, fontSize: 12)),
                                  ],
                                ),
                              ),
                              Text('${item.meters.toStringAsFixed(1)} م',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: EliteTheme.primary)),
                            ],
                          ),
                        )),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatusStepper() {
    final steps = [
      {'label': 'بالانتظار', 'icon': Icons.hourglass_top},
      {'label': 'تم القبول', 'icon': Icons.check_circle_outline},
      {'label': 'قيد القص', 'icon': Icons.content_cut},
      {'label': 'قيد التوصيل', 'icon': Icons.local_shipping_outlined},
      {'label': 'وصلت', 'icon': Icons.done_all},
    ];
    final currentIndex = _order!.statusIndex;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: EliteTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('حالة الطلب', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          ...List.generate(steps.length, (i) {
            final isActive = i <= currentIndex;
            final isCurrent = i == currentIndex;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: isActive ? EliteTheme.primary : EliteTheme.border,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        steps[i]['icon'] as IconData,
                        color: isActive ? Colors.white : EliteTheme.textMuted,
                        size: 18,
                      ),
                    ),
                    if (i < steps.length - 1)
                      Container(
                        width: 2, height: 32,
                        color: i < currentIndex ? EliteTheme.primary : EliteTheme.border,
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    steps[i]['label'] as String,
                    style: TextStyle(
                      fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                      fontSize: isCurrent ? 15 : 14,
                      color: isActive ? EliteTheme.textPrimary : EliteTheme.textMuted,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}
