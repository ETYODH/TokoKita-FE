import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tokokita_app/utils/auto_refresh_mixin.dart';

class _Probe extends StatefulWidget {
  final VoidCallback onRefresh;

  const _Probe({required this.onRefresh});

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with AutoRefreshMixin {
  @override
  Duration get autoRefreshInterval => const Duration(seconds: 5);

  @override
  Future<void> onAutoRefresh() async => widget.onRefresh();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  testWidgets(
    'refresh otomatis jalan sesuai interval dan berhenti saat dispose',
    (tester) async {
      var jumlahRefresh = 0;

      await tester.pumpWidget(
        MaterialApp(home: _Probe(onRefresh: () => jumlahRefresh++)),
      );

      await tester.pump(const Duration(seconds: 4));
      expect(jumlahRefresh, 0);

      await tester.pump(const Duration(seconds: 2));
      expect(jumlahRefresh, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
      expect(jumlahRefresh, 1);
    },
  );

  testWidgets(
    'refresh otomatis berhenti saat halaman tertutup halaman lain',
    (tester) async {
      var jumlahRefresh = 0;
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: _Probe(onRefresh: () => jumlahRefresh++),
        ),
      );

      await tester.pump(const Duration(seconds: 6));
      expect(jumlahRefresh, 1);

      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Halaman lain')),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 11));
      expect(jumlahRefresh, 1);
    },
  );
}
