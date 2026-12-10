import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../utils/formatters.dart';
import '../utils/order_utils.dart';
import 'status_chip.dart';

/// Kartu transaksi yang bisa di-expand untuk melihat detail pesanan.
/// Dipakai di Dashboard Kasir, Riwayat Transaksi, dan riwayat pelanggan.
class TransactionCard extends StatefulWidget {
  final Map<String, dynamic> trx;
  final bool initiallyExpanded;

  /// Di halaman pembeli, nama pembeli tidak perlu diulang; tampilkan tanggal.
  final bool showBuyerName;

  /// Bila diisi, detail menampilkan tombol untuk membuka status pesanan.
  final VoidCallback? onOpen;

  const TransactionCard({
    super.key,
    required this.trx,
    this.initiallyExpanded = false,
    this.showBuyerName = true,
    this.onOpen,
  });

  @override
  State<TransactionCard> createState() => _TransactionCardState();
}

class _TransactionCardState extends State<TransactionCard> {
  late bool _expanded = widget.initiallyExpanded;

  Map<String, dynamic> get trx => widget.trx;

  int get _total => OrderUtils.toInt(trx['totalHarga']);

  String? get _namaPembeli {
    final nama = OrderUtils.buyerName(trx);
    return nama.trim().isEmpty ? null : nama;
  }

  List<Map<String, dynamic>> get _details => OrderUtils.details(trx);

  DateTime? get _tanggal => Formatters.tanggalTransaksi(trx);

  @override
  Widget build(BuildContext context) {
    final orderStatus = OrderUtils.orderStatus(trx);
    final paymentStatus = OrderUtils.paymentStatus(trx);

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
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        size: 21,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  OrderUtils.orderCode(trx),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              StatusChip.fromOrderStatus(orderStatus),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (widget.showBuyerName ? _namaPembeli : null) ??
                                (_tanggal != null
                                    ? Formatters.tanggalJam(_tanggal!)
                                    : 'Store transaction'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                Formatters.rupiah(_total),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              StatusChip.fromPaymentStatus(paymentStatus),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? _buildDetail(context)
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetail(BuildContext context) {
    final fulfillment = OrderUtils.fulfillment(trx);
    final metode = OrderUtils.paymentMethod(trx);
    final alamat = trx['alamat']?.toString() ?? '';
    final telepon = trx['telepon']?.toString() ?? '';
    final alasan = trx['rejectionReason']?.toString() ?? '';
    final isDelivery = fulfillment.toLowerCase() == 'delivery';
    final tanggal = _tanggal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          const Text(
            'Order Details',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_details.isEmpty)
            const Text(
              'Product details are not available.',
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
            )
          else
            ..._details.map((detail) {
              final produk = detail['produk'] ?? detail['product'] ?? {};
              final nama =
                  detail['namaProduk']?.toString() ??
                  (produk is Map
                      ? produk['namaProduk']?.toString()
                      : null) ??
                  'Product';
              final jumlah = OrderUtils.toInt(
                detail['jumlah'] ?? detail['qty'] ?? 1,
                1,
              );
              final subtotal = OrderUtils.toInt(
                detail['subtotal'],
                OrderUtils.toInt(detail['hargaSatuan']) * jumlah,
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$jumlah x $nama',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      Formatters.rupiah(subtotal),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          _DetailRow(
            label: 'Fulfillment',
            value: OrderUtils.fulfillmentLabel(fulfillment),
          ),
          _DetailRow(
            label: 'Payment',
            value: metode.isEmpty
                ? '-'
                : OrderUtils.paymentMethodLabel(metode),
          ),
          if (tanggal != null)
            _DetailRow(
              label: 'Ordered at',
              value: Formatters.tanggalJam(tanggal),
            ),
          if (isDelivery && alamat.isNotEmpty)
            _DetailRow(label: 'Address', value: alamat),
          if (isDelivery && telepon.isNotEmpty)
            _DetailRow(label: 'Phone', value: telepon),
          if (alasan.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Rejection reason: $alasan',
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.5,
                  color: AppColors.danger,
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Payment',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                Formatters.rupiah(_total),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (widget.onOpen != null) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: widget.onOpen,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                ),
                icon: const Icon(Icons.local_shipping_outlined, size: 18),
                label: const Text('View Order Status'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
