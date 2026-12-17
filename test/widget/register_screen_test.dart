import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokdarwis_manager/screens/register_screen.dart';

void main() {
  group('RegisterScreen Widget', () {
    testWidgets('menampilkan pesan error saat semua kolom masih kosong', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(home: RegisterScreen()),
      );
      final daftarButton =
          find.widgetWithText(ElevatedButton, 'Daftar Sekarang');

      // Act
      await tester.ensureVisible(daftarButton);
      await tester.tap(daftarButton);
      await tester.pump();

      // Assert
      expect(find.text('Semua kolom harus diisi.'), findsOneWidget);
    });

    testWidgets('menampilkan pesan error jika kata sandi kurang dari 6 karakter',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(home: RegisterScreen()),
      );
      final fields = find.byType(TextField);

      // Act
      await tester.enterText(fields.at(0), 'Pokdarwis Bahari');
      await tester.enterText(fields.at(1), 'bahari@example.com');
      await tester.enterText(fields.at(2), '12345');
      await tester.enterText(fields.at(3), '12345');

      final daftarButton =
          find.widgetWithText(ElevatedButton, 'Daftar Sekarang');
      await tester.ensureVisible(daftarButton);
      await tester.tap(daftarButton);
      await tester.pump();

      // Assert
      expect(find.text('Kata sandi minimal 6 karakter.'), findsOneWidget);
    });

    testWidgets('menampilkan pesan error jika konfirmasi kata sandi tidak sama',
        (WidgetTester tester) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(home: RegisterScreen()),
      );
      final fields = find.byType(TextField);

      // Act
      await tester.enterText(fields.at(0), 'Pokdarwis Bahari');
      await tester.enterText(fields.at(1), 'bahari@example.com');
      await tester.enterText(fields.at(2), 'rahasia123');
      await tester.enterText(fields.at(3), 'beda123');

      final daftarButton =
          find.widgetWithText(ElevatedButton, 'Daftar Sekarang');
      await tester.ensureVisible(daftarButton);
      await tester.tap(daftarButton);
      await tester.pump();

      // Assert
      expect(find.text('Konfirmasi kata sandi tidak sama.'), findsOneWidget);
    });
  });
}
