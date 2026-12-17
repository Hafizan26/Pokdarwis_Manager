import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pokdarwis_manager/screens/form_anggota_screen.dart';

void main() {
  group('FormAnggotaScreen Widget', () {
    testWidgets('menampilkan judul Tambah Anggota dan tombol Simpan Anggota', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(
          home: FormAnggotaScreen(pokdarwisId: 'pkd-1'),
        ),
      );
      final listScrollable = find.byType(Scrollable).first;
      final simpanFinder = find.text('Simpan Anggota');

      // Act — scroll ke bawah karena FormAnggotaScreen memakai ListView
      await tester.scrollUntilVisible(
        simpanFinder,
        300,
        scrollable: listScrollable,
      );

      // Assert
      expect(find.text('Tambah Anggota'), findsOneWidget);
      expect(simpanFinder, findsOneWidget);
    });

    testWidgets('menampilkan error validasi saat nama dan peran kosong', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(
          home: FormAnggotaScreen(pokdarwisId: 'pkd-1'),
        ),
      );
      final listScrollable = find.byType(Scrollable).first;
      final simpanButton =
          find.widgetWithText(ElevatedButton, 'Simpan Anggota');

      // Act
      await tester.scrollUntilVisible(
        simpanButton,
        300,
        scrollable: listScrollable,
      );
      await tester.tap(simpanButton);
      await tester.pump();

      // Assert
      await tester.scrollUntilVisible(
        find.text('Nama anggota wajib diisi.'),
        -300,
        scrollable: listScrollable,
      );
      expect(find.text('Nama anggota wajib diisi.'), findsOneWidget);
      expect(
        find.text('Peran atau bidang anggota wajib diisi.'),
        findsOneWidget,
      );
    });

    testWidgets('memilih chip peran cepat mengisi input Peran / Bidang Usaha', (
      WidgetTester tester,
    ) async {
      // Arrange
      await tester.pumpWidget(
        const MaterialApp(
          home: FormAnggotaScreen(pokdarwisId: 'pkd-1'),
        ),
      );
      final listScrollable = find.byType(Scrollable).first;
      final chipPemandu = find.text('Pemandu Wisata');

      // Act
      await tester.scrollUntilVisible(
        chipPemandu,
        200,
        scrollable: listScrollable,
      );
      await tester.tap(chipPemandu);
      await tester.pump();

      // Assert — muncul 1 di field Peran dan 1 di chip
      expect(find.text('Pemandu Wisata'), findsNWidgets(2));
    });
  });
}
