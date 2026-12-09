/// ---------------------------------------------------------------------------
/// Helper format tampilan (mata uang & tanggal) - konsisten di seluruh app.
/// ---------------------------------------------------------------------------
class Formatters {
  static const List<String> _bulan = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _hari = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  /// 12500 -> "Rp 12.500"
  static String rupiah(num value) {
    final int rounded = value.round();
    final String digits = rounded.abs().toString();
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }

    return '${rounded < 0 ? '-' : ''}Rp $buffer';
  }

  /// 1250000 -> "Rp 1,25 jt" (untuk kartu ringkasan yang sempit)
  static String rupiahRingkas(num value) {
    if (value >= 1000000000) {
      return 'Rp ${(value / 1000000000).toStringAsFixed(1).replaceAll('.', ',')} B';
    }
    if (value >= 1000000) {
      return 'Rp ${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} M';
    }
    if (value >= 10000) {
      return 'Rp ${(value / 1000).toStringAsFixed(0)} K';
    }
    return rupiah(value);
  }

  /// Ambil tanggal transaksi dari response backend dan ubah ke zona waktu
  /// perangkat. Backend mengirim timestamp dalam UTC (akhiran `Z`), jadi tanpa
  /// `toLocal()` transaksi dini hari bisa dihitung sebagai hari kemarin.
  ///
  /// Mendukung beberapa nama field agar tetap kompatibel dengan data lama.
  static DateTime? tanggalTransaksi(dynamic trx) {
    if (trx is! Map) return null;
    final raw =
        trx['createdAt'] ??
        trx['created_at'] ??
        trx['tanggal'] ??
        trx['date'] ??
        trx['waktu'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  /// "Senin, 1 Desember 2026"
  static String tanggalPanjang(DateTime date) {
    return '${_hari[date.weekday - 1]}, ${date.day} ${_bulan[date.month - 1]} ${date.year}';
  }

  /// "14:05"
  static String jam(DateTime date) {
    final jam = date.hour.toString().padLeft(2, '0');
    final menit = date.minute.toString().padLeft(2, '0');
    return '$jam:$menit';
  }

  /// "1 Des 2026 • 14:05"
  static String tanggalJam(DateTime date) {
    final bulan = _bulan[date.month - 1];
    final bulanSingkat = bulan.length > 3 ? bulan.substring(0, 3) : bulan;
    return '${date.day} $bulanSingkat ${date.year} • ${jam(date)}';
  }
}
