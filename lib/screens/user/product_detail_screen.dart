import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../config/theme.dart';
import '../../models/cart_model.dart';
import '../../models/product_model.dart';
import '../../utils/formatters.dart';

class ProductDetailScreen extends StatelessWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final bool habis = product.stok <= 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Product Details'),
      ),
      bottomNavigationBar: _BottomAction(
        habis: habis,
        onAdd: () => _tambahKeKeranjang(context),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---------------- Gambar produk ----------------
            Container(
              width: double.infinity,
              height: 300,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.cardBorder,
                boxShadow: AppShadows.soft,
              ),
              child: product.gambar != null
                  ? Image.network(
                      '${ApiConfig.baseUrl}${product.gambar}',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const _Placeholder(),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return const _Placeholder();
                      },
                    )
                  : const _Placeholder(),
            ),
            const SizedBox(height: AppSpacing.lg),

            // ---------------- Info produk ----------------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.cardBorder,
                boxShadow: AppShadows.soft,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product.namaProduk,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontSize: 20, height: 1.35),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      _StockBadge(stok: product.stok),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    Formatters.rupiah(product.harga),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Product Description',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    (product.deskripsi?.trim().isNotEmpty ?? false)
                        ? product.deskripsi!
                        : 'No description available for this product.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 18,
                          color: AppColors.primaryDark,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            habis
                                ? 'This product is currently unavailable. Check back later.'
                                : '${product.stok} units available, ready to be delivered to your door.',
                            style: const TextStyle(
                              fontSize: 11,
                              height: 1.5,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _tambahKeKeranjang(BuildContext context) {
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
          backgroundColor: berhasil ? AppColors.primaryDark : AppColors.danger,
        ),
      );
  }
}

class _BottomAction extends StatelessWidget {
  final bool habis;
  final VoidCallback onAdd;

  const _BottomAction({required this.habis, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: ElevatedButton.icon(
          onPressed: habis ? null : onAdd,
          icon: Icon(
            habis ? Icons.block_rounded : Icons.add_shopping_cart_rounded,
            size: 20,
          ),
          label: Text(habis ? 'Out of Stock' : 'Add to Cart'),
        ),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  final int stok;

  const _StockBadge({required this.stok});

  @override
  Widget build(BuildContext context) {
    final bool habis = stok <= 0;
    final bool menipis = stok > 0 && stok <= 5;

    final Color bg = habis
        ? AppColors.dangerSoft
        : menipis
        ? const Color(0xFFFFF4E0)
        : AppColors.primarySoft;
    final Color fg = habis
        ? AppColors.danger
        : menipis
        ? const Color(0xFFB26A00)
        : AppColors.primaryDark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        habis ? 'Out of Stock' : 'Stock: $stok',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF7F9F7),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.image_outlined, size: 64, color: AppColors.textMuted),
          SizedBox(height: AppSpacing.sm),
          Text(
            'Image not available',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
