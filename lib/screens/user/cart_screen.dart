import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../config/theme.dart';
import '../../models/cart_model.dart';
import '../../services/api_service.dart';
import '../../utils/formatters.dart';
import 'midtrans_webview_screen.dart';
import 'struk_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _namaCtrl = TextEditingController();
  final _alamatCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _namaCtrl.dispose();
    _alamatCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _snack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.danger : AppColors.primaryDark,
        ),
      );
  }

  Future<void> _checkout() async {
    if (CartState.items.value.isEmpty || _loading) return;

    final nama = _namaCtrl.text.trim();
    final alamat = _alamatCtrl.text.trim();
    final email = _emailCtrl.text.trim();

    if (nama.isEmpty || alamat.isEmpty || email.isEmpty) {
      _snack('Name, address, and email are required.', isError: true);
      return;
    }

    final emailValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailValid) {
      _snack('Please enter a valid email address.', isError: true);
      return;
    }

    final items = CartState.items.value
        .map((e) => {'produkId': e.product.id, 'jumlah': e.qty})
        .toList();
    final totalHarga = CartState.total;
    final orderId = 'TRX-${DateTime.now().millisecondsSinceEpoch}';

    setState(() => _loading = true);

    final midtransData = await ApiService.getMidtransToken(
      orderId: orderId,
      grossAmount: totalHarga,
    );

    if (!mounted) return;

    if (midtransData == null || midtransData['redirect_url'] == null) {
      setState(() => _loading = false);
      _snack(
        'Failed to start Midtrans payment. Please try again.',
        isError: true,
      );
      return;
    }

    setState(() => _loading = false);

    final paid = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MidtransWebViewScreen(
          redirectUrl: midtransData['redirect_url'].toString(),
          orderId: orderId,
          grossAmount: totalHarga,
        ),
      ),
    );

    if (paid != true || !mounted) return;

    setState(() => _loading = true);

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('userId');

    final transaksiResult = await ApiService.createTransaksiWithData(
      items: items,
      namaPembeli: nama,
      alamat: alamat,
      email: email,
      userId: userId,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (transaksiResult == null) {
      _snack(
        'Payment succeeded, but the order could not be saved. Please contact support.',
        isError: true,
      );
      return;
    }

    final cartData = List<CartItem>.from(CartState.items.value);
    CartState.clear();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => StrukScreen(
          transaksiId: (transaksiResult['transaksiId'] as num?)?.toInt() ?? 0,
          totalHarga:
              (transaksiResult['totalHarga'] as num?)?.toInt() ?? totalHarga,
          namaPembeli: nama,
          email: email,
          alamat: alamat,
          items: cartData,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Cart',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: AppColors.primaryDark),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            child: Material(
              color: AppColors.primarySoft,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                tooltip: 'Clear cart',
                onPressed: () {
                  if (CartState.items.value.isEmpty) return;
                  CartState.clear();
                },
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.primaryDark,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<CartItem>>(
        valueListenable: CartState.items,
        builder: (context, items, _) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: const BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shopping_cart_outlined,
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Your cart is empty',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Add some products and they will show up here.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  children: [
                    _ShippingForm(
                      namaCtrl: _namaCtrl,
                      alamatCtrl: _alamatCtrl,
                      emailCtrl: _emailCtrl,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Your Items',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            '${CartState.totalQty} items',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ...items.map((item) => _CartItemCard(item: item)),
                    const SizedBox(height: AppSpacing.xs),
                    const _PaymentInfoCard(),
                  ],
                ),
              ),
              _CheckoutBar(
                loading: _loading,
                total: CartState.total,
                onCheckout: _checkout,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;

  const _CartItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.button),
            child: Container(
              width: 76,
              height: 76,
              color: AppColors.border,
              child: item.product.gambar != null
                  ? Image.network(
                      '${ApiConfig.baseUrl}${item.product.gambar}',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.image_outlined,
                        color: AppColors.textMuted,
                      ),
                    )
                  : const Icon(
                      Icons.image_outlined,
                      color: AppColors.textMuted,
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.namaProduk,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  Formatters.rupiah(item.product.harga),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    _QtyButton(
                      icon: Icons.remove_rounded,
                      onTap: () => CartState.changeQty(item.product.id, -1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Text(
                        '${item.qty}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _QtyButton(
                      icon: Icons.add_rounded,
                      onTap: () => CartState.changeQty(item.product.id, 1),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Remove item',
                      onPressed: () => CartState.remove(item.product.id),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: const Color(0xFFF2F4F2),
        ),
        child: Icon(icon, size: 16, color: AppColors.textPrimary),
      ),
    );
  }
}

class _ShippingForm extends StatelessWidget {
  final TextEditingController namaCtrl;
  final TextEditingController alamatCtrl;
  final TextEditingController emailCtrl;

  const _ShippingForm({
    required this.namaCtrl,
    required this.alamatCtrl,
    required this.emailCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              14,
              AppSpacing.lg,
              10,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Shipping Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          _ShippingField(
            controller: namaCtrl,
            icon: Icons.person_outline_rounded,
            hint: 'Recipient name',
          ),
          const Divider(height: 1),
          _ShippingField(
            controller: emailCtrl,
            icon: Icons.email_outlined,
            hint: 'Email address',
            keyboardType: TextInputType.emailAddress,
          ),
          const Divider(height: 1),
          _ShippingField(
            controller: alamatCtrl,
            icon: Icons.location_on_outlined,
            hint: 'Full address',
            maxLines: 2,
            textInputAction: TextInputAction.done,
          ),
        ],
      ),
    );
  }
}

class _ShippingField extends StatelessWidget {
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;
  final int maxLines;

  const _ShippingField({
    required this.controller,
    required this.icon,
    required this.hint,
    this.textInputAction = TextInputAction.next,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      textInputAction: textInputAction,
      keyboardType: keyboardType,
      maxLines: maxLines,
      minLines: 1,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        focusedErrorBorder: InputBorder.none,
      ),
    );
  }
}

class _PaymentInfoCard extends StatelessWidget {
  const _PaymentInfoCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 20,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Secure payment with Midtrans',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  final bool loading;
  final int total;
  final VoidCallback onCheckout;

  const _CheckoutBar({
    required this.loading,
    required this.total,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
        boxShadow: AppShadows.float,
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Payment',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.rupiah(total),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: loading ? null : onCheckout,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              ),
              icon: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.payment_rounded, size: 19),
              label: Text(loading ? 'Processing...' : 'Payment'),
            ),
          ],
        ),
      ),
    );
  }
}
