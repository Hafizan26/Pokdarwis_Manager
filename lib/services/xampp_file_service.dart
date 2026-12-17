import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class HasilUploadXampp {
  final String fileName;
  final String originalName;
  final String folder;
  final String fileType;
  final String relativePath;
  final String fileUrl;

  const HasilUploadXampp({
    required this.fileName,
    required this.originalName,
    required this.folder,
    required this.fileType,
    required this.relativePath,
    required this.fileUrl,
  });
}

class XamppFileService {
  XamppFileService._internal([
    http.Client? client,
    this._baseUrl = urlDefaultWifiLaptop,
    this._sudahInisialisasi = false,
  ]) : _client = client ?? http.Client();

  static final XamppFileService instance = XamppFileService._internal();

  factory XamppFileService() => instance;

  /// Constructor untuk Dependency Injection saat pengujian unit.
  XamppFileService.withClient({
    required http.Client client,
    String baseUrl = urlDefaultWifiLaptop,
  }) : this._internal(client, baseUrl, true);

  static const String urlDefaultEmulator =
      'http://10.0.2.2/pokdarwis_api';
  static const String urlDefaultWifiLaptop =
      'http://192.168.110.80/pokdarwis_api';

  static const String _namaFileKonfigurasi = 'xampp_server_config.json';

  final http.Client _client;
  String _baseUrl;
  bool _sudahInisialisasi;

  String get baseUrl => _baseUrl;

  // ============================================================
  // 1. INISIALISASI & PENYIMPANAN ALAMAT SERVER LOKAL PER PERANGKAT
  // ============================================================

  Future<void> inisialisasi() async {
    if (_sudahInisialisasi) return;

    try {
      final fileConfig = await _ambilFileKonfigurasi();

      if (await fileConfig.exists()) {
        final isi = await fileConfig.readAsString();
        final data = jsonDecode(isi);
        final tersimpan = data['baseUrl']?.toString().trim() ?? '';

        if (tersimpan.isNotEmpty) {
          _baseUrl = _rapikanUrl(tersimpan);
          _sudahInisialisasi = true;
          return;
        }
      }

      // Deteksi otomatis: coba jalur khusus Emulator Android (10.0.2.2) terlebih dahulu
      final hasilEmulator = await cekKoneksiServer(
        urlUji: urlDefaultEmulator,
        batasDetik: 2,
      );

      if (hasilEmulator.berhasil) {
        _baseUrl = urlDefaultEmulator;
      } else {
        _baseUrl = urlDefaultWifiLaptop;
      }
    } catch (_) {
      _baseUrl = urlDefaultWifiLaptop;
    }

    _sudahInisialisasi = true;
  }

  Future<void> simpanBaseUrl(String urlBaru) async {
    final bersih = _rapikanUrl(urlBaru);
    if (bersih.isEmpty) {
      throw Exception('Alamat URL server XAMPP tidak boleh kosong.');
    }

    final uri = Uri.tryParse(bersih);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.trim().isEmpty) {
      throw Exception('Alamat URL server XAMPP tidak valid.');
    }

    _baseUrl = bersih;
    _sudahInisialisasi = true;

