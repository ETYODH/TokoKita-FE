import 'package:flutter_test/flutter_test.dart';
import 'package:tokokita_app/utils/formatters.dart';

void main() {
  group('Formatters.tanggalTransaksi', () {
    test('mengubah timestamp UTC backend ke waktu lokal perangkat', () {
      // Backend mengirim `2026-12-06T17:59:07.000Z`, yang di WIB adalah
      // 7 Desember 2026 pukul 00:59. Tanpa konversi, transaksi ini akan
      // terhitung sebagai tanggal 6 Desember (kemarin).
      final hasil = Formatters.tanggalTransaksi({
        'tanggal': '2026-12-06T17:59:07.000Z',
      });

      expect(hasil, isNotNull);
      expect(hasil!.isUtc, isFalse);
      expect(hasil, DateTime.parse('2026-12-06T17:59:07.000Z').toLocal());
    });

    test('mendukung nama field dari backend maupun data lama', () {
      final tanggal = DateTime.parse('2026-12-01T09:17:41.000Z').toLocal();

      expect(
        Formatters.tanggalTransaksi({'createdAt': '2026-12-01T09:17:41.000Z'}),
        tanggal,
      );
      expect(
        Formatters.tanggalTransaksi({'created_at': '2026-12-01T09:17:41.000Z'}),
        tanggal,
      );
      expect(
        Formatters.tanggalTransaksi({'tanggal': '2026-12-01T09:17:41.000Z'}),
        tanggal,
      );
      expect(
        Formatters.tanggalTransaksi({'date': '2026-12-01T09:17:41.000Z'}),
        tanggal,
      );
    });

    test('mengembalikan null untuk data yang tidak valid', () {
      expect(Formatters.tanggalTransaksi(null), isNull);
      expect(Formatters.tanggalTransaksi(<String, dynamic>{}), isNull);
      expect(Formatters.tanggalTransaksi({'tanggal': 'bukan tanggal'}), isNull);
    });
  });
}
