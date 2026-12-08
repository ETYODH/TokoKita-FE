import 'package:flutter/material.dart';

import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../models/cart_model.dart';
import '../../models/product_model.dart';
import '../../services/api_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/product_card.dart';
import 'product_detail_screen.dart';

/// Halaman pencarian produk untuk pembeli.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchCtrl = TextEditingController();

  List<ProductModel> _allProducts = [];
  List<ProductModel> _results = [];
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    setState(() => _loading = true);

    final data = await ApiService.getProducts();
    if (!mounted) return;

    setState(() {
      _allProducts = data;
      _filter(_query);
      _loading = false;
    });
  }

  void _filter(String query) {
    final q = query.toLowerCase().trim();
    _query = q;

    if (q.isEmpty) {
      _results = List<ProductModel>.from(_allProducts);
      return;
    }

    _results = _allProducts.where((product) {
      final nama = product.namaProduk.toLowerCase();
      final deskripsi = (product.deskripsi ?? '').toLowerCase();
      return nama.contains(q) || deskripsi.contains(q);
    }).toList();
  }

  void _onQueryChanged(String value) {
    setState(() => _filter(value));
  }

  void _addToCart(ProductModel product) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: AppSpacing.lg,
        title: Text(
          'Search',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: AppColors.primaryDark),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchProducts,
        color: AppColors.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              sliver: SliverToBoxAdapter(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: _onQueryChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 21),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _filter(''));
                            },
                            icon: const Icon(Icons.close_rounded, size: 19),
                          ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _query.isEmpty ? 'All Products' : 'Search Results',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (!_loading)
                      Text(
                        '${_results.length} items',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_results.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No products found',
                  subtitle: _query.isEmpty
                      ? 'Products will appear here once they are available.'
                      : 'Try a different keyword.',
                  actionLabel: 'Reload',
                  onAction: _fetchProducts,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.66,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final product = _results[index];
                    return ProductCard(
                      product: product,
                      onTap: () => Navigator.push(
                        context,
                        FadePageRoute(
                          page: ProductDetailScreen(product: product),
                        ),
                      ),
                      onAdd: () => _addToCart(product),
                    );
                  }, childCount: _results.length),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
