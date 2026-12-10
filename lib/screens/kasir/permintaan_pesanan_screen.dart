import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../utils/auto_refresh_mixin.dart';
import '../../utils/formatters.dart';
import '../../utils/order_utils.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_chip.dart';

/// Menu kasir "Permintaan Pesanan".
///
/// Kasir melihat pesanan yang menunggu persetujuan, menyetujui/menolak dengan
/// alasan wajib, dan mengonfirmasi pembayaran tunai. Data diperbarui realtime
/// lewat Socket.IO, dengan polling sebagai fallback.
class PermintaanPesananScreen extends StatefulWidget {
  const PermintaanPesananScreen({super.key});

  @override
  State<PermintaanPesananScreen> createState() => _PermintaanPesananScreenState();
}

class _PermintaanPesananScreenState extends State<PermintaanPesananScreen>
    with AutoRefreshMixin {
  List<dynamic> _orders = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _sedangMemuat = false;
  String _token = '';
  String _filter = 'waiting_approval';
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  @override
  Duration get autoRefreshInterval => const Duration(seconds: 10);

  @override
  Future<void> onAutoRefresh() => _fetchOrders(silent: true);

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token') ?? '';

    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      if (event.name == 'order:new' ||
          event.name == 'order:updated' ||
          event.name == 'payment:cash-requested') {
        _fetchOrders(silent: true);
      }
    });

    await _fetchOrders();
  }

  Future<void> _fetchOrders({bool silent = false}) async {
    if (_sedangMemuat) return;
    _sedangMemuat = true;

    if (silent) {
      if (mounted) setState(() => _refreshing = true);
    } else if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final data = await ApiService.getPendingOrders(_token);
      if (!mounted) return;
      setState(() {
        final gagalDiamDiam = silent && data.isEmpty && _orders.isNotEmpty;
        if (!gagalDiamDiam) _orders = data;
        _loading = false;
      });
    } finally {
      _sedangMemuat = false;
      if (mounted) setState(() => _refreshing = false);
    }
  }

  List<Map<String, dynamic>> get _semua => _orders
      .whereType<Map>()
      .map((order) => Map<String, dynamic>.from(order))
      .toList();

  int _jumlah(String status) => _semua
      .where(
        (order) => OrderUtils.orderStatus(order).toLowerCase() == status,
      )
      .length;

  List<Map<String, dynamic>> get _terfilter {
    if (_filter == 'all') return _semua;
    return _semua
        .where(
          (order) => OrderUtils.orderStatus(order).toLowerCase() == _filter,
        )
        .toList();
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waiting = _jumlah('waiting_approval');
    final approved = _jumlah('approved');
    final list = _terfilter;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Order Requests'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Refresh requests',
            onPressed: _refreshing ? null : () => _fetchOrders(silent: true),
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetchOrders(silent: true),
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
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: AppRadius.cardBorder,
                boxShadow: AppShadows.float,
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.assignment_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Review customer orders',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$waiting waiting approval • $approved approved',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _FilterChip(
                    label: 'Waiting ($waiting)',
                    selected: _filter == 'waiting_approval',
                    onTap: () =>
                        setState(() => _filter = 'waiting_approval'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _FilterChip(
                    label: 'Approved ($approved)',
                    selected: _filter == 'approved',
                    onTap: () => setState(() => _filter = 'approved'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _FilterChip(
                    label: 'All',
                    selected: _filter == 'all',
                    onTap: () => setState(() => _filter = 'all'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 60),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (list.isEmpty)
              EmptyState(
                icon: Icons.inbox_rounded,
                title: 'No order requests',
                subtitle: _filter == 'waiting_approval'
                    ? 'New orders from customers will appear here automatically.'
                    : 'There are no orders in this tab right now.',
                actionLabel: 'Reload',
                onAction: () => _fetchOrders(silent: true),
              )
            else
              ...list.map(
                (order) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: _RequestCard(
                    key: ValueKey(order['id']),
                    order: order,
                    token: _token,
                    onChanged: () => _fetchOrders(silent: true),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatefulWidget {
  final Map<String, dynamic> order;
  final String token;
  final VoidCallback onChanged;

  const _RequestCard({
    super.key,
    required this.order,
    required this.token,
    required this.onChanged,
  });

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _busy = false;
  bool _expanded = true;

  Map<String, dynamic> get order => widget.order;

  String get _status => OrderUtils.orderStatus(order).toLowerCase();

  String get _paymentStatus =>
      OrderUtils.paymentStatus(order).toLowerCase();

  String get _metode => OrderUtils.paymentMethod(order).toLowerCase();

  bool get _isDelivery =>
      OrderUtils.fulfillment(order).toLowerCase() == 'delivery';

  int get _id => OrderUtils.toInt(order['id']);

  int get _total => OrderUtils.toInt(order['totalHarga']);

  Future<void> _jalankan(
    Future<ApiResult> Function() aksi, {
    String? sukses,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await aksi();
    if (!mounted) return;
    setState(() => _busy = false);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(result.ok ? (sukses ?? result.message) : result.message),
          backgroundColor: result.ok ? AppColors.primaryDark : AppColors.danger,
        ),
      );

    if (result.ok) widget.onChanged();
  }

  Future<void> _approve() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve this order?'),
        content: Text(
          'Order ${OrderUtils.orderCode(order)} will be approved and the customer can continue to payment.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await _jalankan(
      () => ApiService.approveOrder(_id, widget.token),
      sukses: 'Order approved.',
    );
  }

  Future<void> _reject() async {
    final controller = TextEditingController();
    final alasan = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A rejection reason is required and will be sent to the customer.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Rejection reason',
                hintText: 'e.g. Item is out of stock today',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              Navigator.pop(context, value);
            },
            child: const Text(
              'Reject Order',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (alasan == null || alasan.isEmpty) return;

    await _jalankan(
      () => ApiService.rejectOrder(_id, alasan, widget.token),
      sukses: 'Order rejected and the reason was sent.',
    );
  }

  Future<void> _confirmCash() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm cash received?'),
        content: Text(
          'Confirm that you have received ${Formatters.rupiah(_total)} for order ${OrderUtils.orderCode(order)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    await _jalankan(
      () => ApiService.confirmCashPayment(_id, widget.token),
      sukses: 'Cash payment confirmed.',
    );
  }

  Future<void> _ubahStatus(String status, String label) async {
    await _jalankan(
      () => ApiService.updateOrderStatus(_id, status, widget.token),
      sukses: label,
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = OrderUtils.details(order);
    final alamat = order['alamat']?.toString() ?? '';
    final telepon = order['telepon']?.toString() ?? '';
    final tanggal = OrderUtils.date(order);
    final paid = _paymentStatus == 'paid';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: AppRadius.cardBorder,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 21,
                      color: AppColors.primaryDark,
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
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          OrderUtils.buyerName(order),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Formatters.rupiah(_total),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusChip.fromOrderStatus(_status),
                      const SizedBox(height: 4),
                      StatusChip.fromPaymentStatus(_paymentStatus),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            _MetaPill(
                              icon: _isDelivery
                                  ? Icons.local_shipping_rounded
                                  : Icons.storefront_rounded,
                              label: OrderUtils.fulfillmentLabel(
                                OrderUtils.fulfillment(order),
                              ),
                            ),
                            _MetaPill(
                              icon: Icons.payments_outlined,
                              label: _metode.isEmpty
                                  ? 'No payment method'
                                  : OrderUtils.paymentMethodLabel(_metode),
                            ),
                            if (tanggal != null)
                              _MetaPill(
                                icon: Icons.schedule_rounded,
                                label: Formatters.tanggalJam(tanggal),
                              ),
                          ],
                        ),
                        if (_isDelivery) ...[
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Delivery address',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  alamat.isEmpty ? '-' : alamat,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.5,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                if (telepon.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Phone: $telepon',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        const Text(
                          'Products',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        if (details.isEmpty)
                          const Text(
                            'Product details are not available.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          )
                        else
                          ...details.map((detail) {
                            final produk = detail['produk'];
                            final nama =
                                detail['namaProduk']?.toString() ??
                                (produk is Map
                                    ? produk['namaProduk']?.toString()
                                    : null) ??
                                'Product';
                            final jumlah = OrderUtils.toInt(
                              detail['jumlah'],
                              1,
                            );
                            final subtotal = OrderUtils.toInt(
                              detail['subtotal'],
                              OrderUtils.toInt(detail['hargaSatuan']) *
                                  jumlah,
                            );
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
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
                        if (_busy)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 6),
                            child: LinearProgressIndicator(minHeight: 4),
                          )
                        else ...[
                          if (_status == 'waiting_approval')
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: _reject,
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.danger,
                                      side: const BorderSide(
                                        color: AppColors.danger,
                                      ),
                                      minimumSize: const Size(0, 44),
                                    ),
                                    child: const Text('Reject'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _approve,
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(0, 44),
                                    ),
                                    child: const Text('Approve'),
                                  ),
                                ),
                              ],
                            )
                          else if (_status == 'approved' &&
                              _metode == 'cash' &&
                              !paid)
                            ElevatedButton.icon(
                              onPressed: _confirmCash,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 44),
                              ),
                              icon: const Icon(
                                Icons.payments_rounded,
                                size: 18,
                              ),
                              label: const Text('Confirm Cash Received'),
                            )
                          else if (!paid)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(AppSpacing.md),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _metode == 'cash'
                                    ? 'Waiting for the customer to pay cash at the store.'
                                    : 'Waiting for the customer to complete the ${OrderUtils.paymentMethodLabel(_metode)} payment.',
                                style: const TextStyle(
                                  fontSize: 11,
                                  height: 1.5,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            )
                          else ...[
                            if (_status == 'approved')
                              ElevatedButton(
                                onPressed: () => _ubahStatus(
                                  'processing',
                                  'Order is now being processed.',
                                ),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                child: const Text('Start Processing'),
                              )
                            else if (_status == 'processing')
                              ElevatedButton(
                                onPressed: () => _ubahStatus(
                                  _isDelivery
                                      ? 'delivering'
                                      : 'ready_for_pickup',
                                  _isDelivery
                                      ? 'Order is now delivering.'
                                      : 'Order is ready for pickup.',
                                ),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                child: Text(
                                  _isDelivery
                                      ? 'Start Delivering'
                                      : 'Ready for Pickup',
                                ),
                              )
                            else if (_status == 'ready_for_pickup' ||
                                _status == 'delivering')
                              ElevatedButton(
                                onPressed: () => _ubahStatus(
                                  'completed',
                                  'Order completed.',
                                ),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                child: const Text('Complete Order'),
                              ),
                          ],
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