    final fileConfig = await _ambilFileKonfigurasi();
    await fileConfig.writeAsString(
      jsonEncode({'baseUrl': _baseUrl}),
    );
  }

  String _rapikanUrl(String input) {
    var teks = input.trim();
    if (teks.isEmpty) return '';

    if (!teks.startsWith('http://') && !teks.startsWith('https://')) {
      teks = 'http://$teks';
    }

    while (teks.endsWith('/')) {
      teks = teks.substring(0, teks.length - 1);
    }

    // Jika pengguna hanya mengetik IP (misal 192.168.110.80), lengkapi /pokdarwis_api
    final uri = Uri.tryParse(teks);
    if (uri != null && (uri.path.isEmpty || uri.path == '/')) {
      teks = '$teks/pokdarwis_api';
    }

    return teks;
  }

  Future<File> _ambilFileKonfigurasi() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_namaFileKonfigurasi');
  }

  // ============================================================
  // 2. RESOLVE URL DINAMIS (AGAR EMULATOR & HP FISIK SALING KOMPATIBEL)
  // ============================================================

  String resolveUrl(String rawUrlAtauPath) {
    final teks = rawUrlAtauPath.trim();
    if (teks.isEmpty) return '';

    // Ambil bagian mulai dari 'uploads/...' agar selalu mengikuti IP aktif saat ini
    final idxUploads = teks.indexOf('uploads/');
    if (idxUploads != -1) {
      final relativePath = teks.substring(idxUploads);
      return '$_baseUrl/$relativePath';
    }

    if (teks.startsWith('http://') || teks.startsWith('https://')) {
      return teks;
    }

    final bersih = teks.startsWith('/') ? teks.substring(1) : teks;
    return '$_baseUrl/$bersih';
  }

  // ============================================================
  // 3. TES KONEKSI KE SERVER APACHE XAMPP (ping.php)
  // ============================================================

  Future<({bool berhasil, String pesan})> cekKoneksiServer({
    String? urlUji,
    int batasDetik = 5,
  }) async {
    final targetBase =
        urlUji != null ? _rapikanUrl(urlUji) : _baseUrl;

    if (targetBase.isEmpty) {
      return (
        berhasil: false,
        pesan: 'Alamat server XAMPP belum diisi.',
      );
    }

    try {
      final uri = Uri.parse('$targetBase/ping.php');
      final response = await _client
          .get(uri)
          .timeout(Duration(seconds: batasDetik));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body is Map && body['status'] == true) {
          return (
            berhasil: true,
            pesan: body['message']?.toString() ??
                'Terhubung ke server XAMPP.',
          );
        }
      }

      return (
        berhasil: false,
        pesan:
            'Server merespons dengan kode ${response.statusCode}. Pastikan folder pokdarwis_api ada di htdocs.',
      );
    } catch (_) {
      return (
        berhasil: false,
        pesan:
            'Tidak dapat terhubung ke $targetBase. Pastikan Apache XAMPP aktif dan perangkat berada di jaringan yang sama.',
      );
    }
  }

  // ============================================================
  // 4. UPLOAD BERKAS FISIK KE XAMPP (upload.php)
  // ============================================================

  Future<HasilUploadXampp> unggahBerkas({
    required File file,
    required String folder,
    required String pokdarwisId,
    String oldFileName = '',
  }) async {
    await inisialisasi();

    if (!await file.exists()) {
      throw Exception('Berkas lokal tidak ditemukan.');
    }

    final uri = Uri.parse('$_baseUrl/upload.php');
    final request = http.MultipartRequest('POST', uri);

    request.fields['folder'] = folder;
    request.fields['pokdarwisId'] = pokdarwisId;
    if (oldFileName.trim().isNotEmpty) {
      request.fields['oldFileName'] = oldFileName.trim();
    }

    request.files.add(
      await http.MultipartFile.fromPath('file', file.path),
    );

    http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await request
          .send()
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw Exception(
        'Gagal menghubungi server XAMPP ($_baseUrl). '
        'Pastikan Apache menyala dan IP server sesuai.',
      );
    }

    final responseBody =
        await streamedResponse.stream.bytesToString();

    Map<String, dynamic> jsonMap;
    try {
      jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
    } catch (_) {
      throw Exception(
        'Respons server XAMPP tidak valid (HTTP ${streamedResponse.statusCode}).',
      );
    }

    if (streamedResponse.statusCode != 200 ||
        jsonMap['status'] != true) {
      final pesanError =
          jsonMap['message']?.toString() ?? 'Gagal mengunggah berkas.';
      throw Exception(pesanError);
    }

    final relativePath =
        jsonMap['relativePath']?.toString() ?? '';

    return HasilUploadXampp(
      fileName: jsonMap['fileName']?.toString() ?? '',
      originalName: jsonMap['originalName']?.toString() ?? '',
      folder: jsonMap['folder']?.toString() ?? folder,
      fileType: jsonMap['fileType']?.toString() ?? '',
      relativePath: relativePath,
      // Simpan relativePath agar fleksibel lintas Emulator & HP fisik
      fileUrl: relativePath.isNotEmpty
          ? relativePath
          : (jsonMap['fileUrl']?.toString() ?? ''),
    );
  }

  // ============================================================
  // 5. HAPUS BERKAS FISIK DARI XAMPP (delete.php)
  // ============================================================

  Future<void> hapusBerkas({
    required String folder,
    required String fileName,
  }) async {
    final namaBersih = fileName.trim();
    if (namaBersih.isEmpty) return;

    await inisialisasi();

    try {
      final uri = Uri.parse('$_baseUrl/delete.php');
      await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'folder': folder,
              'fileName': namaBersih,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Abaikan jika server sedang offline saat hapus metadata agar tidak menghambat penghapusan dokumen.
    }
  }

  // ============================================================
  // 6. UNDUH BYTES BERKAS (UNTUK LIHAT PDF / SHARE DOKUMEN)
  // ============================================================

  Future<Uint8List> unduhBytesBerkas(String urlAtauPath) async {
    await inisialisasi();

    final resolved = resolveUrl(urlAtauPath);
    if (resolved.isEmpty) {
      throw Exception('URL berkas kosong.');
    }

    final response = await _client
        .get(Uri.parse(resolved))
        .timeout(const Duration(seconds: 25));

    if (response.statusCode != 200) {
      throw Exception(
        'Berkas tidak ditemukan di server XAMPP (HTTP ${response.statusCode}).',
      );
    }

    return response.bodyBytes;
  }
}
