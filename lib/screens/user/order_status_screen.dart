import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../utils/formatters.dart';
import '../../utils/order_utils.dart';
import '../../widgets/status_chip.dart';
import 'payment_screen.dart';

/// Halaman status pesanan pelanggan.
///
/// Menampilkan alur: menunggu persetujuan kasir -> disetujui -> pembayaran ->
/// selesai. Data diperbarui realtime lewat Socket.IO dan tetap punya fallback
/// polling agar awet di deployment serverless.
class OrderStatusScreen extends StatefulWidget {
  final int orderId;
  final Map<String, dynamic>? initialOrder;

  const OrderStatusScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  Map<String, dynamic>? _order;
  String _token = '';
  String _error = '';
  bool _loading = false;
  Timer? _pollTimer;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  Map<String, dynamic> get order => _order ?? widget.initialOrder ?? const {};

  bool get _pollingAktif {
    final status = OrderUtils.orderStatus(order).toLowerCase();
    if (status.isEmpty) return true;
    if (status == 'rejected' ||
        status == 'cancelled' ||
        status == 'completed') {
      return false;
    }
    // Tetap polling setelah dibayar supaya perubahan processing -> ready ->
    // completed tetap terlihat walau Socket.IO tidak tersedia.
    return true;
  }

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    _loading = _order == null;
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token') ?? '';
    if (_token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Your session has expired. Please log in again.';
      });
      return;
    }

    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      final data = event.order;
      if (data == null) return;
      if (OrderUtils.toInt(data['id']) != widget.orderId) return;
      if (!mounted) return;
      setState(() => _order = data);
    });

    await _load(silent: _order != null);
    _mulaiPolling();
  }

  void _mulaiPolling() {
    _pollTimer?.cancel();
    if (!_pollingAktif) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      _load(silent: true);
    });
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);

    final result = await ApiService.getOrderDetail(widget.orderId, _token);
    if (!mounted) return;

    if (result.ok && result.data != null) {
      setState(() {
        _order = result.data;
        _error = '';
        _loading = false;
      });
      _mulaiPolling();
    } else {
      setState(() {
        _loading = false;
        if (_order == null) _error = result.message;
      });
    }
  }

  Future<void> _bukaPembayaran() async {
    final current = _order;
    if (current == null) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaymentScreen(order: current, token: _token),
      ),
    );

    if (!mounted) return;
    await _load(silent: true);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _realtimeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = order;
    final status = OrderUtils.orderStatus(data);
    final paymentStatus = OrderUtils.paymentStatus(data);
    final rejected = OrderUtils.isRejected(data);
    final paid = OrderUtils.isPaid(data);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Order Status'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Refresh order',
            onPressed: () => _load(silent: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && _order == null
          ? const Center(child: CircularProgressIndicator())
          : _order == null
          ? _ErrorState(message: _error, onRetry: () => _load())
          : RefreshIndicator(
              onRefresh: () => _load(silent: true),
              color: AppColors.primary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  _OrderHeader(order: data),
                  const SizedBox(height: AppSpacing.lg),
                  _OrderTimeline(order: data),
                  if (rejected) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _RejectedCard(order: data),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _InfoCard(order: data),
                  const SizedBox(height: AppSpacing.lg),
                  _ItemsCard(order: data),
                  const SizedBox(height: AppSpacing.lg),
                  _PaymentCard(
                    order: data,
                    status: status,
                    paymentStatus: paymentStatus,
                    paid: paid,
                    rejected: rejected,
                    onPay: _bukaPembayaran,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Order updates arrive automatically. Pull down to refresh if needed.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 44,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message.isEmpty ? 'Unable to load this order.' : message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(onPressed: onRetry, child: const Text('Try Again')),
          ],
        ),
      ),
    );
  }
}

class _OrderHeader extends StatelessWidget {
  final Map<String, dynamic> order;

  const _OrderHeader({required this.order});

