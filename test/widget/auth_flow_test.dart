import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokdarwis_manager/main.dart';

void main() {
  group('Alur Auth End-to-End (Widget Flow)', () {
    testWidgets(
      'SplashScreen berpindah ke LoginScreen lalu navigasi ke RegisterScreen',
      (WidgetTester tester) async {
        // Arrange — jalankan root widget aplikasi (SplashScreen)
        await tester.pumpWidget(const PokdarwisApp());
        expect(
          find.textContaining('Sistem Komunitas Wisata Bahari RI'),
          findsOneWidget,
        );

        // Act 1 — lewati Timer 3 detik milik SplashScreen
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        // Assert 1 — sudah berada di LoginScreen
        expect(find.text('KELOLA USAHA WISATA BAHARI'), findsOneWidget);
        final tombolMasuk = find.widgetWithText(ElevatedButton, 'Masuk');
        expect(tombolMasuk, findsOneWidget);

        // Act 2 — tap Masuk dengan form kosong
        await tester.ensureVisible(tombolMasuk);
        await tester.tap(tombolMasuk);
        await tester.pump();
        expect(
          find.text('Email dan kata sandi harus diisi.'),
          findsOneWidget,
        );

        // Act 3 — navigasi ke RegisterScreen
        final daftarLink = find.text('Daftar sekarang');
        await tester.ensureVisible(daftarLink);
        await tester.tap(daftarLink);
        await tester.pumpAndSettle();

        // Assert 3 — sudah berada di RegisterScreen
        expect(find.text('Daftar Akun'), findsOneWidget);
        expect(
          find.widgetWithText(ElevatedButton, 'Daftar Sekarang'),
          findsOneWidget,
        );
      },
    );
  });
}
