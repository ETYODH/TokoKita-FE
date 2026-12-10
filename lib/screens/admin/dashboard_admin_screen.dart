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
import '../../widgets/refresh_icon_button.dart';
import '../../widgets/section_header.dart';
import '../auth/login_staff_screen.dart';
import '../kasir/permintaan_pesanan_screen.dart';
import '../kasir/riwayat_transaksi_screen.dart';
import 'daftar_akun_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with AutoRefreshMixin {
  List<dynamic> _transaksis = [];
  bool _loading = true;
  bool _refreshing = false;
  bool _sedangMemuat = false;
  String _username = 'Admin';
  DateTime? _terakhirDiperbarui;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  /// Admin melihat transaksi baru maksimal 15 detik setelah masuk, tanpa perlu
  /// restart aplikasi.
  @override
  Duration get autoRefreshInterval => const Duration(seconds: 15);

  @override
  Future<void> onAutoRefresh() => _fetchTransaksi(silent: true);

  @override
  void initState() {
    super.initState();
    _muatSemua();
  }

  Future<void> _muatSemua() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _username = prefs.getString('username') ?? 'Admin');

    RealtimeService.instance.connect();
    _realtimeSub = RealtimeService.instance.events.listen((event) {
      if (event.name == 'order:new' ||
          event.name == 'order:updated' ||
          event.name == 'payment:cash-requested') {
        _fetchTransaksi(silent: true);
      }
    });

    await _fetchTransaksi();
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

  /// Refresh manual dari tombol di header / tarik ke bawah.
  Future<void> _refreshManual() => _fetchTransaksi(silent: true);

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Ringkasan periode yang sama dengan grafik (7 hari terakhir) supaya angka
  /// di kartu statistik selalu cocok dengan total batang grafik.
  /// Hanya transaksi yang sudah dibayar yang dihitung sebagai pendapatan.
  List<dynamic> get _transaksiTerbayar => _transaksis.where((trx) {
    if (trx is! Map) return false;
    return OrderUtils.isPaid(Map<String, dynamic>.from(trx));
  }).toList();

  List<_HariData> get _dataMingguan => _KartuGrafik.hitung(_transaksiTerbayar);

  int get _totalPendapatan {
    final data = _transaksiTerbayar;
    final bool adaTanggal = data.any(
      (trx) => Formatters.tanggalTransaksi(trx) != null,
    );
    if (!adaTanggal) {
      // Data lama tanpa tanggal: tetap tampilkan total keseluruhan.
      return data.fold(
        0,
        (sum, trx) => sum + (trx is Map ? _toInt(trx['totalHarga']) : 0),
      );
    }
    return _dataMingguan.fold(0, (sum, hari) => sum + hari.total);
  }

  int get _totalTransaksi {
    final data = _transaksiTerbayar;
    final bool adaTanggal = data.any(
      (trx) => Formatters.tanggalTransaksi(trx) != null,
    );
    if (!adaTanggal) return data.length;
    return _dataMingguan.fold(0, (sum, hari) => sum + hari.jumlah);
  }

  Future<void> _logout() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out of your account?'),
        content: const Text('You need to log in again for the admin area.'),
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

  Future<void> _buka(Widget page) async {
    await Navigator.push(context, SharedAxisPageRoute(page: page));
    if (!mounted) return;
    _refreshManual();
  }

  @override
  Widget build(BuildContext context) {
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
                totalPendapatan: _totalPendapatan,
                totalTransaksi: _totalTransaksi,
                onLogout: _logout,
                onRefresh: _refreshManual,
                refreshing: _loading || _refreshing,
                terakhirDiperbarui: _terakhirDiperbarui,
              ),
              const SizedBox(height: AppSpacing.xl),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: _KartuGrafik(transaksi: _transaksis),
              ),

              const SizedBox(height: AppSpacing.xxl),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(title: 'Admin Menu'),
              ),
              const SizedBox(height: AppSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.cardBorder,
                    boxShadow: AppShadows.soft,
                  ),
                  child: Column(
                    children: [
                      _MenuAdmin(
                        icon: Icons.people_alt_outlined,
                        title: 'Manage Staff Accounts',
                        subtitle: 'Add & view cashier/admin accounts',
                        onTap: () async {
                          await Navigator.push(
                            context,
                            SharedAxisPageRoute(page: DaftarAkunScreen()),
                          );
                          if (!mounted) return;
                          _refreshManual();
                        },
                      ),
                      const Divider(indent: 68),
                      _MenuAdmin(
                        icon: Icons.receipt_long_outlined,
                        title: 'Transaction History',
                        subtitle: 'All incoming orders',
                        onTap: () => _buka(
                          RiwayatTransaksiScreen(initialData: _transaksis),
                        ),
                      ),
                      const Divider(indent: 68),
                      _MenuAdmin(
                        icon: Icons.assignment_outlined,
                        title: 'Order Requests',
                        subtitle: 'Approve or reject customer orders',
                        onTap: () => _buka(const PermintaanPesananScreen()),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.xxl),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: SectionHeader(title: 'Recent Transactions'),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_transaksis.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.lg,
                  ),
                  child: Text(
                    'No transactions yet. Data will appear after a customer checks out.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: _RingkasTransaksi(
                    transaksis: _transaksis.take(3).toList(),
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
// Header gradient + statistik
// ---------------------------------------------------------------------------
class _Header extends StatelessWidget {
  final String username;
  final int totalPendapatan;
  final int totalTransaksi;
  final VoidCallback onLogout;
  final VoidCallback onRefresh;
  final bool refreshing;
  final DateTime? terakhirDiperbarui;

  const _Header({
    required this.username,
    required this.totalPendapatan,
    required this.totalTransaksi,
    required this.onLogout,
    required this.onRefresh,
    required this.refreshing,
    required this.terakhirDiperbarui,
  });

  @override
  Widget build(BuildContext context) {
    final tanggal = Formatters.tanggalPanjang(DateTime.now());
    final subtitle = terakhirDiperbarui == null
        ? 'Admin Panel • $tanggal'
        : 'Admin Panel • $tanggal • Updated ${Formatters.jam(terakhirDiperbarui!)}';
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
                          Icons.admin_panel_settings_rounded,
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
                  Row(
                    children: [
                      Expanded(
                        child: _KartuStat(
                          icon: Icons.payments_outlined,
                          label: 'Revenue (7 days)',
                          value: Formatters.rupiahRingkas(totalPendapatan),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _KartuStat(
                          icon: Icons.receipt_long_outlined,
                          label: 'Transactions (7 days)',
                          value: '$totalTransaksi',
                        ),
                      ),
                    ],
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

class _KartuStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _KartuStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardBorder,
        boxShadow: AppShadows.float,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: AppColors.primary),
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
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Grafik batang 7 hari (tanpa package tambahan)
// ---------------------------------------------------------------------------
class _HariData {
  final DateTime tanggal;
  final int total;
  final int jumlah;

  _HariData({required this.tanggal, required this.total, required this.jumlah});
}

class _KartuGrafik extends StatelessWidget {
  final List<dynamic> transaksi;

  const _KartuGrafik({required this.transaksi});

  static const List<String> _labelHari = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _tanggal(dynamic trx) => Formatters.tanggalTransaksi(trx);

  static List<_HariData> hitung(List<dynamic> transaksi) {
    final now = DateTime.now();
    final hasil = <_HariData>[];

    for (int i = 6; i >= 0; i--) {
      final hari = DateTime(now.year, now.month, now.day - i);
      int total = 0;
      int jumlah = 0;

      for (final trx in transaksi) {
        final tgl = _tanggal(trx);
        if (tgl == null) continue;
        if (tgl.year == hari.year &&
            tgl.month == hari.month &&
            tgl.day == hari.day) {
          total += trx is Map ? _toInt(trx['totalHarga']) : 0;
          jumlah++;
        }
      }

      hasil.add(_HariData(tanggal: hari, total: total, jumlah: jumlah));
    }

    return hasil;
  }

  @override
  Widget build(BuildContext context) {
    final data = hitung(transaksi);
    final totalMinggu = data.fold(0, (sum, d) => sum + d.total);
    final maxTotal = data.fold(0, (max, d) => d.total > max ? d.total : max);
    final bool adaTanggal = transaksi.any((trx) => _tanggal(trx) != null);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Revenue for the Last 7 Days',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Store performance summary',
                      style: TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.rupiahRingkas(totalMinggu),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const Text(
                    '7 days',
                    style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          if (!adaTanggal)
            const SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  'The chart appears after transactions have a date.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ),
            )
          else
            SizedBox(
              height: 150,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (int i = 0; i < data.length; i++)
                    Expanded(
                      child: _Batang(
                        data: data[i],
                        maxTotal: maxTotal,
                        label: _labelHari[data[i].tanggal.weekday - 1],
                        hariIni: i == data.length - 1,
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

class _Batang extends StatelessWidget {
  final _HariData data;
  final int maxTotal;
  final String label;
  final bool hariIni;

  const _Batang({
    required this.data,
    required this.maxTotal,
    required this.label,
    required this.hariIni,
  });

  @override
  Widget build(BuildContext context) {
    final double rasio = maxTotal <= 0 ? 0 : data.total / maxTotal;
    final double tinggi = data.total <= 0 ? 4 : 10 + (rasio * 82);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            data.total <= 0 ? '-' : Formatters.rupiahRingkas(data.total),
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w600,
              color: data.total <= 0
                  ? AppColors.textMuted
                  : AppColors.primaryDark,
            ),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          width: 16,
          height: tinggi,
          decoration: BoxDecoration(
            color: hariIni
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.35),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(6),
              bottom: Radius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: hariIni ? FontWeight.w700 : FontWeight.w400,
            color: hariIni ? AppColors.primaryDark : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Menu admin & daftar transaksi ringkas
// ---------------------------------------------------------------------------
class _MenuAdmin extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuAdmin({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: AppColors.primaryDark),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          size: 20,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class _RingkasTransaksi extends StatelessWidget {
  final List<dynamic> transaksis;

  const _RingkasTransaksi({required this.transaksis});

  static int _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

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
        child: Column(
          children: [
            for (int i = 0; i < transaksis.length; i++) ...[
              if (i > 0) const Divider(indent: AppSpacing.lg),
              Builder(
                builder: (context) {
                  final trx = transaksis[i] as Map;
                  final nama =
                      (trx['namaPembeli'] ?? trx['nama_pembeli'] ?? 'Customer')
                          .toString();
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 2,
                    ),
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    title: Text(
                      'Order #${trx['id'] ?? '-'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      nama,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: Text(
                      Formatters.rupiah(_toInt(trx['totalHarga'])),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