  @override
  Widget build(BuildContext context) {
    final orderStatus = OrderUtils.orderStatus(order);
    final paymentStatus = OrderUtils.paymentStatus(order);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.float,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      OrderUtils.orderCode(order),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.rupiah(OrderUtils.toInt(order['totalHarga'])),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              StatusChip.fromOrderStatus(orderStatus),
              StatusChip.fromPaymentStatus(paymentStatus),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderTimeline extends StatelessWidget {
  final Map<String, dynamic> order;

  const _OrderTimeline({required this.order});

  int get _step {
    final status = OrderUtils.orderStatus(order).toLowerCase();
    if (status == 'completed') return 3;
    if (OrderUtils.isPaid(order)) return 2;
    if (status == 'approved' ||
        status == 'processing' ||
        status == 'ready_for_pickup' ||
        status == 'delivering') {
      return 1;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Submitted', Icons.send_rounded),
      ('Approved', Icons.verified_rounded),
      ('Paid', Icons.payments_rounded),
      ('Completed', Icons.check_circle_rounded),
    ];
    final current = _step;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Row(
        children: List.generate(steps.length, (index) {
          final done = index <= current;
          return Expanded(
            child: Column(
              children: [
                Row(
                  children: [
                    if (index > 0)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: done ? AppColors.primary : AppColors.border,
                        ),
                      ),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: done
                            ? AppColors.primary
                            : AppColors.primarySoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        steps[index].$2,
                        size: 16,
                        color: done ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                    if (index < steps.length - 1)
                      Expanded(
                        child: Container(
                          height: 2,
                          color: index < current
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  steps[index].$1,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                    color: done
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _RejectedCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _RejectedCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final reason =
        order['rejectionReason'] ?? order['rejection_reason'] ?? '-';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: AppRadius.cardBorder,
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.cancel_outlined,
            color: AppColors.danger,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order rejected by cashier',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Reason: $reason',
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.textPrimary,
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

class _InfoCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _InfoCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final metode = OrderUtils.fulfillment(order);
    final isDelivery = metode.toLowerCase() == 'delivery';
    final alamat = order['alamat']?.toString() ?? '';
    final telepon = order['telepon']?.toString() ?? '';
    final email = order['email']?.toString() ?? '';
    final tanggal = OrderUtils.date(order);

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
                Icons.storefront_rounded,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Order Information',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoRow(
            label: 'Fulfillment',
            value: OrderUtils.fulfillmentLabel(metode),
          ),
          _InfoRow(label: 'Customer', value: OrderUtils.buyerName(order)),
          if (isDelivery && alamat.isNotEmpty)
            _InfoRow(label: 'Address', value: alamat),
          if (telepon.isNotEmpty) _InfoRow(label: 'Phone', value: telepon),
          if (email.isNotEmpty) _InfoRow(label: 'Email', value: email),
          if (tanggal != null)
            _InfoRow(
              label: 'Ordered at',
              value: Formatters.tanggalJam(tanggal),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final Map<String, dynamic> order;

  const _ItemsCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final details = OrderUtils.details(order);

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
          Text(
            'Order Items',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          if (details.isEmpty)
            const Text(
              'Product details are not available.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            )
          else
            ...details.map((detail) {
              final produk = detail['produk'];
              final nama =
                  detail['namaProduk']?.toString() ??
                  (produk is Map ? produk['namaProduk']?.toString() : null) ??
                  'Product';
              final jumlah = OrderUtils.toInt(detail['jumlah'], 1);
              final subtotal = OrderUtils.toInt(
                detail['subtotal'],
                OrderUtils.toInt(detail['hargaSatuan']) * jumlah,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$jumlah x $nama',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      Formatters.rupiah(subtotal),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const Divider(height: AppSpacing.xl),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Payment',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                Formatters.rupiah(OrderUtils.toInt(order['totalHarga'])),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final String status;
  final String paymentStatus;
  final bool paid;
  final bool rejected;
  final VoidCallback onPay;

  const _PaymentCard({
    required this.order,
    required this.status,
    required this.paymentStatus,
    required this.paid,
    required this.rejected,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final metode = OrderUtils.paymentMethod(order);
    final menungguPersetujuan = status.toLowerCase() == 'waiting_approval';
    final bisaBayar =
        !rejected &&
        !paid &&
        (status.toLowerCase() == 'approved' ||
            status.toLowerCase() == 'processing' ||
            status.toLowerCase() == 'ready_for_pickup' ||
            status.toLowerCase() == 'delivering');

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
                Icons.payments_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Payment',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              StatusChip.fromPaymentStatus(paymentStatus),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (menungguPersetujuan) ...[
            const Text(
              'Your order is waiting for cashier approval. Payment options will unlock as soon as it is approved.',
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: const LinearProgressIndicator(
                minHeight: 6,
                backgroundColor: AppColors.primarySoft,
              ),
            ),
          ] else if (rejected) ...[
            const Text(
              'This order was rejected, so no payment is needed.',
              style: TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
          ] else if (paid) ...[
            Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Payment received${metode.isEmpty ? '' : ' via ${OrderUtils.paymentMethodLabel(metode)}'}.',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Text(
              metode.isEmpty
                  ? 'Choose a payment method to complete this order.'
                  : 'Continue your ${OrderUtils.paymentMethodLabel(metode)} payment.',
              style: const TextStyle(
                fontSize: 12,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ElevatedButton.icon(
              onPressed: bisaBayar ? onPay : null,
              icon: const Icon(Icons.lock_open_rounded, size: 19),
              label: Text(metode.isEmpty ? 'Choose Payment' : 'Open Payment'),
            ),
          ],
        ],
      ),
    );
  }
}
