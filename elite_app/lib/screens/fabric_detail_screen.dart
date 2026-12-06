import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/fabric_color.dart';
import '../providers/fabric_provider.dart';
import '../providers/order_provider.dart';
import '../providers/auth_provider.dart';

class FabricDetailScreen extends StatefulWidget {
  final int fabricId;
  final String fabricName;

  const FabricDetailScreen({
    super.key,
    required this.fabricId,
    required this.fabricName,
  });

  @override
  State<FabricDetailScreen> createState() => _FabricDetailScreenState();
}

class _FabricDetailScreenState extends State<FabricDetailScreen> {
  List<FabricColor> _colors = [];
  bool _isLoading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadColors();
  }

  Future<void> _loadColors() async {
    setState(() => _isLoading = true);
    final provider = Provider.of<FabricProvider>(context, listen: false);
    _colors = await provider.loadColors(widget.fabricId);
    setState(() => _isLoading = false);
  }

  Future<void> _searchColors(String query) async {
    if (query.isEmpty) {
      _loadColors();
      return;
    }
    setState(() => _isLoading = true);
    final provider = Provider.of<FabricProvider>(context, listen: false);
    _colors = await provider.searchColors(widget.fabricId, query);
    setState(() => _isLoading = false);
  }

  void _showOrderDialog(FabricColor color) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (!auth.isLoggedIn) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('تسجيل الدخول مطلوب', textAlign: TextAlign.center),
          content: const Text('يجب تسجيل الدخول لتقديم طلب', textAlign: TextAlign.center),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () { Navigator.pop(ctx); Navigator.pushNamed(context, '/login'); },
              child: const Text('تسجيل الدخول'),
            ),
          ],
        ),
      );
      return;
    }

    if (!color.available) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا اللون غير متاح حالياً'),
          backgroundColor: EliteTheme.danger,
        ),
      );
      return;
    }

    final metersController = TextEditingController(text: color.minOrderMeters.toStringAsFixed(1));
    String? metersError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: EliteTheme.border, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: Color(color.colorValue),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: EliteTheme.border),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(color.nameAr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        Text('${color.code}  |  ${widget.fabricName}', style: const TextStyle(color: EliteTheme.textMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('أدخل عدد الأمتار المطلوبة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: metersController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: EliteTheme.primary),
                      decoration: InputDecoration(
                        errorText: metersError,
                        hintText: '0.0',
                        filled: true,
                        fillColor: EliteTheme.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: EliteTheme.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: EliteTheme.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: EliteTheme.primary, width: 2),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      ),
                      onChanged: (_) {
                        if (metersError != null) {
                          setSheetState(() => metersError = null);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                    decoration: BoxDecoration(
                      color: EliteTheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Text('متر', style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white,
                    )),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('الحد الأدنى: ${color.minOrderMeters} متر', style: const TextStyle(color: EliteTheme.textMuted, fontSize: 13)),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final text = metersController.text.trim();
                    final parsed = double.tryParse(text);
                    if (parsed == null || parsed <= 0) {
                      setSheetState(() => metersError = 'أدخل رقم صحيح');
                      return;
                    }
                    if (parsed < color.minOrderMeters) {
                      setSheetState(() => metersError = 'الحد الأدنى ${color.minOrderMeters} متر');
                      return;
                    }
                    _placeDirectOrder(ctx, color, parsed);
                  },
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('اطلب الآن', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() => metersController.dispose());
  }

  Future<void> _placeDirectOrder(BuildContext sheetContext, FabricColor color, double meters) async {
    Navigator.pop(sheetContext);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: EliteTheme.primary)),
    );

    final orderProvider = Provider.of<OrderProvider>(context, listen: false);
    final items = [{'fabric_color_id': color.id, 'meters': meters}];
    final orderId = await orderProvider.placeOrder(items);

    Navigator.pop(context);

    if (orderId != null) {
      showDialog(
        context: context,
        barrierDismissible: false,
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
              const SizedBox(height: 8),
              Text('${color.nameAr} - ${meters.toStringAsFixed(1)} متر',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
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
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('متابعة التصفح'),
              ),
            ],
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(orderProvider.error ?? 'حدث خطأ في إرسال الطلب'),
          backgroundColor: EliteTheme.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fabricName),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _searchColors,
              decoration: InputDecoration(
                hintText: 'ابحث عن لون أو رقم...',
                suffixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: EliteTheme.primary))
                : _colors.isEmpty
                    ? const Center(child: Text('لا توجد ألوان', style: TextStyle(color: EliteTheme.textMuted)))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: _colors.length,
                        itemBuilder: (context, index) {
                          final color = _colors[index];
                          return GestureDetector(
                            onTap: () => _showOrderDialog(color),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: EliteTheme.border),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Color(color.colorValue),
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                            image: color.imageUrl != null
                                                ? DecorationImage(image: NetworkImage(color.imageUrl!), fit: BoxFit.cover)
                                                : null,
                                          ),
                                        ),
                                        if (!color.available)
                                          Container(
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(0.5),
                                              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                                            ),
                                            child: const Center(
                                              child: Text('غير متاح', style: TextStyle(
                                                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16,
                                              )),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(color.nameAr, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                        const SizedBox(width: 6),
                                        Text('|', style: TextStyle(color: EliteTheme.textMuted)),
                                        const SizedBox(width: 6),
                                        Text(color.code, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
