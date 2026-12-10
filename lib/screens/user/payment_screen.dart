import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../utils/formatters.dart';
import '../../utils/order_utils.dart';
import '../../widgets/status_chip.dart';
import 'main_screen.dart';

/// Halaman pembayaran pesanan yang sudah disetujui kasir.
///
/// Semua data pembayaran (nomor VA / QR QRIS) dirender langsung dari respons
/// Midtrans Core API. Tidak ada redirect Snap / halaman checkout eksternal.
class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> order;
  final String token;

  const PaymentScreen({super.key, required this.order, required this.token});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  /// Jeda sebelum otomatis kembali ke Home setelah pembayaran berhasil.
  static const Duration _jedaKembaliKeBeranda = Duration(seconds: 3);

  late Map<String, dynamic> _order = Map<String, dynamic>.from(widget.order);
  String _metodeDipilih = '';
  bool _busy = false;
  bool _checking = false;
  bool _gantiMetode = false;
  bool _layarSukses = false;
  late final bool _sudahPaidSaatDibuka = OrderUtils.isPaid(widget.order);
  Timer? _pollTimer;
  Timer? _redirectTimer;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  int get _orderId => OrderUtils.toInt(_order['id']);

  String get _metode => OrderUtils.paymentMethod(_order);

  String get _paymentStatus => OrderUtils.paymentStatus(_order).toLowerCase();

  bool get _menampilkanDetail =>
      !_gantiMetode &&
      _metode.isNotEmpty &&
      (_paymentStatus == 'pending' || _paymentStatus == 'paid');

  @override
  void initState() {
    super.initState();
    _metodeDipilih = _metode;
    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      final data = event.order;
      if (data == null) return;
      if (OrderUtils.toInt(data['id']) != _orderId) return;
      if (!mounted) return;
      setState(() => _order = data);
      _aturPolling();
      if (OrderUtils.isPaid(_order)) _tampilkanSukses();
    });
    _aturPolling();
  }

  void _aturPolling() {
    _pollTimer?.cancel();
    if (_paymentStatus != 'pending') return;
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _cekStatus(silent: true);
    });
  }

  Future<void> _buatPembayaran() async {
    if (_busy || _metodeDipilih.isEmpty) return;

    setState(() => _busy = true);
    final result = await ApiService.createPayment(
      _orderId,
      _metodeDipilih,
      widget.token,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (!result.ok) {
      _snack(result.message, isError: true);
      return;
    }

    final data = result.data?['order'];
    if (data is Map) {
      setState(() {
        _order = Map<String, dynamic>.from(data);
        _gantiMetode = false;
      });
      _aturPolling();
      if (OrderUtils.isPaid(_order)) {
        _tampilkanSukses();
        return;
      }
    }

    _snack(result.message);
  }

  Future<void> _cekStatus({bool silent = false}) async {
    if (_checking) return;
    setState(() => _checking = true);

    final result = await ApiService.checkPaymentStatus(
      _orderId,
      widget.token,
    );
    if (!mounted) return;
    setState(() => _checking = false);

    if (!result.ok || result.data == null) {
      if (!silent) {
        _snack(result.message, isError: true);
      }
      return;
    }

    setState(() => _order = result.data!);
    _aturPolling();

    if (OrderUtils.isPaid(_order)) {
      _tampilkanSukses();
      return;
    }

    if (!silent) {
      _snack(result.message);
    }
  }

  /// Pembayaran baru saja lunas: tampilkan layar sukses yang rapi, lalu
  /// otomatis berpindah ke Home supaya pelanggan tidak tertahan di halaman
  /// pembayaran yang sudah tidak berguna.
  void _tampilkanSukses() {
    if (_layarSukses || !mounted) return;

    _pollTimer?.cancel();
    setState(() => _layarSukses = true);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    unawaited(HapticFeedback.mediumImpact());

    _redirectTimer?.cancel();
    _redirectTimer = Timer(_jedaKembaliKeBeranda, _kembaliKeBeranda);
  }

  void _kembaliKeBeranda() {
    if (!mounted) return;
    _redirectTimer?.cancel();
    Navigator.of(context).pushAndRemoveUntil(
      FadePageRoute(page: const MainScreen(initialIndex: 0)),
      (route) => false,
    );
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

  Future<void> _copy(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _snack('$label copied.');
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _redirectTimer?.cancel();
    _realtimeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paid = OrderUtils.isPaid(_order);
    if (_layarSukses || (_sudahPaidSaatDibuka && paid)) {
      return _PaymentSuccessView(
        total: OrderUtils.toInt(_order['totalHarga']),
        orderCode: OrderUtils.orderCode(_order),
        autoReturn: _layarSukses,
        onBackHome: _kembaliKeBeranda,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_menampilkanDetail ? 'Complete Payment' : 'Payment Method'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Check payment status',
            onPressed: _checking ? null : () => _cekStatus(),
            icon: _checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _menampilkanDetail
          ? _buildPaymentDetail(context)
          : _buildMethodPicker(context),
    );
  }

  // -------------------------------------------------------------------------
  // Pilih metode
  // -------------------------------------------------------------------------
  Widget _buildMethodPicker(BuildContext context) {
    final status = _paymentStatus;
    final pernahGagal =
        status == 'failed' || status == 'expired' || status == 'cancelled';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        _TotalCard(order: _order),
        const SizedBox(height: AppSpacing.lg),
        if (pernahGagal)
          Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.lg),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.dangerSoft,
              borderRadius: AppRadius.cardBorder,
            ),
            child: const Text(
              'Your previous payment did not complete. Choose a method below to try again.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.danger,
              ),
            ),
          ),
        Text(
          'Choose how you want to pay',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        _MethodTile(
          icon: Icons.payments_rounded,
          title: 'Cash at Store',
          subtitle: 'Pay directly to the cashier',
          selected: _metodeDipilih == 'cash',
          onTap: () => setState(() => _metodeDipilih = 'cash'),
        ),
        const SizedBox(height: AppSpacing.sm),
        _MethodTile(
          icon: Icons.account_balance_rounded,
          title: 'BCA Virtual Account',
          subtitle: 'Transfer from BCA mobile / ATM',
          selected: _metodeDipilih == 'bca_va',
          onTap: () => setState(() => _metodeDipilih = 'bca_va'),
        ),
        const SizedBox(height: AppSpacing.sm),
        _MethodTile(
          icon: Icons.account_balance_rounded,
          title: 'BRI Virtual Account',
          subtitle: 'Transfer from BRImo / ATM',
          selected: _metodeDipilih == 'bri_va',
          onTap: () => setState(() => _metodeDipilih = 'bri_va'),
        ),
        const SizedBox(height: AppSpacing.sm),
        _MethodTile(
          icon: Icons.qr_code_2_rounded,
          title: 'QRIS',
          subtitle: 'Scan with any QRIS-enabled app',
          selected: _metodeDipilih == 'qris',
          onTap: () => setState(() => _metodeDipilih = 'qris'),
        ),
        const SizedBox(height: AppSpacing.xl),
        ElevatedButton.icon(
          onPressed: _busy || _metodeDipilih.isEmpty ? null : _buatPembayaran,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.arrow_forward_rounded, size: 19),
          label: Text(_busy ? 'Creating payment...' : 'Continue'),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Online payments are generated securely by Midtrans. TokoKita never stores your card or bank credentials.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Detail pembayaran
  // -------------------------------------------------------------------------
  Widget _buildPaymentDetail(BuildContext context) {
    final paid = OrderUtils.isPaid(_order);
    final metode = _metode;
    final total = OrderUtils.toInt(_order['totalHarga']);
    final va = _order['vaNumber']?.toString() ?? '';
    final qrString = _order['qrString']?.toString() ?? '';
    final qrUrl = _order['qrUrl']?.toString() ?? '';
    final expiryRaw = _order['paymentExpiry']?.toString();
    final expiry = expiryRaw == null
        ? null
        : DateTime.tryParse(expiryRaw)?.toLocal();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        _TotalCard(order: _order),
        const SizedBox(height: AppSpacing.lg),
        if (paid)
          _StatusPanel(
            icon: Icons.check_circle_rounded,
            color: AppColors.primary,
            title: 'Payment successful',
            message:
                'Your payment has been received. The order will be processed by the store.',
          )
        else if (metode == 'cash')
          _StatusPanel(
            icon: Icons.storefront_rounded,
            color: AppColors.warning,
            title: 'Waiting for cashier confirmation',
            message:
                'Show your order code ${OrderUtils.orderCode(_order)} at the cashier and pay ${Formatters.rupiah(total)}. The cashier will confirm your cash payment.',
          )
        else if (metode == 'bca_va' || metode == 'bri_va')
          _VaDetail(
            metode: metode,
            vaNumber: va,
            total: total,
            expiry: expiry,
            paid: paid,
            onCopy: () => _copy(va, 'Virtual Account number'),
          )
        else if (metode == 'qris')
          _QrisDetail(
            qrString: qrString,
            qrUrl: qrUrl,
            total: total,
            expiry: expiry,
            paid: paid,
          ),
        const SizedBox(height: AppSpacing.lg),
        if (!paid) ...[
          OutlinedButton.icon(
            onPressed: _checking ? null : () => _cekStatus(),
            icon: _checking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded, size: 19),
            label: Text(
              _checking ? 'Checking...' : 'Check Payment Status',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: () => setState(() => _gantiMetode = true),
            child: const Text('Change payment method'),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Status updates automatically. You can also press Check Payment Status after paying.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _TotalCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.float,
      ),
      child: Column(
        children: [
          Text(
            'TOTAL PAYMENT',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1.1,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            Formatters.rupiah(OrderUtils.toInt(order['totalHarga'])),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StatusChip.fromOrderStatus(OrderUtils.orderStatus(order)),
              const SizedBox(width: AppSpacing.sm),
              StatusChip.fromPaymentStatus(OrderUtils.paymentStatus(order)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            OrderUtils.orderCode(order),
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      borderRadius: AppRadius.cardBorder,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardBorder,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 21,
                  color: selected ? Colors.white : AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;

  const _StatusPanel({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: color),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Layar sukses setelah pembayaran lunas. Dibuat ringkas dan rapi, lalu
/// berpindah ke Home secara otomatis agar pelanggan tidak berhenti di halaman
/// pembayaran yang sudah selesai.
class _PaymentSuccessView extends StatelessWidget {
  final int total;
  final String orderCode;
  final bool autoReturn;
  final VoidCallback onBackHome;

  const _PaymentSuccessView({
    required this.total,
    required this.orderCode,
    required this.autoReturn,
    required this.onBackHome,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.55, end: 1),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 54,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text(
                  'Payment successful',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Thank you! Your order will be processed by the store.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.55,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.cardBorder,
                    boxShadow: AppShadows.soft,
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'TOTAL PAID',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Formatters.rupiah(total),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          orderCode,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton.icon(
                  onPressed: onBackHome,
                  icon: const Icon(Icons.home_rounded, size: 19),
                  label: const Text('Back to Home'),
                ),
                if (autoReturn) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Returning to home automatically...',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VaDetail extends StatelessWidget {
  final String metode;
  final String vaNumber;
  final int total;
  final DateTime? expiry;
  final bool paid;
  final VoidCallback onCopy;

  const _VaDetail({
    required this.metode,
    required this.vaNumber,
    required this.total,
    required this.expiry,
    required this.paid,
    required this.onCopy,
  });

  String get _bank => metode == 'bca_va' ? 'BCA' : 'BRI';

  List<String> get _langkah => _bank == 'BCA'
      ? const [
          'Open BCA mobile or a BCA ATM.',
          'Choose Transfer > Virtual Account.',
          'Enter the Virtual Account number above.',
          'Pay the exact total amount shown.',
        ]
      : const [
          'Open BRImo or a BRI ATM.',
          'Choose BRIVA / Virtual Account.',
          'Enter the BRIVA number above.',
          'Pay the exact total amount shown.',
        ];

  @override
  Widget build(BuildContext context) {
    return Container(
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
            children: [
              const Icon(
                Icons.account_balance_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '$_bank Virtual Account',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.cardBorder,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'Virtual Account Number',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  vaNumber.isEmpty ? 'Preparing...' : vaNumber,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
                if (vaNumber.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton.icon(
                    onPressed: paid ? null : onCopy,
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Number'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Payment',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                Formatters.rupiah(total),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          if (expiry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Pay before',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  Formatters.tanggalJam(expiry!),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: AppSpacing.xl),
          const Text(
            'How to pay',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...List.generate(
            _langkah.length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${index + 1}. ',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _langkah[index],
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrisDetail extends StatelessWidget {
  final String qrString;
  final String qrUrl;
  final int total;
  final DateTime? expiry;
  final bool paid;

  const _QrisDetail({
    required this.qrString,
    required this.qrUrl,
    required this.total,
    required this.expiry,
    required this.paid,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Icon(Icons.qr_code_2_rounded, size: 20, color: AppColors.primary),
              SizedBox(width: AppSpacing.sm),
              Text(
                'QRIS Payment',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppRadius.cardBorder,
              border: Border.all(color: AppColors.border),
            ),
            child: qrString.isNotEmpty
                ? QrImageView(
                    data: qrString,
                    version: QrVersions.auto,
                    size: 220,
                    backgroundColor: Colors.white,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppColors.textPrimary,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.textPrimary,
                    ),
                  )
                : qrUrl.isNotEmpty
                ? Image.network(
                    qrUrl,
                    width: 220,
                    height: 220,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox(
                      width: 220,
                      height: 220,
                      child: Center(
                        child: Text(
                          'QR code could not be loaded. Press refresh to try again.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox(
                    width: 220,
                    height: 220,
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            Formatters.rupiah(total),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryDark,
            ),
          ),
          if (expiry != null) ...[
            const SizedBox(height: 4),
            Text(
              'Pay before ${Formatters.tanggalJam(expiry!)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.danger,
              ),
            ),
          ],
          const Divider(height: AppSpacing.xl),
          const Text(
            'Scan this QR with any QRIS-enabled app (GoPay, OVO, DANA, ShopeePay, mobile banking, etc.), then confirm the payment.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
