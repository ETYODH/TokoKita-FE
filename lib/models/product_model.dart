import '../config/api_config.dart';

class ProductModel {
  final int id;
  final String namaProduk;
  final int harga;
  final int stok;
  final String? gambar;
  final int kategoriId;
  final String? deskripsi;

  ProductModel({
    required this.id,
    required this.namaProduk,
    required this.harga,
    required this.stok,
    this.gambar,
    required this.kategoriId,
    this.deskripsi,
  });

  // URL lengkap untuk menampilkan gambar produk.
  String? get gambarUrl {
    if (gambar == null || gambar!.isEmpty) return null;

    if (gambar!.startsWith('http')) return gambar;

    return '${ApiConfig.baseUrl}${gambar!.startsWith('/') ? gambar : '/$gambar'}';
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: json['id'] ?? 0,
      namaProduk: json['namaProduk'] ?? 'No Name',
      harga: (json['harga'] as num?)?.toInt() ?? 0,
      stok: (json['stok'] as num?)?.toInt() ?? 0,
      gambar: json['gambar']?.toString(),
      kategoriId: (json['kategoriId'] as num?)?.toInt() ?? 0,
      deskripsi: json['deskripsi']?.toString(),
    );
  }
}
