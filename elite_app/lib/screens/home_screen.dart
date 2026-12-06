import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/fabric_provider.dart';
import '../providers/cart_provider.dart';
import '../widgets/fabric_card.dart';
import '../widgets/category_filter.dart';
import '../widgets/banner_slider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 2; // الرئيسية
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<FabricProvider>(context, listen: false);
      provider.loadFabrics();
      provider.loadBanners();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            _buildProfileTab(),
            _buildFavoritesTab(),
            _buildHomeTab(),
            _buildCategoriesTab(),
            _buildShopTab(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'حسابي'),
            BottomNavigationBarItem(icon: Icon(Icons.favorite_outline), activeIcon: Icon(Icons.favorite), label: 'المفضلة'),
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.grid_view_outlined), activeIcon: Icon(Icons.grid_view), label: 'الأقسام'),
            BottomNavigationBarItem(icon: Icon(Icons.store_outlined), activeIcon: Icon(Icons.store), label: 'المتجر'),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader()),
        SliverToBoxAdapter(child: _buildSearchBar()),
        const SliverToBoxAdapter(child: Padding(
          padding: EdgeInsets.only(top: 16),
          child: BannerSlider(),
        )),
        SliverToBoxAdapter(child: const CategoryFilter()),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: Consumer<FabricProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: EliteTheme.primary)));
              }
              if (provider.fabrics.isEmpty) {
                return const SliverFillRemaining(
                  child: Center(child: Text('لا توجد أقمشة حالياً', style: TextStyle(color: EliteTheme.textMuted))),
                );
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final fabric = provider.fabrics[index];
                    return FabricCard(fabric: fabric);
                  },
                  childCount: provider.fabrics.length,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          // Cart icon
          Consumer<CartProvider>(
            builder: (context, cart, _) => Stack(
              children: [
                IconButton(
                  onPressed: () => Navigator.pushNamed(context, '/cart'),
                  icon: const Icon(Icons.shopping_cart_outlined, color: EliteTheme.primary, size: 28),
                ),
                if (cart.itemCount > 0)
                  Positioned(
                    left: 4, top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(color: EliteTheme.accent, shape: BoxShape.circle),
                      child: Text('${cart.itemCount}', style: const TextStyle(
                        color: EliteTheme.primaryDark, fontSize: 11, fontWeight: FontWeight.w700,
                      )),
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          // Brand
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Elite', style: TextStyle(
                fontSize: 24, fontWeight: FontWeight.w800, color: EliteTheme.primary,
              )),
              Text('أناقة وخصوصية في كل تفصيلة', style: TextStyle(
                fontSize: 12, color: EliteTheme.textMuted,
              )),
            ],
          ),
          const SizedBox(width: 8),
          // Logo
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              'assets/images/logo.png',
              width: 44, height: 44,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: EliteTheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text('E', style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: EliteTheme.accent,
                  )),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          Provider.of<FabricProvider>(context, listen: false).setSearch(value);
        },
        decoration: InputDecoration(
          hintText: 'ابحث عن لون أو رقم القماش...',
          suffixIcon: const Icon(Icons.search, color: EliteTheme.textMuted),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: EliteTheme.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: EliteTheme.border),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileTab() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/profile'),
            icon: const Icon(Icons.person),
            label: const Text('الملف الشخصي'),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/orders'),
            icon: const Icon(Icons.receipt_long),
            label: const Text('طلباتي'),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_outline, size: 64, color: EliteTheme.textMuted),
          SizedBox(height: 16),
          Text('المفضلة فارغة', style: TextStyle(color: EliteTheme.textMuted, fontSize: 16)),
        ],
      ),
    );
  }

  Widget _buildCategoriesTab() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('الأقسام', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          _categoryTile('برادي الشتر', Icons.window, () {}),
          _categoryTile('قماش كنب', Icons.weekend, () {}),
          _categoryTile('قماش ستائر', Icons.curtains, () {}),
        ],
      ),
    );
  }

  Widget _categoryTile(String name, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EliteTheme.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: EliteTheme.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: EliteTheme.primary),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_left, color: EliteTheme.textMuted),
      ),
    );
  }

  Widget _buildShopTab() {
    return _buildHomeTab();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
