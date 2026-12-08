import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../config/theme.dart';
import '../../services/api_service.dart';

class MidtransWebViewScreen extends StatefulWidget {
  final String redirectUrl;
  final String orderId;
  final int grossAmount;

  const MidtransWebViewScreen({
    super.key,
    required this.redirectUrl,
    required this.orderId,
    required this.grossAmount,
  });

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  /// Menyembunyikan pita "TEST"/"SANDBOX" milik halaman Midtrans Sandbox
  /// agar halaman pembayaran terlihat bersih. Tidak berefek saat produksi.
  static const String _stripTestBadgeJs = r'''
(function () {
  if (window.__tokokitaCleanPayment) { return; }
  window.__tokokitaCleanPayment = true;

  function normalize(value) {
    return (value || '').replace(/\s+/g, ' ').trim().toUpperCase();
  }

  function isBadgeLabel(value) {
    return value === 'TEST' || value === 'SANDBOX' || value === 'TEST MODE';
  }

  function isYellow(el) {
    var bg = window.getComputedStyle(el).backgroundColor || '';
    var match = bg.match(/^rgba?\((\d+),\s*(\d+),\s*(\d+)/);
    if (!match) { return false; }
    var r = parseInt(match[1], 10);
    var g = parseInt(match[2], 10);
    var b = parseInt(match[3], 10);
    return r > 180 && g > 100 && b < 140 && (r - b) > 50;
  }

  function strip() {
    try {
      var nodes = document.querySelectorAll('body *');
      var best = null;
      var bestArea = Infinity;

      for (var i = 0; i < nodes.length; i++) {
        var el = nodes[i];
        if (!isBadgeLabel(normalize(el.textContent))) { continue; }
        var rect = el.getBoundingClientRect();
        var area = rect.width * rect.height;
        if (area <= 0) { continue; }
        if (area < bestArea) {
          bestArea = area;
          best = el;
        }
      }

      if (!best) { return; }

      var target = best;
      var current = best;
      for (var depth = 0; depth < 6 && current.parentElement; depth++) {
        current = current.parentElement;
        var box = current.getBoundingClientRect();
        if (box.width * box.height > 260000) { break; }
        var label = normalize(current.textContent);
        if (!isBadgeLabel(label) && !isYellow(current)) { break; }
        target = current;
      }

      target.style.setProperty('display', 'none', 'important');
      target.style.setProperty('visibility', 'hidden', 'important');
    } catch (e) {}
  }

  strip();
  setInterval(strip, 1200);
})();
''';

  WebViewController? _controller;
  Timer? _pollTimer;
  bool _isLoading = true;
  bool _checkingStatus = false;
  bool _finished = false;
  String _statusMessage = 'Waiting for your payment...';

  @override
  void initState() {
    super.initState();

    if (kIsWeb) {
      // `webview_flutter` tidak tersedia di web, jadi halaman pembayaran
      // dibuka di tab baru dan statusnya tetap dipantau dari sini.
      unawaited(_openPaymentPage());
    } else {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (url) {
              if (mounted) setState(() => _isLoading = true);
            },
            onPageFinished: (url) {
              if (mounted) setState(() => _isLoading = false);
              unawaited(
                _controller
                    ?.runJavaScript(_stripTestBadgeJs)
                    .catchError((_) {}),
              );
              if (_isFinishRedirect(url)) {
                _checkStatus(silent: true);
              }
            },
            onWebResourceError: (error) {
              if (mounted) setState(() => _isLoading = false);
            },
          ),
        )
        ..loadRequest(Uri.parse(widget.redirectUrl));
    }

    // Midtrans tidak selalu mengirim redirect akhir setelah pembayaran, jadi
    // status dicek berkala agar transaksi tetap terdeteksi otomatis.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _checkStatus(silent: true),
    );
  }

  Future<void> _openPaymentPage() async {
    final uri = Uri.tryParse(widget.redirectUrl);
    if (uri == null) {
      _showMessage('Invalid payment link.');
      return;
    }

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!opened) {
      _showMessage('Unable to open the payment page. Please try again.');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  bool _isFinishRedirect(String url) {
    final value = url.toLowerCase();
    return value.contains('status_code=') ||
        value.contains('transaction_status=') ||
        value.contains('/finish');
  }

  Future<void> _checkStatus({bool silent = false}) async {
    if (_checkingStatus || _finished) return;

    _checkingStatus = true;
    if (!silent && mounted) {
      setState(() => _statusMessage = 'Checking payment status...');
    }

    final status = await ApiService.getMidtransStatus(widget.orderId);

    if (!mounted || _finished) return;
    _checkingStatus = false;

    if (status == null) {
      setState(() => _statusMessage = 'Waiting for your payment...');
      if (!silent) {
        _showMessage('Status is not available yet. Please try again.');
      }
      return;
    }

    final value = status.toLowerCase();

    if (value == 'settlement' || value == 'capture') {
      _finishPayment(true);
      return;
    }

    if (value == 'deny' ||
        value == 'cancel' ||
        value == 'expire' ||
        value == 'failure') {
      _finishPayment(false);
      return;
    }

    setState(() {
      _statusMessage = value == 'pending'
          ? 'Payment is being processed. Please complete it on the payment page.'
          : 'Waiting for your payment...';
    });

    if (!silent) {
      _showMessage('Payment is not completed yet.');
    }
  }

  void _finishPayment(bool success) {
    if (_finished) return;
    _finished = true;
    _pollTimer?.cancel();
    Navigator.pop(context, success);
  }

  Future<void> _confirmLeave() async {
    if (_finished) return;

    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave payment?'),
        content: const Text(
          'Your payment has not been confirmed. You can open the cart and try again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Leave',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (leave == true && mounted) {
      _finished = true;
      _pollTimer?.cancel();
      Navigator.pop(context, false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Complete Payment'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.close_rounded),
          onPressed: _confirmLeave,
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: kIsWeb
                ? _WebPaymentPrompt(
                    onOpen: _openPaymentPage,
                    checking: _checkingStatus,
                    onCheck: _checkStatus,
                  )
                : Stack(
                    children: [
                      if (_controller != null)
                        WebViewWidget(controller: _controller!),
                      if (_isLoading)
                        const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
          ),
          _PaymentStatusBar(
            message: _statusMessage,
            checking: _checkingStatus,
            onCheck: _checkStatus,
          ),
        ],
      ),
    );
  }
}

class _WebPaymentPrompt extends StatelessWidget {
  final Future<void> Function() onOpen;
  final bool checking;
  final VoidCallback onCheck;

  const _WebPaymentPrompt({
    required this.onOpen,
    required this.checking,
    required this.onCheck,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.cardBorder,
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.soft,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.primaryDark,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text(
                  'Continue in a secure tab',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Complete the payment in the new tab, then return here. '
                  'The status is checked automatically.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.payment_rounded, size: 18),
                    label: const Text('Open payment page'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: checking ? null : onCheck,
                  child: Text(
                    checking
                        ? 'Checking status...'
                        : 'I have completed payment',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentStatusBar extends StatelessWidget {
  final String message;
  final bool checking;
  final VoidCallback onCheck;

  const _PaymentStatusBar({
    required this.message,
    required this.checking,
    required this.onCheck,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: checking
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(
                      Icons.lock_outline_rounded,
                      size: 19,
                      color: AppColors.primaryDark,
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Check payment status',
              onPressed: checking ? null : onCheck,
              icon: const Icon(Icons.refresh_rounded),
              color: AppColors.primaryDark,
            ),
          ],
        ),
      ),
    );
  }
}
