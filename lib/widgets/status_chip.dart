import 'package:flutter/material.dart';
import '../config/theme.dart';

enum StatusTone { success, warning, danger, info, neutral }

/// Badge status transaksi (Selesai, Menunggu, Dibatalkan, ...).
class StatusChip extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusTone.success,
  });

  /// Menerjemahkan status pesanan baru ke tone + label yang enak dibaca.
  factory StatusChip.fromOrderStatus(String? status) {
    final value = (status ?? '').toLowerCase();
    switch (value) {
      case 'waiting_approval':
        return const StatusChip(
          label: 'Waiting Approval',
          tone: StatusTone.warning,
        );
      case 'approved':
        return const StatusChip(label: 'Approved', tone: StatusTone.info);
      case 'rejected':
        return const StatusChip(label: 'Rejected', tone: StatusTone.danger);
      case 'processing':
        return const StatusChip(label: 'Processing', tone: StatusTone.info);
      case 'ready_for_pickup':
        return const StatusChip(
          label: 'Ready for Pickup',
          tone: StatusTone.success,
        );
      case 'delivering':
        return const StatusChip(label: 'Delivering', tone: StatusTone.info);
      case 'completed':
        return const StatusChip(label: 'Completed', tone: StatusTone.success);
      case 'cancelled':
        return const StatusChip(label: 'Cancelled', tone: StatusTone.danger);
      default:
        return StatusChip.fromStatus(status);
    }
  }

  factory StatusChip.fromPaymentStatus(String? status) {
    final value = (status ?? 'pending').toLowerCase();
    switch (value) {
      case 'paid':
        return const StatusChip(label: 'Paid', tone: StatusTone.success);
      case 'pending':
        return const StatusChip(
          label: 'Payment Pending',
          tone: StatusTone.warning,
        );
      case 'failed':
        return const StatusChip(label: 'Payment Failed', tone: StatusTone.danger);
      case 'expired':
        return const StatusChip(label: 'Expired', tone: StatusTone.danger);
      case 'cancelled':
        return const StatusChip(label: 'Payment Cancelled', tone: StatusTone.danger);
      default:
        return StatusChip(label: status ?? 'Payment Pending');
    }
  }

  /// Menerjemahkan status lama dari backend ke tone + label yang enak dibaca.
  factory StatusChip.fromStatus(String? status) {
    final value = (status ?? 'selesai').toLowerCase();
    switch (value) {
      case 'waiting_approval':
        return const StatusChip(
          label: 'Waiting Approval',
          tone: StatusTone.warning,
        );
      case 'approved':
        return const StatusChip(label: 'Approved', tone: StatusTone.info);
      case 'rejected':
        return const StatusChip(label: 'Rejected', tone: StatusTone.danger);
      case 'processing':
        return const StatusChip(label: 'Processing', tone: StatusTone.info);
      case 'ready_for_pickup':
        return const StatusChip(
          label: 'Ready for Pickup',
          tone: StatusTone.success,
        );
      case 'delivering':
        return const StatusChip(label: 'Delivering', tone: StatusTone.info);
      case 'completed':
        return const StatusChip(label: 'Completed', tone: StatusTone.success);
      case 'cancelled':
        return const StatusChip(label: 'Cancelled', tone: StatusTone.danger);
      case 'pending':
      case 'menunggu':
      case 'proses':
        return const StatusChip(label: 'Pending', tone: StatusTone.warning);
      case 'batal':
      case 'dibatalkan':
      case 'gagal':
        return const StatusChip(label: 'Cancelled', tone: StatusTone.danger);
      case 'dikirim':
        return const StatusChip(label: 'Shipped', tone: StatusTone.info);
      case 'selesai':
      case 'berhasil':
      case 'sukses':
        return const StatusChip(label: 'Completed', tone: StatusTone.success);
      default:
        return StatusChip(
          label: status ?? 'Completed',
          tone: StatusTone.neutral,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (tone) {
      StatusTone.success => (AppColors.primarySoft, AppColors.primaryDark),
      StatusTone.warning => (const Color(0xFFFFF4E0), const Color(0xFFB26A00)),
      StatusTone.danger => (AppColors.dangerSoft, AppColors.danger),
      StatusTone.info => (const Color(0xFFEAF2FF), AppColors.info),
      StatusTone.neutral => (const Color(0xFFF0F2F0), AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
