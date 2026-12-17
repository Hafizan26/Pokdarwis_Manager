import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokdarwis_manager/screens/form_anggota_screen.dart';
import 'package:pokdarwis_manager/screens/login_screen.dart';
import 'package:pokdarwis_manager/screens/register_screen.dart';
import 'package:pokdarwis_manager/widgets/bahari_logo.dart';

void main() {
  group('Accessibility Guideline Audit', () {
    testWidgets('BahariLogo memenuhi pedoman label & ukuran tap target', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: Center(child: BahariLogo(size: 80))),
        ),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('LoginScreen memenuhi pedoman tap target dan label tombol', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('RegisterScreen memenuhi pedoman tap target dan label tombol', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });

    testWidgets('FormAnggotaScreen memenuhi pedoman tap target dan label tombol',
        (WidgetTester tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      await tester.pumpWidget(
        const MaterialApp(home: FormAnggotaScreen(pokdarwisId: 'pkd-1')),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  group('Performance Render Benchmark', () {
    testWidgets('LoginScreen rebuild frame cepat setelah interaksi', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
      await tester.pump();

      // Warm-up 1 frame sebelum pengukuran
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();

      final sw = Stopwatch();
      for (int i = 0; i < 10; i++) {
        await tester.tap(
          find.byIcon(
            i.isEven
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        );
        sw.start();
        await tester.pump();
        sw.stop();
      }

      final avgMs = sw.elapsedMicroseconds / 1000.0 / 10.0;
      debugPrint(
        'Rata-rata waktu frame rebuild LoginScreen: ${avgMs.toStringAsFixed(2)} ms/frame',
      );
      expect(avgMs, lessThan(50.0));
    });
  });
}
