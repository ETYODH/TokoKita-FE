/// Helper untuk membaca data pesanan dari backend.
class OrderUtils {
  static int toInt(dynamic value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String orderCode(Map<String, dynamic> order) {
    final kode = order['kodePesanan'] ?? order['kode_pesanan'];
    if (kode != null && kode.toString().trim().isNotEmpty) {
      return kode.toString();
    }
    return 'Order #${order['id'] ?? '-'}';
  }

  static String orderStatus(Map<String, dynamic> order) {
    return (order['statusPesanan'] ??
            order['status_pesanan'] ??
            order['status'] ??
            '')
        .toString();
  }

  static String paymentStatus(Map<String, dynamic> order) {
    return (order['statusPembayaran'] ??
            order['status_pembayaran'] ??
            'pending')
        .toString();
  }

  static String fulfillment(Map<String, dynamic> order) {
    return (order['metodePengambilan'] ??
            order['metode_pengambilan'] ??
            '')
        .toString();
  }

  static String paymentMethod(Map<String, dynamic> order) {
    return (order['metodePembayaran'] ??
            order['metode_pembayaran'] ??
            '')
        .toString();
  }

  static String buyerName(Map<String, dynamic> order) {
    return (order['namaPenerima'] ??
            order['nama_penerima'] ??
            order['namaPembeli'] ??
            order['nama_pembeli'] ??
            'Customer')
        .toString();
  }

  static String orderStatusLabel(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'waiting_approval':
        return 'Waiting Approval';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      case 'processing':
        return 'Processing';
      case 'ready_for_pickup':
        return 'Ready for Pickup';
      case 'delivering':
        return 'Delivering';
      case 'completed':
      case 'selesai':
      case 'berhasil':
      case 'sukses':
        return 'Completed';
      case 'cancelled':
      case 'batal':
      case 'dibatalkan':
        return 'Cancelled';
      case 'pending':
      case 'menunggu':
        return 'Pending';
      default:
        return status == null || status.isEmpty ? 'Unknown' : status;
    }
  }

  static String paymentStatusLabel(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'pending':
        return 'Payment Pending';
      case 'paid':
        return 'Paid';
      case 'failed':
        return 'Payment Failed';
      case 'expired':
        return 'Expired';
      case 'cancelled':
        return 'Payment Cancelled';
      default:
        return status == null || status.isEmpty ? 'Payment Pending' : status;
    }
  }

  static String paymentMethodLabel(String? method) {
    switch ((method ?? '').toLowerCase()) {
      case 'cash':
        return 'Cash';
      case 'bca_va':
        return 'BCA Virtual Account';
      case 'bri_va':
        return 'BRI Virtual Account';
      case 'qris':
        return 'QRIS';
      default:
        return '-';
    }
  }

  static String fulfillmentLabel(String? method) {
    switch ((method ?? '').toLowerCase()) {
      case 'pickup':
        return 'Pickup';
      case 'delivery':
        return 'Delivery';
      default:
        return '-';
    }
  }

  static List<Map<String, dynamic>> details(Map<String, dynamic> order) {
    final raw = order['detailTransaksi'] ?? order['detail_transaksi'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static DateTime? date(Map<String, dynamic> order) {
    final raw = order['tanggal'] ?? order['createdAt'] ?? order['created_at'];
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString())?.toLocal();
  }

  static bool isPaid(Map<String, dynamic> order) =>
      paymentStatus(order).toLowerCase() == 'paid';

  static bool isWaitingApproval(Map<String, dynamic> order) =>
      orderStatus(order).toLowerCase() == 'waiting_approval';

  static bool isRejected(Map<String, dynamic> order) {
    final value = orderStatus(order).toLowerCase();
    return value == 'rejected' || value == 'cancelled';
  }
}
