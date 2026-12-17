import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:pokdarwis_manager/services/xampp_file_service.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockHttpClient mockClient;
  late XamppFileService service;

  setUpAll(() {
    registerFallbackValue(Uri.parse('http://127.0.0.1/pokdarwis_api'));
  });

  setUp(() {
    mockClient = MockHttpClient();
    service = XamppFileService.withClient(
      client: mockClient,
      baseUrl: 'http://192.168.1.10/pokdarwis_api',
    );
  });

  group('XamppFileService.resolveUrl', () {
    test('mengembalikan string kosong jika input kosong atau spasi', () {
      expect(service.resolveUrl('   '), equals(''));
    });

    test('mengonversi path uploads relatif mengikuti baseUrl aktif', () {
      // Arrange
      const path = 'http://10.0.2.2/pokdarwis_api/uploads/anggota/foto.jpg';

      // Act
      final hasil = service.resolveUrl(path);

      // Assert
      expect(
        hasil,
        equals('http://192.168.1.10/pokdarwis_api/uploads/anggota/foto.jpg'),
      );
    });

    test('mempertahankan URL eksternal http/https non-uploads', () {
      // Arrange
      const url = 'https://example.com/images/logo.png';

      // Act
      final hasil = service.resolveUrl(url);

      // Assert
      expect(hasil, equals(url));
    });
  });

  group('XamppFileService.cekKoneksiServer (Mocking HTTP)', () {
    test('mengembalikan berhasil true saat server merespons 200 OK', () async {
      // Arrange
      when(() => mockClient.get(any())).thenAnswer(
        (_) async => http.Response(
          '{"status": true, "message": "Server XAMPP aktif"}',
          200,
        ),
      );

      // Act
      final hasil = await service.cekKoneksiServer();

      // Assert
      expect(hasil.berhasil, isTrue);
      expect(hasil.pesan, equals('Server XAMPP aktif'));
      verify(
        () => mockClient.get(
          Uri.parse('http://192.168.1.10/pokdarwis_api/ping.php'),
        ),
      ).called(1);
    });

    test('mengembalikan berhasil false saat server merespons error 500',
        () async {
      // Arrange
      when(() => mockClient.get(any())).thenAnswer(
        (_) async => http.Response('Internal Server Error', 500),
      );

      // Act
      final hasil = await service.cekKoneksiServer();

      // Assert
      expect(hasil.berhasil, isFalse);
      expect(hasil.pesan, contains('kode 500'));
    });

    test('mengembalikan berhasil false saat terjadi timeout jaringan',
        () async {
      // Arrange
      when(() => mockClient.get(any())).thenThrow(
        TimeoutException('Connection timed out'),
      );

      // Act
      final hasil = await service.cekKoneksiServer();

      // Assert
      expect(hasil.berhasil, isFalse);
      expect(hasil.pesan, contains('Tidak dapat terhubung'));
    });

    test('mengembalikan berhasil false tanpa HTTP call jika urlUji kosong',
        () async {
      // Act
      final hasil = await service.cekKoneksiServer(urlUji: '   ');

      // Assert
      expect(hasil.berhasil, isFalse);
      expect(hasil.pesan, equals('Alamat server XAMPP belum diisi.'));
      verifyNever(() => mockClient.get(any()));
    });
  });

  group('XamppFileService.unduhBytesBerkas & hapusBerkas', () {
    test('unduhBytesBerkas mengembalikan bytes saat status 200 OK', () async {
      // Arrange
      final expectedBytes = Uint8List.fromList([1, 2, 3, 4]);
      when(() => mockClient.get(any())).thenAnswer(
        (_) async => http.Response.bytes(expectedBytes, 200),
      );

      // Act
      final bytes =
          await service.unduhBytesBerkas('uploads/arsip/sk_pokdarwis.pdf');

      // Assert
      expect(bytes, equals(expectedBytes));
    });

    test('unduhBytesBerkas melempar Exception saat berkas 404 Not Found',
        () async {
      // Arrange
      when(() => mockClient.get(any())).thenAnswer(
        (_) async => http.Response('Not Found', 404),
      );

      // Act & Assert
      await expectLater(
        () => service.unduhBytesBerkas('uploads/arsip/hilang.pdf'),
        throwsA(isA<Exception>()),
      );
    });

    test('hapusBerkas tidak memanggil POST jika fileName kosong', () async {
      // Act
      await service.hapusBerkas(folder: 'anggota', fileName: '  ');

      // Assert
      verifyNever(
        () => mockClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      );
    });

    test('hapusBerkas mengirim POST ke delete.php saat fileName valid',
        () async {
      // Arrange
      when(
        () => mockClient.post(
          any(),
          headers: any(named: 'headers'),
          body: any(named: 'body'),
        ),
      ).thenAnswer((_) async => http.Response('{"status": true}', 200));

      // Act
      await service.hapusBerkas(folder: 'anggota', fileName: 'foto.jpg');

      // Assert
      verify(
        () => mockClient.post(
          Uri.parse('http://192.168.1.10/pokdarwis_api/delete.php'),
          headers: {'Content-Type': 'application/json'},
          body: any(named: 'body'),
        ),
      ).called(1);
    });
  });

  group('XamppFileService.simpanBaseUrl (Validasi Keamanan URL)', () {
    test('melempar Exception jika URL server kosong', () async {
      await expectLater(
        () => service.simpanBaseUrl('   '),
        throwsA(isA<Exception>()),
      );
    });

    test('melempar Exception jika URL server tidak memiliki host valid',
        () async {
      await expectLater(
        () => service.simpanBaseUrl('http://'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
