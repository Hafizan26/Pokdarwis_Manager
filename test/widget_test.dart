import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokdarwis_manager/screens/login_screen.dart';
import 'package:pokdarwis_manager/widgets/bahari_logo.dart';

void main() {
  group('BahariLogo Widget', () {
    testWidgets('merender gambar logo dengan ukuran sesuai parameter', (
      WidgetTester tester,
    ) async {
      // Arrange
      const widget = MaterialApp(
        home: Scaffold(
          body: BahariLogo(size: 96),
        ),
      );

      // Act
      await tester.pumpWidget(widget);

      // Assert
      expect(find.byType(Image), findsOneWidget);
      final size = tester.getSize(find.byType(BahariLogo));
      expect(size, equals(const Size(96, 96)));
    });
  });

  group('LoginScreen Widget', () {
    testWidgets('menampilkan pesan error saat email dan kata sandi kosong', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen()),
      );
      final loginButton = find.widgetWithText(ElevatedButton, 'Masuk');

      // Act
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pump();

      // Assert
      expect(
        find.text('Email dan kata sandi harus diisi.'),
        findsOneWidget,
      );
    });

    testWidgets('ikon mata mengubah visibilitas kata sandi saat ditekan', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(home: LoginScreen()),
      );
      final toggleIcon = find.byIcon(Icons.visibility_off_outlined);
      expect(toggleIcon, findsOneWidget);

      // Act
      await tester.ensureVisible(toggleIcon);
      await tester.tap(toggleIcon);
      await tester.pump();

      // Assert
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });
  });
}
