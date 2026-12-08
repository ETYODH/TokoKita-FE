import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../utils/formatters.dart';
import 'status_chip.dart';

/// Kartu transaksi yang bisa di-expand untuk melihat detail pesanan.
/// Dipakai di Dashboard Kasir dan Riwayat Transaksi.
class TransactionCard extends StatefulWidget {
  final Map<String, dynamic> trx;
  final bool initiallyExpanded;

  /// Di halaman pembeli, nama pembeli tidak perlu diulang; tampilkan tanggal.
  final bool showBuyerName;

  const TransactionCard({
    super.key,
    required this.trx,
    this.initiallyExpanded = false,
    this.showBuyerName = true,
  });

  @override
  State<TransactionCard> createState() => _TransactionCardState();
}

class _TransactionCardState extends State<TransactionCard> {
  late bool _expanded = widget.initiallyExpanded;

  Map<String, dynamic> get trx => widget.trx;

  static int _toInt(dynamic value, [int fallback = 0]) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  int get _id => _toInt(trx['id']);

  int get _total => _toInt(trx['totalHarga']);

  String? get _namaPembeli {
    final nama = trx['namaPembeli'] ?? trx['nama_pembeli'] ?? trx['nama'];
    if (nama is String && nama.trim().isNotEmpty) return nama;
    final user = trx['user'];
    if (user is Map && user['username'] != null) {
      return user['username'].toString();
    }
    return null;
  }

  List<dynamic> get _details {
    final details = trx['detailTransaksi'] ?? trx['detail_transaksi'];
    return details is List ? details : const [];
  }

  DateTime? get _tanggal => Formatters.tanggalTransaksi(trx);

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
                                  'Order #$_id',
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
                              StatusChip.fromStatus(trx['status']?.toString()),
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
                  produk['namaProduk'] ??
                  produk['nama_produk'] ??
                  detail['namaProduk'] ??
                  'Product';
              final jumlah = _toInt(detail['jumlah'] ?? detail['qty'] ?? 1, 1);
              final subtotal =
                  detail['subtotal'] ??
                  ((produk is Map && produk['harga'] != null)
                      ? _toInt(produk['harga']) * jumlah
                      : 0);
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
                      Formatters.rupiah(
                        subtotal is num ? subtotal : _toInt(subtotal),
                      ),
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
        ],
      ),
    );
  }
}
