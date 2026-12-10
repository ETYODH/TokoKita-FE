/// Konfigurasi endpoint backend TokoKita.
///
/// Base URL bisa di-override saat build tanpa mengubah kode:
/// ```
/// flutter build web --dart-define=API_BASE_URL=https://api.contoh.com
/// ```
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://toko-kita-be.vercel.app',
  );

  static const String login = '$baseUrl/api/auth/login';
  static const String register = '$baseUrl/api/auth/register';
  static const String products = '$baseUrl/api/product';
  static const String kategori = '$baseUrl/api/kategori';
  static const String transaksi = '$baseUrl/api/transaksi';
  static const String transaksiSaya = '$baseUrl/api/transaksi/saya';
  static const String pendingOrders = '$baseUrl/api/transaksi/pending';
  static const String users = '$baseUrl/api/user';

  static String order(int id) => '$baseUrl/api/transaksi/$id';
  static String orderPayment(int id) => '$baseUrl/api/transaksi/$id/payment';
  static String orderPaymentStatus(int id) =>
      '$baseUrl/api/transaksi/$id/payment-status';
  static String orderApprove(int id) =>
      '$baseUrl/api/transaksi/$id/approve';
  static String orderReject(int id) => '$baseUrl/api/transaksi/$id/reject';
  static String orderConfirmCash(int id) =>
      '$baseUrl/api/transaksi/$id/confirm-cash';
  static String orderStatus(int id) => '$baseUrl/api/transaksi/$id/status';

  // Endpoint lama (dipertahankan agar kode lama tetap kompatibel).
  static const String midtransToken = '$baseUrl/api/transaksi/midtrans-token';

  static String midtransStatus(String orderId) =>
      '$baseUrl/api/transaksi/midtrans-status/$orderId';
}
