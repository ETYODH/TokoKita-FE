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
import '../../widgets/refresh_icon_button.dart';
import '../../widgets/transaction_card.dart';

class RiwayatTransaksiScreen extends StatefulWidget {
  /// Data awal dari Dashboard Kasir supaya halaman langsung terisi.
  final List<dynamic>? initialData;

  const RiwayatTransaksiScreen({super.key, this.initialData});

  @override
  State<RiwayatTransaksiScreen> createState() => _RiwayatTransaksiScreenState();
}

class _RiwayatTransaksiScreenState extends State<RiwayatTransaksiScreen>
    with AutoRefreshMixin {
  static const List<String> _filterLabel = ['All', 'Completed', 'Pending'];

  late List<dynamic> _transaksis = widget.initialData ?? [];
  late bool _loading = (widget.initialData ?? []).isEmpty;
  bool _refreshing = false;
  bool _sedangMemuat = false;
  int _filter = 0;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  /// Riwayat juga ikut ter-update otomatis tanpa restart aplikasi.
  @override
  Duration get autoRefreshInterval => const Duration(seconds: 15);

  @override
  Future<void> onAutoRefresh() => _fetch(silent: true);

  @override
  void initState() {
    super.initState();
    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      if (event.name == 'order:new' ||
          event.name == 'order:updated' ||
          event.name == 'payment:cash-requested') {
        _fetch(silent: true);
      }
    });
    _fetch(silent: _transaksis.isNotEmpty);
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  Future<void> _fetch({bool silent = false}) async {
    if (_sedangMemuat) return;
    _sedangMemuat = true;

    if (silent) {
      if (mounted) setState(() => _refreshing = true);
    } else {
      setState(() => _loading = true);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final data = await ApiService.getAllTransaksi(token);

      if (!mounted) return;
      setState(() {
        // Jaringan bermasalah membuat API mengembalikan list kosong. Saat
        // refresh diam-diam, pertahankan data lama agar tidak tampak hilang.
        final gagalDiamDiam = silent && data.isEmpty && _transaksis.isNotEmpty;
        if (!gagalDiamDiam) {
          _transaksis = data;
        }
        _loading = false;
      });
    } finally {
      _sedangMemuat = false;
      if (mounted) setState(() => _refreshing = false);
    }
  }

  bool _cocokFilter(dynamic trx) {
    if (_filter == 0) return true;
    if (trx is! Map) return false;

    final order = Map<String, dynamic>.from(trx);
    final status = OrderUtils.orderStatus(order).toLowerCase();
    final selesai = status == 'completed';
    final aktif =
        status == 'waiting_approval' ||
        status == 'approved' ||
        status == 'processing' ||
        status == 'ready_for_pickup' ||
        status == 'delivering';

    return _filter == 1 ? selesai : aktif;
  }

  int get _pendapatan => _transaksis.fold(0, (sum, trx) {
    if (trx is! Map) return sum;
    final order = Map<String, dynamic>.from(trx);
    if (!OrderUtils.isPaid(order)) return sum;
    return sum + OrderUtils.toInt(order['totalHarga']);
  });

  @override
  Widget build(BuildContext context) {
    final data = _transaksis.where(_cocokFilter).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Transaction History'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
        actions: [
          RefreshIconButton(
            loading: _refreshing || _loading,
            onPressed: () => _fetch(silent: true),
            tooltip: 'Refresh data',
            color: AppColors.textPrimary,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _fetch(silent: true),
        color: AppColors.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _InfoPill(
                        icon: Icons.receipt_long_rounded,
                        label: '${_transaksis.length} transactions',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _InfoPill(
                        icon: Icons.payments_outlined,
                        label: Formatters.rupiahRingkas(_pendapatan),
                        highlight: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  itemCount: _filterLabel.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final selected = _filter == index;
                    return GestureDetector(
                      onTap: () => setState(() => _filter = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                        child: Text(
                          _filterLabel[index],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (data.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No transactions',
                  subtitle: 'No transactions for this filter.',
                  actionLabel: 'Reload',
                  onAction: () => _fetch(),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                sliver: SliverList.separated(
                  itemCount: data.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) =>
                      TransactionCard(trx: data[index] as Map<String, dynamic>),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoPill({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight ? AppColors.primarySoft : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: highlight ? AppColors.primaryDark : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: highlight
                    ? AppColors.primaryDark
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
