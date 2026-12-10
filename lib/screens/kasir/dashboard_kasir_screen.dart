import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_transitions.dart';
import '../../config/theme.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';
import '../../utils/auto_refresh_mixin.dart';
import '../../utils/formatters.dart';
import '../../utils/order_utils.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/refresh_icon_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_card.dart';
import '../auth/login_staff_screen.dart';
import 'kelola_produk_screen.dart';
import 'permintaan_pesanan_screen.dart';
import 'riwayat_transaksi_screen.dart';

class DashboardKasirScreen extends StatefulWidget {
  const DashboardKasirScreen({super.key});

  @override
  State<DashboardKasirScreen> createState() => _DashboardKasirScreenState();
}

class _DashboardKasirScreenState extends State<DashboardKasirScreen>
    with AutoRefreshMixin {
  List<dynamic> _transaksis = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _sedangMemuat = false;
  String _username = 'Cashier';
  int _pendingCount = 0;
  String _token = '';
  DateTime? _terakhirDiperbarui;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  /// Kasir melihat pesanan baru maksimal 15 detik setelah masuk, tanpa perlu
  /// restart aplikasi.
  @override
  Duration get autoRefreshInterval => const Duration(seconds: 15);

  @override
  Future<void> onAutoRefresh() async {
    await _fetchTransaksi(silent: true);
    await _fetchPendingCount();
  }

  @override
  void initState() {
    super.initState();
    _muatSemua();
  }

  Future<void> _muatSemua() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _username = prefs.getString('username') ?? 'Cashier';
      _token = prefs.getString('token') ?? '';
    });

    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      if (event.name == 'order:new' ||
          event.name == 'order:updated' ||
          event.name == 'payment:cash-requested') {
        _fetchTransaksi(silent: true);
        _fetchPendingCount();
      }
    });

    await _fetchTransaksi();
    await _fetchPendingCount();
  }

  Future<void> _fetchPendingCount() async {
    if (_token.isEmpty) return;
    final data = await ApiService.getPendingOrders(_token);
    if (!mounted) return;
    setState(() {
      _pendingCount = data.where((order) {
        if (order is! Map) return false;
        return OrderUtils.isWaitingApproval(Map<String, dynamic>.from(order));
      }).length;
    });
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  Future<void> _fetchTransaksi({bool silent = false}) async {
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
        // Saat refresh diam-diam gagal (API mengembalikan list kosong karena
        // jaringan bermasalah), pertahankan data lama agar layar tidak kosong.
        final gagalDiamDiam = silent && data.isEmpty && _transaksis.isNotEmpty;
        if (!gagalDiamDiam) {
          _transaksis = data;
          _terakhirDiperbarui = DateTime.now();
        }
        _loading = false;
      });
    } finally {
      _sedangMemuat = false;
      if (mounted) setState(() => _refreshing = false);
    }
  }

  /// Refresh manual dari tombol di header.
  Future<void> _refreshManual() async {
    await _fetchTransaksi(silent: true);
    await _fetchPendingCount();
  }

  void _bukaPermintaanPesanan() {
    Navigator.push(
      context,
      SharedAxisPageRoute(page: const PermintaanPesananScreen()),
    ).then((_) => _refreshManual());
  }

  // --- Ringkasan hari ini ------------------------------------------------
  List<dynamic> get _transaksiHariIni {
    final tanggal = _transaksis.map(Formatters.tanggalTransaksi).toList();
    final bool adaTanggal = tanggal.any((d) => d != null);
    final now = DateTime.now();

    return _transaksis.where((trx) {
      final date = Formatters.tanggalTransaksi(trx);
      if (!adaTanggal) return true; // data lama tanpa tanggal -> hitung semua
      if (date == null) return false;
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).toList();
  }

  int get _pendapatanHariIni => _transaksiHariIni.fold(0, (sum, trx) {
    if (trx is! Map) return sum;
    return sum + _toInt(trx['totalHarga']);
  });

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _logout() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out of your account?'),
        content: const Text(
          'You need to log in again to access the cashier area.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Log Out',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    await ApiService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      FadePageRoute(page: const LoginStaffScreen()),
      (route) => false,
    );
  }

  void _bukaRiwayat() {
    Navigator.push(
      context,
      SharedAxisPageRoute(
        page: RiwayatTransaksiScreen(initialData: _transaksis),
      ),
    ).then((_) => _refreshManual());
  }

  @override
  Widget build(BuildContext context) {
    final int jumlahHariIni = _transaksiHariIni.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: _refreshManual,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                username: _username,
                onLogout: _logout,
                onRefresh: _refreshManual,
                refreshing: _loading || _refreshing,
                terakhirDiperbarui: _terakhirDiperbarui,
                jumlahTransaksi: jumlahHariIni,
                pendapatan: _pendapatanHariIni,
              ),
              const SizedBox(height: AppSpacing.xl),

              // ---------------- Menu Cepat ----------------
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(title: 'Quick Menu'),
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickMenu(
                        icon: Icons.inventory_2_rounded,
                        title: 'Manage\nProducts',
                        subtitle: 'Add & edit',
                        onTap: () => Navigator.push(
                          context,
                          SharedAxisPageRoute(page: KelolaProdukScreen()),
                        ).then((_) => _refreshManual()),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _QuickMenu(
                        icon: Icons.receipt_long_rounded,
                        title: 'Transaction\nHistory',
                        subtitle: 'All orders',
                        onTap: _bukaRiwayat,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _PermintaanPesananCard(
                  jumlah: _pendingCount,
                  onTap: _bukaPermintaanPesanan,
                ),
              ),

              const SizedBox(height: AppSpacing.xxl),

              // ---------------- Pesanan Masuk ----------------
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(
                  title: 'Incoming Orders',
                  actionLabel: _transaksis.isEmpty ? null : 'View All',
                  onAction: _bukaRiwayat,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_loading)
                const _DaftarPesananSkeleton()
              else if (_transaksis.isEmpty)
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No incoming orders yet',
                  subtitle: 'Customer orders will appear here automatically.',
                  actionLabel: 'Reload',
                  onAction: _refreshManual,
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: _transaksis
                        .map(
                          (trx) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: TransactionCard(trx: trx),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header hijau + kartu ringkasan
// ---------------------------------------------------------------------------
class _Header extends StatelessWidget {
  final String username;
  final VoidCallback onLogout;
  final VoidCallback onRefresh;
  final bool refreshing;
  final DateTime? terakhirDiperbarui;
  final int jumlahTransaksi;
  final int pendapatan;

  const _Header({
    required this.username,
    required this.onLogout,
    required this.onRefresh,
    required this.refreshing,
    required this.terakhirDiperbarui,
    required this.jumlahTransaksi,
    required this.pendapatan,
  });

  @override
  Widget build(BuildContext context) {
    final tanggal = Formatters.tanggalPanjang(DateTime.now());
    final subtitle = terakhirDiperbarui == null
        ? tanggal
        : '$tanggal • Updated ${Formatters.jam(terakhirDiperbarui!)}';
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -50,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -30,
            bottom: 10,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris salam
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.badge_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, $username',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      RefreshIconButton(
                        loading: refreshing,
                        onPressed: onRefresh,
                        tooltip: 'Refresh data',
                      ),
                      IconButton(
                        tooltip: 'Logout',
                        onPressed: onLogout,
                        icon: const Icon(
                          Icons.logout_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // Kartu ringkasan
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.cardBorder,
                      boxShadow: AppShadows.float,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _StatItem(
                            icon: Icons.shopping_bag_outlined,
                            label: "Today's Transactions",
                            value: '$jumlahTransaksi',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 44,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: _StatItem(
                            icon: Icons.payments_outlined,
                            label: 'Revenue',
                            value: Formatters.rupiahRingkas(pendapatan),
                            highlight: true,
                          ),
                        ),
                      ],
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

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 15,
                color: highlight ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.3,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: highlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu menu cepat
// ---------------------------------------------------------------------------
class _QuickMenu extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickMenu({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 21, color: AppColors.primaryDark),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Menu Permintaan Pesanan
// ---------------------------------------------------------------------------
class _PermintaanPesananCard extends StatelessWidget {
  final int jumlah;
  final VoidCallback onTap;

  const _PermintaanPesananCard({required this.jumlah, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.soft,
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: jumlah > 0
                        ? AppColors.warning.withValues(alpha: 0.15)
                        : AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.assignment_rounded,
                    size: 23,
                    color: jumlah > 0
                        ? AppColors.warning
                        : AppColors.primaryDark,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order Requests',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        jumlah > 0
                            ? '$jumlah order${jumlah == 1 ? '' : 's'} need your review'
                            : 'No orders waiting for approval',
                        style: TextStyle(
                          fontSize: 11,
                          color: jumlah > 0
                              ? AppColors.warning
                              : AppColors.textMuted,
                          fontWeight: jumlah > 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (jumlah > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      jumlah > 99 ? '99+' : '$jumlah',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Skeleton daftar pesanan
// ---------------------------------------------------------------------------
class _DaftarPesananSkeleton extends StatelessWidget {
  const _DaftarPesananSkeleton();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            height: 84,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.cardBorder,
            ),
            child: Row(
              children: [
                const SizedBox(width: AppSpacing.md),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9EEEA),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 120,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9EEEA),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 80,
                        height: 10,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9EEEA),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
