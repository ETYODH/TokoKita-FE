import 'package:flutter/material.dart';

/// Tombol refresh ringkas untuk header (gradient hijau).
///
/// Saat [loading] bernilai true tombol berubah menjadi spinner kecil dan
/// tidak bisa ditekan, sehingga user tetap mendapat umpan balik tanpa harus
/// memuat ulang aplikasi.
class RefreshIconButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;
  final String tooltip;
  final Color color;

  const RefreshIconButton({
    super.key,
    required this.loading,
    required this.onPressed,
    this.tooltip = 'Refresh',
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: loading ? null : onPressed,
      icon: loading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: color),
            )
          : Icon(Icons.refresh_rounded, color: color, size: 20),
    );
  }
}
