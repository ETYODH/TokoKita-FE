import 'dart:async';

import 'package:flutter/material.dart';

/// Refresh otomatis untuk halaman yang menampilkan data dari server.
///
/// Pemakai cukup meng-override [onAutoRefresh] dan (opsional)
/// [autoRefreshInterval]. Timer berhenti sendiri saat halaman tidak terlihat,
/// dan data langsung dimuat ulang saat aplikasi kembali ke foreground. Jadi
/// halaman tidak perlu di-restart agar datanya terbaru.
mixin AutoRefreshMixin<T extends StatefulWidget> on State<T> {
  Timer? _timer;
  AppLifecycleListener? _lifecycleListener;
  bool _sedangMemuatOtomatis = false;

  /// Jeda antar refresh otomatis. Default 30 detik.
  Duration get autoRefreshInterval => const Duration(seconds: 30);

  /// Matikan dengan `false` bila halaman tidak butuh refresh otomatis.
  bool get autoRefreshAktif => true;

  /// Muat ulang data tanpa menampilkan loading penuh.
  Future<void> onAutoRefresh();

  @override
  void initState() {
    super.initState();
    if (autoRefreshAktif) {
      _mulaiTimer();
    }
    _lifecycleListener = AppLifecycleListener(onResume: _refreshOtomatis);
  }

  void _mulaiTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(autoRefreshInterval, (_) => _refreshOtomatis());
  }

  /// Hanya refresh saat halaman ini yang sedang tampil di atas layar, supaya
  /// request tidak menumpuk ketika user membuka halaman lain.
  bool get _halamanTerlihat {
    if (!mounted) return false;
    final route = ModalRoute.of(context);
    return route == null || route.isCurrent;
  }

  Future<void> _refreshOtomatis() async {
    if (_sedangMemuatOtomatis || !_halamanTerlihat) return;
    _sedangMemuatOtomatis = true;
    try {
      await onAutoRefresh();
    } catch (_) {
      // Kegagalan refresh otomatis tidak boleh mengganggu UI.
    } finally {
      _sedangMemuatOtomatis = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycleListener?.dispose();
    super.dispose();
  }
}
