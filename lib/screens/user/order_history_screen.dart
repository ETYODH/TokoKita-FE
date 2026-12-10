import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../utils/auto_refresh_mixin.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/transaction_card.dart';
import 'order_status_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with AutoRefreshMixin {
  bool _loading = true;
  List<dynamic> _orders = [];
  String _error = '';
  String _token = '';
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  @override
  Duration get autoRefreshInterval => const Duration(seconds: 10);

  @override
  Future<void> onAutoRefresh() => _loadOrders(silent: true);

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
      if (event.name == 'order:new' || event.name == 'order:updated') {
        _loadOrders(silent: true);
      }
    });

    await _loadOrders();
  }

  Future<void> _loadOrders({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }

    if (_token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Your session has expired. Please log in again.';
        _orders = [];
      });
      return;
    }

    final data = await ApiService.getTransaksiSaya(_token);
    if (!mounted) return;
    setState(() {
      final gagalDiamDiam = silent && data.isEmpty && _orders.isNotEmpty;
      if (!gagalDiamDiam) _orders = data;
      _loading = false;
    });
  }

  Future<void> _bukaPesanan(Map<String, dynamic> order) async {
    await Navigator.push(
      context,
      SharedAxisPageRoute(
        page: OrderStatusScreen(
          orderId: (order['id'] as num?)?.toInt() ?? 0,
          initialOrder: order,
        ),
      ),
    );
    if (!mounted) return;
    _loadOrders(silent: true);
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'My Orders',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: AppColors.primaryDark),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadOrders(silent: true),
        color: AppColors.primary,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  Text(
                    'Track cashier approval, payment, and delivery in real time. Pull down to refresh.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Text(
                          _error,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  if (_orders.isEmpty && _error.isEmpty)
                    const EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'No orders yet',
                      subtitle:
                          'When you place an order, approval and payment updates will show up here.',
                    )
                  else
                    ..._orders.map((o) {
                      if (o is! Map) return const SizedBox.shrink();
                      final order = Map<String, dynamic>.from(o);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: TransactionCard(
                          trx: order,
                          showBuyerName: false,
                          onOpen: () => _bukaPesanan(order),
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}
