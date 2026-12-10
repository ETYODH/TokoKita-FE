import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/product_model.dart';
import '../models/kategori_model.dart';
import 'realtime_service.dart';

/// Hasil permintaan API yang ramah untuk ditampilkan ke UI.
class ApiResult {
  final bool ok;
  final Map<String, dynamic>? data;
  final String message;
  final int? statusCode;
  final bool tunnelAuthRequired;

  const ApiResult({
    required this.ok,
    this.data,
    required this.message,
    this.statusCode,
    this.tunnelAuthRequired = false,
  });

  factory ApiResult.berhasil({
    required Map<String, dynamic> data,
    String message = 'Success.',
    int? statusCode,
  }) {
    return ApiResult(
      ok: true,
      data: data,
      message: message,
      statusCode: statusCode,
    );
  }

  factory ApiResult.gagal({
    required String message,
    int? statusCode,
    bool tunnelAuthRequired = false,
  }) {
    return ApiResult(
      ok: false,
      message: message,
      statusCode: statusCode,
      tunnelAuthRequired: tunnelAuthRequired,
    );
  }
}

class ApiService {
  static const String _pesanTunnel =
      'The server cannot be reached by the app yet. The Dev Tunnel still requires authentication/anonymous access.';

  /// Dev Tunnel privat mengembalikan 401 `WWW-Authenticate: tunnel` atau
  /// redirect ke halaman login. Response itu bukan JSON dari backend.
  static bool _butuhAuthTunnel(http.Response response) {
    final auth = response.headers['www-authenticate']?.toLowerCase() ?? '';
    if (auth.contains('tunnel')) return true;

    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('text/html')) return true;

    final body = response.body.trimLeft();
    if (body.startsWith('<')) return true;

    final host = response.request?.url.host ?? '';
    if (host.isNotEmpty &&
        !host.endsWith('devtunnels.ms') &&
        !host.endsWith('localhost') &&
        !host.endsWith('127.0.0.1')) {
      return true;
    }

