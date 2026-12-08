import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/api_config.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../models/kategori_model.dart';
import '../../models/product_model.dart';
import '../../services/api_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/empty_state.dart';
import 'edit_produk_screen.dart';
import 'tambah_produk_screen.dart';

class KelolaProdukScreen extends StatefulWidget {
  const KelolaProdukScreen({super.key});

  @override
  State<KelolaProdukScreen> createState() => _KelolaProdukScreenState();
}

class _KelolaProdukScreenState extends State<KelolaProdukScreen> {
  List<ProductModel> _allProducts = [];
  List<KategoriModel> _kategoris = [];
  bool _loading = true;

  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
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
      _loading = false;
    });
  }

  Future<void> _hapusProduk(ProductModel product) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
          '"${product.namaProduk}" will be permanently removed from the store.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    final success = await ApiService.deleteProduct(product.id, token);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Product deleted successfully'
                : 'Failed to delete product',
          ),
          backgroundColor: success ? null : AppColors.danger,
        ),
      );

    if (success) _fetchData();
  }

  Future<void> _bukaTambah() async {
    await Navigator.push(
      context,
      SharedAxisPageRoute(page: TambahProdukScreen()),
    );
    if (!mounted) return;
    _fetchData();
  }

  Future<void> _bukaEdit(ProductModel product) async {
    await Navigator.push(
      context,
      SharedAxisPageRoute(page: EditProdukScreen(product: product)),
    );
    if (!mounted) return;
    _fetchData();
  }

  /// Kelompokkan produk per kategori + bucket "Tanpa Kategori" agar produk
  /// dengan kategoriId tak dikenal tetap terlihat.
  List<_GrupProduk> _grupProduk(List<ProductModel> products) {
    final Map<int, List<ProductModel>> map = {
      for (final k in _kategoris) k.id: <ProductModel>[],
    };
    final orphans = <ProductModel>[];

    for (final p in products) {
      final bucket = map[p.kategoriId];
      if (bucket != null) {
        bucket.add(p);
      } else {
        orphans.add(p);
      }
    }

    final groups = <_GrupProduk>[
      for (final k in _kategoris)
        if (map[k.id]!.isNotEmpty)
          _GrupProduk(judul: k.namaKategori, produk: map[k.id]!),
    ];

    if (orphans.isNotEmpty) {
      groups.add(_GrupProduk(judul: 'Uncategorized', produk: orphans));
    }

    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.toLowerCase().trim();
    final filtered = query.isEmpty
        ? _allProducts
        : _allProducts
              .where((p) => p.namaProduk.toLowerCase().contains(query))
              .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Manage Products'),
        actions: [
          IconButton(
            tooltip: 'Reload',
            onPressed: _fetchData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaTambah,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Product',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search product name...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 21),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = '');
                              },
                              icon: const Icon(Icons.close_rounded, size: 19),
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${filtered.length} products',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_kategoris.length} categories',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchData,
                    color: AppColors.primary,
                    child: _buildDaftar(
                      filtered: filtered,
                      groups: _grupProduk(filtered),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildDaftar({
    required List<ProductModel> filtered,
    required List<_GrupProduk> groups,
  }) {
    if (filtered.isEmpty) {
      final bool adaProduk = _allProducts.isNotEmpty;

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          EmptyState(
            icon: adaProduk
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
            title: adaProduk ? 'No products found' : 'No products yet',
            subtitle: adaProduk
                ? 'Try another keyword or clear the search filter.'
                : 'Add your first product so it appears on the customer Home page.',
            actionLabel: adaProduk ? 'Reset Search' : 'Add Product',
            onAction: adaProduk
                ? () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  }
                : _bukaTambah,
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        100,
      ),
      children: [
        for (final grup in groups) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.lg,
              bottom: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Text(
                  grup.judul.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.1,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${grup.produk.length}',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ...grup.produk.map(_kartuProduk),
        ],
      ],
    );
  }

  Widget _kartuProduk(ProductModel product) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.cardBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _bukaEdit(product),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: product.gambar != null
                        ? Image.network(
                            '${ApiConfig.baseUrl}${product.gambar}',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _gambarPlaceholder(),
                          )
                        : _gambarPlaceholder(),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.namaProduk,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text(
                            Formatters.rupiah(product.harga),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '•',
                            style: TextStyle(
                              fontSize: 10,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _StokBadge(stok: product.stok),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _bukaEdit(product),
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: AppColors.info,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  onPressed: () => _hapusProduk(product),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _gambarPlaceholder() {
    return Container(
      color: const Color(0xFFF2F5F2),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 24,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _GrupProduk {
  final String judul;
  final List<ProductModel> produk;

  _GrupProduk({required this.judul, required this.produk});
}

class _StokBadge extends StatelessWidget {
  final int stok;

  const _StokBadge({required this.stok});

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, String label) = stok <= 0
        ? (AppColors.dangerSoft, AppColors.danger, 'Out')
        : stok <= 5
        ? (const Color(0xFFFFF4E0), const Color(0xFFB26A00), 'Stock $stok')
        : (AppColors.primarySoft, AppColors.primaryDark, 'Stock $stok');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
