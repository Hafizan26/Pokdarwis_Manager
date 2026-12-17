import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:pokdarwis_manager/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End User Journey (Auth & Registration Flow)', () {
    testWidgets(
      'SplashScreen menuju LoginScreen, validasi form kosong, dan navigasi ke RegisterScreen',
      (WidgetTester tester) async {
        // Arrange: jalankan aplikasi penuh pada Android, atau PokdarwisApp pada desktop
        if (defaultTargetPlatform == TargetPlatform.android) {
          await app.main();
        } else {
          await tester.pumpWidget(const app.PokdarwisApp());
        }

        // Tunggu SplashScreen (timer 3 detik) berpindah ke LoginScreen
        await tester.pumpAndSettle(const Duration(seconds: 4));

        // Assert: pastikan sudah masuk LoginScreen
        expect(find.text('KELOLA USAHA WISATA BAHARI'), findsOneWidget);
        final tombolMasuk = find.widgetWithText(ElevatedButton, 'Masuk');
        expect(tombolMasuk, findsOneWidget);

        // Act 1: tekan Masuk tanpa mengisi form -> validasi tampil
        await tester.ensureVisible(tombolMasuk);
        await tester.tap(tombolMasuk);
        await tester.pump();

        // Assert 1
        expect(
          find.text('Email dan kata sandi harus diisi.'),
          findsOneWidget,
        );

        // Bersihkan SnackBar pertama agar tidak menutupi tombol saat navigasi/scroll
        ScaffoldMessenger.of(tester.element(tombolMasuk)).clearSnackBars();
        await tester.pumpAndSettle();

        // Act 2: navigasi dari LoginScreen ke RegisterScreen
        final tombolDaftarLink = find.text('Daftar sekarang');
        await tester.ensureVisible(tombolDaftarLink);
        await tester.tap(tombolDaftarLink);
        await tester.pumpAndSettle();

        // Assert 2: halaman RegisterScreen tampil dan validasi bekerja
        expect(find.text('Daftar Akun'), findsOneWidget);
        final tombolDaftar =
            find.widgetWithText(ElevatedButton, 'Daftar Sekarang');
        await tester.ensureVisible(tombolDaftar);
        await tester.tap(tombolDaftar);
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Semua kolom harus diisi.'), findsOneWidget);
      },
    );
  });
}
