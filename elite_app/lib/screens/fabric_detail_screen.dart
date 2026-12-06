import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../models/fabric_color.dart';
import '../models/cart_item.dart';
import '../providers/fabric_provider.dart';
import '../providers/cart_provider.dart';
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
          content: const Text('يجب تسجيل الدخول لإضافة المنتجات إلى السلة', textAlign: TextAlign.center),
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

    double meters = color.minOrderMeters;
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
              const Text('كم متر تحتاج؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _roundButton(Icons.remove, () {
                    if (meters > color.minOrderMeters) {
                      setSheetState(() => meters -= 0.5);
                    }
                  }),
                  const SizedBox(width: 24),
                  Text('${meters.toStringAsFixed(1)} م', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 24),
                  _roundButton(Icons.add, () => setSheetState(() => meters += 0.5)),
                ],
              ),
              const SizedBox(height: 8),
              Text('الحد الأدنى: ${color.minOrderMeters} م', style: const TextStyle(color: EliteTheme.textMuted, fontSize: 12)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final cart = Provider.of<CartProvider>(context, listen: false);
                    cart.addItem(CartItem(
                      fabricColorId: color.id,
                      colorName: color.nameAr,
                      colorCode: color.code,
                      imageUrl: color.imageUrl,
                      fabricName: widget.fabricName,
                      meters: meters,
                    ));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('تمت إضافة ${color.nameAr} إلى السلة'),
                        backgroundColor: EliteTheme.success,
                        action: SnackBarAction(
                          label: 'السلة',
                          textColor: Colors.white,
                          onPressed: () => Navigator.pushNamed(context, '/cart'),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: const Text('أضف إلى السلة'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: EliteTheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fabricName),
        actions: [
          Consumer<CartProvider>(
            builder: (context, cart, _) => Stack(
              children: [
                IconButton(
                  onPressed: () => Navigator.pushNamed(context, '/cart'),
                  icon: const Icon(Icons.shopping_cart_outlined),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    left: 8, top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: EliteTheme.accent, shape: BoxShape.circle),
                      child: Text('${cart.itemCount}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: EliteTheme.primaryDark)),
                    ),
                  ),
              ],
            ),
          ),
        ],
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
