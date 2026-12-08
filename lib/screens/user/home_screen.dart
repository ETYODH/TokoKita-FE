import 'package:flutter/material.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../models/cart_model.dart';
import '../../models/kategori_model.dart';
import '../../models/product_model.dart';
import '../../services/api_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/product_card.dart';
import '../../widgets/section_header.dart';
import 'product_detail_screen.dart';
import 'order_history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  List<KategoriModel> _kategoris = [];
  int? _selectedKategoriId;
  bool _loading = true;

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _produkKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _loading = true);

    final results = await Future.wait([
      ApiService.getProducts(),
      ApiService.getKategori(),
    ]);

    if (!mounted) return;

    setState(() {
      _allProducts = results[0] as List<ProductModel>;
      _kategoris = results[1] as List<KategoriModel>;
      _filterProducts();
      _loading = false;
    });
  }

  void _filterProducts() {
    _filteredProducts = _selectedKategoriId == null
        ? _allProducts
        : _allProducts
              .where((p) => p.kategoriId == _selectedKategoriId)
              .toList();
  }

  void _pilihKategori(int? id) {
    setState(() {
      _selectedKategoriId = id;
      _filterProducts();
    });
  }

  void _tambahKeKeranjang(ProductModel product) {
    final bool berhasil = CartState.add(product);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            berhasil
                ? '${product.namaProduk} added to cart'
                : 'Insufficient stock for ${product.namaProduk}',
          ),
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  void _scrollKeProduk() {
    final ctx = _produkKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: 0.02,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        titleSpacing: AppSpacing.lg,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.eco_rounded,
                size: 19,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'TokoKita',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: AppColors.primaryDark),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderHistoryScreen()),
              );
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchData,
        color: AppColors.primary,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------- Banner Promo ----------------
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  0,
                ),
                child: _PromoBanner(onTap: _scrollKeProduk),
              ),

              const SizedBox(height: AppSpacing.xl),

              // ---------------- Kategori ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(
                  title: 'Categories',
                  actionLabel: _selectedKategoriId != null ? 'Reset' : null,
                  onAction: () => _pilihKategori(null),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 88,
                child: _loading
                    ? const _KategoriSkeleton()
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        itemCount: _kategoris.length + 1,
                        itemBuilder: (context, index) {
                          if (index == 0) {
                            return _KategoriItem(
                              icon: Icons.grid_view_rounded,
                              label: 'All',
                              selected: _selectedKategoriId == null,
                              onTap: () => _pilihKategori(null),
                            );
                          }
                          final kategori = _kategoris[index - 1];
                          return _KategoriItem(
                            icon: _ikonKategori(kategori.namaKategori),
                            label: kategori.namaKategori,
                            selected: _selectedKategoriId == kategori.id,
                            onTap: () => _pilihKategori(kategori.id),
                          );
                        },
                      ),
              ),

              const SizedBox(height: AppSpacing.xl),

              // ---------------- Produk Pilihan ----------------
              Padding(
                key: _produkKey,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(
                  title: 'Featured Products',
                  actionLabel: _filteredProducts.isEmpty
                      ? null
                      : '${_filteredProducts.length} products',
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_loading)
                const _ProdukSkeleton()
              else if (_filteredProducts.isEmpty)
                EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products yet',
                  subtitle: _selectedKategoriId == null
                      ? 'Products will appear here once the cashier adds them.'
                      : 'No products in this category. Try another category.',
                  actionLabel: 'Reload',
                  onAction: _fetchData,
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.66,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return ProductCard(
                        product: product,
                        onTap: () => Navigator.push(
                          context,
                          FadePageRoute(
                            page: ProductDetailScreen(product: product),
                          ),
                        ),
                        onAdd: () => _tambahKeKeranjang(product),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _ikonKategori(String nama) {
    final n = nama.toLowerCase();

    // Obat & kesehatan
    if (n.contains('obat') ||
        n.contains('drug') ||
        n.contains('medicine') ||
        n.contains('farmasi') ||
        n.contains('health')) {
      return Icons.medication_rounded;
    }

    // Minuman
    if (n.contains('minum') ||
        n.contains('drink') ||
        n.contains('beverage') ||
        n.contains('jus') ||
        n.contains('kopi') ||
        n.contains('teh')) {
      return Icons.local_drink_rounded;
    }

    // Susu & olahannya
    if (n.contains('susu') || n.contains('milk') || n.contains('dairy')) {
      return Icons.emoji_food_beverage_rounded;
    }

    // Snack / cemilan
    if (n.contains('snack') ||
        n.contains('cemilan') ||
        n.contains('ringan') ||
        n.contains('biskuit') ||
        n.contains('chiki')) {
      return Icons.cookie_rounded;
    }

    // Roti & kue
    if (n.contains('roti') ||
        n.contains('kue') ||
        n.contains('bakery') ||
        n.contains('bread') ||
        n.contains('cake')) {
      return Icons.bakery_dining_rounded;
    }

    // Herbal / rempah / bumbu
    if (n.contains('herb') ||
        n.contains('spice') ||
        n.contains('rempah') ||
        n.contains('bumbu')) {
      return Icons.spa_rounded;
    }

    // Bahan makanan / masakan
    if (n.contains('masak') ||
        n.contains('makan') ||
        n.contains('material') ||
        n.contains('bahan') ||
        n.contains('food') ||
        n.contains('meal')) {
      return Icons.rice_bowl_rounded;
    }

    // Sayur & buah
    if (n.contains('sayur') ||
        n.contains('buah') ||
        n.contains('vegetable') ||
        n.contains('fruit') ||
        n.contains('produce') ||
        n.contains('segar')) {
      return Icons.eco_rounded;
    }

    // Sembako / kebutuhan pokok
    if (n.contains('sembako') ||
        n.contains('beras') ||
        n.contains('basic') ||
        n.contains('necessit') ||
        n.contains('pokok') ||
        n.contains('grocery')) {
      return Icons.shopping_basket_rounded;
    }

    // Produk kebersihan
    if (n.contains('bersih') ||
        n.contains('clean') ||
        n.contains('sabun') ||
        n.contains('deterjen') ||
        n.contains('laundry')) {
      return Icons.cleaning_services_rounded;
    }

    // Kebutuhan rumah tangga
    if (n.contains('rumah') ||
        n.contains('house') ||
        n.contains('home') ||
        n.contains('dapur') ||
        n.contains('kitchen')) {
      return Icons.home_rounded;
    }

    return Icons.category_rounded;
  }
}

// ---------------------------------------------------------------------------
// Banner promo
// ---------------------------------------------------------------------------
class _PromoBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _PromoBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Dekorasi lingkaran halus
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -50,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belanja Hemat\ndi TokoKita!',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Affordable • Complete • Trusted',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Material(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          onTap: onTap,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 7,
                            ),
                            child: Text(
                              'Shop Now',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2B2200),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_basket_rounded,
                    size: 38,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Item kategori (ikon bulat + label)
// ---------------------------------------------------------------------------
class _KategoriItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _KategoriItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 68,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : AppShadows.soft,
              ),
              child: Icon(
                icon,
                size: 23,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? AppColors.primaryDark
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Skeleton loading (biar tidak flicker spinner)
// ---------------------------------------------------------------------------
class _KategoriSkeleton extends StatelessWidget {
  const _KategoriSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: 5,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
      itemBuilder: (_, _) => Column(
        children: [
          const _SkeletonBox(width: 52, height: 52, radius: 100),
          const SizedBox(height: 8),
          _SkeletonBox(width: 44, height: 9, radius: 4),
        ],
      ),
    );
  }
}

class _ProdukSkeleton extends StatelessWidget {
  const _ProdukSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.66,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: 4,
        itemBuilder: (_, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: _SkeletonBox(
                width: double.infinity,
                height: double.infinity,
                radius: 16,
              ),
            ),
            const SizedBox(height: 8),
            _SkeletonBox(width: 110, height: 12, radius: 4),
            const SizedBox(height: 6),
            _SkeletonBox(width: 70, height: 12, radius: 4),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEEA),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