    return false;
  }

  static Map<String, dynamic>? _jsonMap(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Pesan bawaan backend masih berbahasa Indonesia. Terjemahkan pesan yang
  /// umum agar semua teks yang tampil di UI tetap berbahasa Inggris.
  static String _pesanInggris(String pesan) {
    const terjemahan = {
      'Username dan password wajib diisi.':
          'Username and password are required.',
      'Registrasi berhasil.': 'Registration successful.',
      'Gagal registrasi': 'Registration failed.',
      'Pengguna tidak ditemukan.': 'User not found.',
      'Password salah.': 'Incorrect password.',
      'Login berhasil': 'Login successful.',
      'Gagal login': 'Login failed.',
      'Keranjang belanja kosong': 'Your cart is empty.',
      'Produk tidak ditemukan': 'Product not found.',
      'Transaksi berhasil': 'Transaction successful.',
      'Gagal membuat transaksi': 'Failed to create transaction.',
      'Gagal mengambil data transaksi': 'Failed to load transactions.',
      'Gagal membuat token Midtrans': 'Failed to create Midtrans token.',
      'Gagal mengambil laporan': 'Failed to load report.',
      'Akses ditolak. Token tidak ditemukan.':
          'Access denied. Token not found.',
      'Token tidak valid atau kadaluwarsa.': 'Invalid or expired token.',
      'Akses ditolak. Role Anda tidak memiliki izin.':
          'Access denied. Your role does not have permission.',
      'Gagal mengambil data produk': 'Failed to load products.',
      'Gagal mengambil produk': 'Failed to load product.',
      'Produk berhasil ditambahkan': 'Product added successfully.',
      'Gagal menambahkan produk': 'Failed to add product.',
      'Produk berhasil diperbarui': 'Product updated successfully.',
      'Gagal memperbarui produk': 'Failed to update product.',
      'Produk berhasil dihapus': 'Product deleted successfully.',
      'Gagal menghapus produk': 'Failed to delete product.',
      'Kategori berhasil dibuat': 'Category created successfully.',
      'Kategori berhasil diperbarui': 'Category updated successfully.',
      'Silakan login terlebih dahulu.': 'Please log in first.',
      'Pilih metode pengambilan: pickup atau delivery.':
          'Choose a fulfillment method: pickup or delivery.',
      'Nama penerima wajib diisi.': 'Recipient name is required.',
      'Alamat lengkap wajib diisi.': 'Full address is required.',
      'Email wajib diisi.': 'Email is required.',
      'Format email tidak valid.': 'Please enter a valid email address.',
      'Data item transaksi tidak valid': 'Invalid order item data.',
      'Jumlah produk tidak valid': 'Invalid product quantity.',
      'Pesanan berhasil dibuat dan menunggu persetujuan kasir.':
          'Order created. Waiting for cashier approval.',
      'Pesanan ini sudah diproses.': 'This order has already been processed.',
      'Pesanan disetujui. Pelanggan dapat melanjutkan pembayaran.':
          'Order approved. The customer can continue to payment.',
      'Alasan penolakan wajib diisi.': 'Rejection reason is required.',
      'Pesanan ditolak dan alasan sudah dikirim ke pelanggan.':
          'Order rejected and the reason was sent to the customer.',
      'Metode pembayaran tidak valid.': 'Invalid payment method.',
      'Pembayaran baru bisa dilakukan setelah pesanan disetujui kasir.':
          'Payment is available after the cashier approves your order.',
      'Pesanan ini sudah dibayar.': 'This order has already been paid.',
      'Silakan lanjutkan pembayaran yang sudah dibuat.':
          'Please continue the payment that was already created.',
      'Pembayaran tunai menunggu konfirmasi kasir.':
          'Cash payment is waiting for cashier confirmation.',
      'QRIS berhasil dibuat. Silakan scan QR di aplikasi.':
          'QRIS created. Scan the QR code in the app.',
      'Virtual Account berhasil dibuat.': 'Virtual Account created.',
      'Pembayaran tunai dikonfirmasi. Status pesanan menjadi paid.':
          'Cash payment confirmed. Payment status is now paid.',
      'Status pesanan diperbarui.': 'Order status updated.',
      'Pesanan ini sudah ditolak/dibatalkan.':
          'This order has been rejected/cancelled.',
      'Pesanan ini bukan pembayaran tunai.':
          'This order is not a cash payment.',
      'Pesanan belum disetujui kasir atau sudah tidak aktif.':
          'This order has not been approved or is no longer active.',
      'Pesanan harus dibayar terlebih dahulu sebelum diproses.':
          'The order must be paid before it can be processed.',
      'Pesanan yang sudah dibayar tidak bisa dibatalkan dari sini.':
          'A paid order cannot be cancelled from here.',
      'Anda tidak berhak melihat pesanan ini.':
          'You are not allowed to view this order.',
      'Anda tidak berhak membayar pesanan ini.':
          'You are not allowed to pay for this order.',
      'Pesanan tidak ditemukan': 'Order not found.',
      'ID pesanan tidak valid': 'Invalid order ID.',
      'Status pesanan tidak valid.': 'Invalid order status.',
      'Gunakan endpoint persetujuan untuk status tersebut.':
          'Use the approval action for that status.',
      'Hanya admin yang dapat membuat akun staff.':
          'Only an admin can create staff accounts.',
      'Token admin tidak valid atau kadaluwarsa.':
          'The admin session is invalid or has expired. Please log in again.',
    };

    final langsung = terjemahan[pesan];
    if (langsung != null) return langsung;

    if (pesan.startsWith('Stok ') && pesan.endsWith(' habis!')) {
      final nama = pesan.substring(5, pesan.length - 7);
      return 'Out of stock: $nama!';
    }

    return pesan;
  }

  static String _pesanDariResponse(http.Response response, String fallback) {
    if (_butuhAuthTunnel(response)) return _pesanTunnel;

    final body = _jsonMap(response);
    final pesan = body?['message']?.toString().trim();
    if (pesan != null && pesan.isNotEmpty) return _pesanInggris(pesan);

    return fallback;
  }

  static Future<ApiResult> login(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      final body = _jsonMap(response);
      if (response.statusCode == 200 && body != null) {
        return ApiResult.berhasil(
          data: body,
          message: _pesanInggris(
            body['message']?.toString() ?? 'Login successful.',
          ),
          statusCode: response.statusCode,
        );
      }

      return ApiResult.gagal(
        message: _pesanDariResponse(
          response,
          'Incorrect username or password.',
        ),
        statusCode: response.statusCode,
        tunnelAuthRequired: _butuhAuthTunnel(response),
      );
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<void> logout() async {
    RealtimeService.instance.disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('username');
    await prefs.remove('userId');
  }

  static Future<ApiResult> registerStaff({
    required String username,
    required String password,
    required String role,
  }) async {
    try {
      // Registrasi pembeli bersifat publik. Akun kasir/admin wajib memakai
      // token admin yang sedang login.
      String token = '';
      if (role != 'pembeli') {
        final prefs = await SharedPreferences.getInstance();
        token = prefs.getString('token') ?? '';
      }

      final response = await http.post(
        Uri.parse(ApiConfig.register),
        headers: {
          'Content-Type': 'application/json',
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'username': username,
          'password': password,
          'role': role,
        }),
      );

      final body = _jsonMap(response);
      if (response.statusCode == 201) {
        return ApiResult.berhasil(
          data: body ?? const {},
          message: _pesanInggris(
            body?['message']?.toString() ?? 'Registration successful.',
          ),
          statusCode: response.statusCode,
        );
      }

      return ApiResult.gagal(
        message: _pesanDariResponse(response, 'Registration failed.'),
        statusCode: response.statusCode,
        tunnelAuthRequired: _butuhAuthTunnel(response),
      );
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<List<ProductModel>> getProducts() async {
    try {
      final response = await http.get(Uri.parse(ApiConfig.products));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        return data.map((e) => ProductModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<KategoriModel>> getKategori() async {
    try {
      final response = await http.get(Uri.parse(ApiConfig.kategori));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        return data.map((e) => KategoriModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<List<dynamic>> getAllTransaksi(String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.transaksi),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) return jsonDecode(response.body);
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Riwayat transaksi milik pembeli yang sedang login.
  static Future<List<dynamic>> getTransaksiSaya(String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.transaksiSaya),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) return data;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Status pembayaran Midtrans (settlement/capture = sudah dibayar).
  static Future<String?> getMidtransStatus(String orderId) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.midtransStatus(Uri.encodeComponent(orderId))),
      );
      if (response.statusCode == 200) {
        final body = _jsonMap(response);
        return body?['transaction_status']?.toString();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Daftar akun staff (admin & kasir). Butuh token admin.
  static Future<List<dynamic>> getAllUsers(String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.users),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) return data;
        if (data is Map && data['data'] is List) return data['data'] as List;
        return [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<Map<String, dynamic>?> createTransaksiWithData({
    required List<Map<String, dynamic>> items,
    required String namaPembeli,
    required String alamat,
    required String email,
    int? userId,
    String? token,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.transaksi),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'items': items,
          'userId': userId,
          'namaPembeli': namaPembeli,
          'alamat': alamat,
          'email': email,
        }),
      );
      if (response.statusCode == 201) return jsonDecode(response.body);
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> createProduct({
    required String namaProduk,
    required int harga,
    required int stok,
    required int kategoriId,
    required String deskripsi,
    required XFile pickedImage,
    required String token,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.products),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['namaProduk'] = namaProduk;
      request.fields['harga'] = harga.toString();
      request.fields['stok'] = stok.toString();
      request.fields['kategoriId'] = kategoriId.toString();
      request.fields['deskripsi'] = deskripsi;

      var bytes = await pickedImage.readAsBytes();
      String fileName = pickedImage.name.toLowerCase();
      MediaType mediaType = MediaType('image', 'jpeg');
      if (fileName.endsWith('.png')) mediaType = MediaType('image', 'png');
      if (fileName.endsWith('.webp')) mediaType = MediaType('image', 'webp');

      request.files.add(
        http.MultipartFile.fromBytes(
          'gambar',
          bytes,
          filename: pickedImage.name,
          contentType: mediaType,
        ),
      );
      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> updateProduct({
    required int id,
    required String namaProduk,
    required int harga,
    required int stok,
    required int kategoriId,
    required String deskripsi,
    XFile? pickedImage,
    required String token,
  }) async {
    try {
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse("${ApiConfig.products}/$id"),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['namaProduk'] = namaProduk;
      request.fields['harga'] = harga.toString();
      request.fields['stok'] = stok.toString();
      request.fields['kategoriId'] = kategoriId.toString();
      request.fields['deskripsi'] = deskripsi;

      if (pickedImage != null) {
        var bytes = await pickedImage.readAsBytes();
        String fileName = pickedImage.name.toLowerCase();
        MediaType mediaType = MediaType('image', 'jpeg');
        if (fileName.endsWith('.png')) mediaType = MediaType('image', 'png');
        if (fileName.endsWith('.webp')) mediaType = MediaType('image', 'webp');
        request.files.add(
          http.MultipartFile.fromBytes(
            'gambar',
            bytes,
            filename: pickedImage.name,
            contentType: mediaType,
          ),
        );
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deleteProduct(int id, String token) async {
    try {
      final response = await http.delete(
        Uri.parse("${ApiConfig.products}/$id"),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // -------------------------------------------------------------------------
  // Alur pesanan baru: checkout -> persetujuan kasir -> pembayaran
  // -------------------------------------------------------------------------
  static ApiResult _hasilResponse(
    http.Response response, {
    required String fallback,
    int successCode = 200,
  }) {
    final body = _jsonMap(response);
    if (response.statusCode == successCode && body != null) {
      return ApiResult.berhasil(
        data: body,
        message: _pesanInggris(
          body['message']?.toString() ?? fallback,
        ),
        statusCode: response.statusCode,
      );
    }

    return ApiResult.gagal(
      message: _pesanDariResponse(response, fallback),
      statusCode: response.statusCode,
      tunnelAuthRequired: _butuhAuthTunnel(response),
    );
  }

  static Future<ApiResult> createOrder({
    required List<Map<String, dynamic>> items,
    required String metodePengambilan,
    required String token,
    String? namaPenerima,
    String? alamat,
    String? email,
    String? telepon,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.transaksi),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'items': items,
          'metodePengambilan': metodePengambilan,
          'namaPenerima': namaPenerima,
          'alamat': alamat,
          'email': email,
          'telepon': telepon,
        }),
      );

      return _hasilResponse(
        response,
        successCode: 201,
        fallback: 'Failed to create order.',
      );
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> getOrderDetail(int id, String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.order(id)),
        headers: {'Authorization': 'Bearer $token'},
      );
      return _hasilResponse(response, fallback: 'Failed to load order.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<List<dynamic>> getPendingOrders(String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.pendingOrders),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) return data;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<ApiResult> approveOrder(int id, String token) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.orderApprove(id)),
        headers: {'Authorization': 'Bearer $token'},
      );
      return _hasilResponse(response, fallback: 'Failed to approve order.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> rejectOrder(
    int id,
    String reason,
    String token,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.orderReject(id)),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'alasan': reason}),
      );
      return _hasilResponse(response, fallback: 'Failed to reject order.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> createPayment(
    int id,
    String method,
    String token,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.orderPayment(id)),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'metode': method}),
      );
      return _hasilResponse(response, fallback: 'Failed to create payment.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> checkPaymentStatus(int id, String token) async {
    try {
      final response = await http.get(
        Uri.parse(ApiConfig.orderPaymentStatus(id)),
        headers: {'Authorization': 'Bearer $token'},
      );
      return _hasilResponse(response, fallback: 'Failed to check payment status.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> confirmCashPayment(int id, String token) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.orderConfirmCash(id)),
        headers: {'Authorization': 'Bearer $token'},
      );
      return _hasilResponse(response, fallback: 'Failed to confirm cash payment.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<ApiResult> updateOrderStatus(
    int id,
    String status,
    String token,
  ) async {
    try {
      final response = await http.patch(
        Uri.parse(ApiConfig.orderStatus(id)),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'status': status}),
      );
      return _hasilResponse(response, fallback: 'Failed to update order status.');
    } catch (e) {
      return ApiResult.gagal(message: 'Unable to connect to server: $e');
    }
  }

  static Future<Map<String, dynamic>?> getMidtransToken({
    required String orderId,
    required int grossAmount,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.midtransToken),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'orderId': orderId, 'grossAmount': grossAmount}),
      );
      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
