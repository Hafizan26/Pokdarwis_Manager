import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../services/arsip_dokumen_service.dart';
import '../services/xampp_file_service.dart';
import 'form_arsip_screen.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class DetailArsipScreen extends StatefulWidget {
  final String pokdarwisId;
  final String arsipId;
  final Map<String, dynamic>? initialData;

  const DetailArsipScreen({
    super.key,
    required this.pokdarwisId,
    required this.arsipId,
    this.initialData,
  });

  @override
  State<DetailArsipScreen> createState() => _DetailArsipScreenState();
}

class _DetailArsipScreenState extends State<DetailArsipScreen> {
  final ArsipDokumenService _arsipService = ArsipDokumenService();
  final XamppFileService _xamppService = XamppFileService.instance;

  Map<String, dynamic>? _dataArsip;
  bool _isLoading = false;
  bool _isMemprosesAksi = false;
  bool _sedangMembukaBerkas = false;
  String? _errorMessage;
  bool _adaPerubahan = false;

  static const List<String> _namaBulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String? get _ownerId => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();

    if (widget.initialData != null) {
      _dataArsip = Map<String, dynamic>.from(widget.initialData!);
    }

    _muatDetailArsip(
      tampilkanLoading: _dataArsip == null,
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _kembaliKeDaftar([String? hasilKhusus]) {
    if (_isMemprosesAksi || _sedangMembukaBerkas) return;

    final hasil = hasilKhusus ?? (_adaPerubahan ? 'diperbarui' : null);
    Navigator.pop(context, hasil);
  }

  IconData _ikonKategori(String kategori) {
    switch (kategori) {
      case 'SK Pembentukan':
        return Icons.verified_outlined;
      case 'AD / ART':
        return Icons.menu_book_rounded;
      case 'Sertifikat':
        return Icons.workspace_premium_outlined;
      case 'Surat Resmi':
        return Icons.mail_outline_rounded;
      default:
        return Icons.folder_open_rounded;
    }
  }

  bool _apakahPdf(String tipe, String namaFile) {
    if (tipe.toLowerCase() == 'pdf') return true;
    return namaFile.toLowerCase().endsWith('.pdf');
  }

  bool _apakahGambar(String tipe, String namaFile) {
    final t = tipe.toLowerCase();
    if (t == 'jpg' || t == 'jpeg' || t == 'png') return true;
    final n = namaFile.toLowerCase();
    return n.endsWith('.jpg') ||
        n.endsWith('.jpeg') ||
        n.endsWith('.png');
  }

  // =====================================
  // MUAT DETAIL ARSIP DARI FIRESTORE
  // =====================================

  Future<void> _muatDetailArsip({
    bool tampilkanLoading = true,
  }) async {
    final ownerId = _ownerId;

    if (ownerId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Pengguna belum login.';
      });
      return;
    }

    if (tampilkanLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = null;
      });
    }

    try {
      final hasil = await _arsipService.ambilArsipById(
        arsipId: widget.arsipId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      if (hasil == null) {
        setState(() {
          _dataArsip = null;
          _isLoading = false;
          _errorMessage = 'Dokumen tidak ditemukan.';
        });
        return;
      }

      setState(() {
        _dataArsip = hasil;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        if (_dataArsip == null) {
          _errorMessage = 'Gagal memuat detail dokumen.';
        }
      });

      if (_dataArsip != null) {
        _showMessage('Gagal menyegarkan data dokumen.');
      }
    }
  }

  // =====================================
  // BUKA / LIHAT DOKUMEN DARI XAMPP
  // =====================================

  Future<void> _bukaPratinjauPdf(
    String fileUrl,
    String judulDokumen,
    String fileNama,
  ) async {
    setState(() {
      _sedangMembukaBerkas = true;
    });

    try {
      final Uint8List bytes =
          await _xamppService.unduhBytesBerkas(fileUrl);

      if (!mounted) return;

      setState(() {
        _sedangMembukaBerkas = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _LayarBacaPdf(
            judul: judulDokumen,
            namaFile: fileNama.isNotEmpty ? fileNama : 'Dokumen.pdf',
            bytesPdf: bytes,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sedangMembukaBerkas = false;
      });
      final pesan = e.toString().replaceFirst('Exception: ', '');
      _showMessage(pesan);
    }
  }

  void _bukaGambarPenuh(String resolvedUrl, String judul) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              judul,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                resolvedUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Text(
                  'Gagal memuat gambar dari server XAMPP.',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bagikanBerkas(
    String fileUrl,
    String fileNama,
    bool isPdf,
  ) async {
    setState(() {
      _sedangMembukaBerkas = true;
    });

    try {
      final bytes = await _xamppService.unduhBytesBerkas(fileUrl);
      final namaAman = fileNama.isNotEmpty
          ? fileNama
          : (isPdf ? 'Dokumen_Arsip.pdf' : 'Dokumen_Arsip.jpg');

      if (isPdf) {
        await Printing.sharePdf(
          bytes: bytes,
          filename: namaAman,
        );
      } else {
        final tempDir = await getTemporaryDirectory();
        final fileSementara = File('${tempDir.path}/$namaAman');
        await fileSementara.writeAsBytes(bytes);

        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(fileSementara.path)],
          ),
        );
      }
    } catch (e) {
      final pesan = e.toString().replaceFirst('Exception: ', '');
      _showMessage('Gagal membagikan berkas: $pesan');
    } finally {
      if (mounted) {
        setState(() {
          _sedangMembukaBerkas = false;
        });
      }
    }
  }

  // =====================================
  // BUKA EDIT DOKUMEN
  // =====================================

  Future<void> _bukaEditArsip() async {
    final dataSaatIni = _dataArsip;
    if (dataSaatIni == null || _isMemprosesAksi) return;

    final berhasilEdit = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormArsipScreen(
          pokdarwisId: widget.pokdarwisId,
          arsipId: widget.arsipId,
          initialData: dataSaatIni,
        ),
      ),
    );

    if (berhasilEdit == true && mounted) {
      _adaPerubahan = true;
      await _muatDetailArsip(tampilkanLoading: true);
      _showMessage('Dokumen berhasil diperbarui.');
    }
  }

  // =====================================
  // HAPUS DOKUMEN (FIRESTORE + SERVER XAMPP)
  // =====================================

  Future<void> _konfirmasiHapusArsip(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    if (ownerId == null) {
      _showMessage('Sesi login tidak ditemukan.');
      return;
    }

    final judul = data['judul']?.toString().trim() ?? 'dokumen ini';
    final fileNama = data['fileNama']?.toString().trim() ?? '';

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.red.shade600,
                size: 22,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Hapus Dokumen',
                  style: TextStyle(
                    color: _navyText,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus dokumen "$judul"? '
            'Metadata di Firestore dan file fisik di server XAMPP akan dihapus.',
            style: const TextStyle(
              color: _navyText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Batal',
                style: TextStyle(color: _secondaryText),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya, Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true || !mounted) return;

    setState(() {
      _isMemprosesAksi = true;
    });

    try {
      if (fileNama.isNotEmpty) {
        await _xamppService.hapusBerkas(
          folder: 'arsip',
          fileName: fileNama,
        );
      }

      await _arsipService.hapusArsip(
        arsipId: widget.arsipId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      Navigator.pop(context, 'dihapus');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isMemprosesAksi = false;
      });
      _showMessage('Gagal menghapus dokumen: $e');
    }
  }

  String _formatWaktu(dynamic nilai) {
    if (nilai is Timestamp) {
      final dt = nilai.toDate();
      final bulan = _namaBulan[dt.month - 1];
      final jam = dt.hour.toString().padLeft(2, '0');
      final menit = dt.minute.toString().padLeft(2, '0');
      return '${dt.day} $bulan ${dt.year}, $jam:$menit';
    }
    return '-';
  }

  Widget _itemDetail({
    required IconData icon,
    required String label,
    required String nilai,
    bool kosong = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _paleBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: _oceanBlue,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _secondaryText,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  nilai,
                  style: TextStyle(
                    color: kosong ? _secondaryText : _navyText,
                    fontSize: 13,
                    fontWeight:
                        kosong ? FontWeight.normal : FontWeight.w600,
                    fontStyle:
                        kosong ? FontStyle.italic : FontStyle.normal,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tampilanError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Terjadi kesalahan.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navyText,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              onPressed: () => _muatDetailArsip(tampilkanLoading: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _deepBlue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kontenDetail(Map<String, dynamic> data) {
    final judul = data['judul']?.toString().trim() ?? '';
    final kategori = data['kategori']?.toString().trim() ?? 'Arsip Lainnya';
    final nomorDokumen =
        data['nomorDokumen']?.toString().trim() ?? '';
    final keterangan = data['keterangan']?.toString().trim() ?? '';
    final fileNama = data['fileNama']?.toString().trim() ?? '';
    final fileUrl = data['fileUrl']?.toString().trim() ?? '';
    final fileTipe = data['fileTipe']?.toString().trim() ?? '';

    final tahunRaw = (data['tahunDokumen'] ?? 0).toString();
    final tahunKosong = tahunRaw.isEmpty || tahunRaw == '0';
    final isSk = kategori == ArsipDokumenService.kategoriSkPembentukan;

    final sumberPath = fileUrl.isNotEmpty
        ? fileUrl
        : (fileNama.isNotEmpty ? 'uploads/arsip/$fileNama' : '');
    final resolvedUrl = _xamppService.resolveUrl(sumberPath);
    final adaBerkas = resolvedUrl.isNotEmpty;
    final isPdf = _apakahPdf(fileTipe, fileNama);
    final isGambar = _apakahGambar(fileTipe, fileNama);

    final waktuPerubahan = data['updatedAt'] ?? data['createdAt'];
    final sedangSibuk =
        _isLoading || _isMemprosesAksi || _sedangMembukaBerkas;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      children: [
        // HEADER DOKUMEN
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 22,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF006B94),
                Color(0xFF36A8E4),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _oceanBlue.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white54,
                  ),
                ),
                child: Icon(
                  _ikonKategori(kategori),
                  color: Colors.white,
                  size: 34,
                ),
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  kategori.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                judul.isEmpty ? 'Judul belum diisi' : judul,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),

              if (nomorDokumen.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  'No: $nomorDokumen',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 18),

        // KARTU BERKAS FISIK PADA SERVER XAMPP
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: _oceanBlue.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BERKAS FISIK (SERVER XAMPP)',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 12),

              if (adaBerkas && isGambar) ...[
                GestureDetector(
                  onTap: () => _bukaGambarPenuh(
                    resolvedUrl,
                    judul.isEmpty ? 'Gambar Dokumen' : judul,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      resolvedUrl,
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 90,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _paleBlue,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'Gambar tidak dapat dimuat. Pastikan Apache XAMPP aktif & IP Server sesuai.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _secondaryText,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: adaBerkas
                          ? const Color(0xFFE7F7ED)
                          : _paleBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      adaBerkas
                          ? (isPdf
                              ? Icons.picture_as_pdf_rounded
                              : Icons.image_outlined)
                          : Icons.upload_file_outlined,
                      color: adaBerkas
                          ? (isPdf
                              ? Colors.red.shade600
                              : Colors.green.shade700)
                          : _oceanBlue,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          adaBerkas
                              ? (fileNama.isNotEmpty
                                  ? fileNama
                                  : 'Berkas Tersimpan di XAMPP')
                              : 'Belum Ada Berkas Diunggah',
                          style: const TextStyle(
                            color: _navyText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          adaBerkas
                              ? 'Tersimpan di folder uploads/arsip XAMPP.'
                              : 'Tekan "Edit Dokumen" untuk melampirkan file PDF atau foto.',
                          style: const TextStyle(
                            color: _secondaryText,
                            fontSize: 10.5,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (adaBerkas) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: sedangSibuk
                            ? null
                            : () {
                                if (isPdf) {
                                  _bukaPratinjauPdf(
                                    sumberPath,
                                    judul.isEmpty ? 'Dokumen PDF' : judul,
                                    fileNama,
                                  );
                                } else {
                                  _bukaGambarPenuh(
                                    resolvedUrl,
                                    judul.isEmpty
                                        ? 'Gambar Dokumen'
                                        : judul,
                                  );
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _oceanBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: _sedangMembukaBerkas
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                isPdf
                                    ? Icons.visibility_outlined
                                    : Icons.zoom_in_rounded,
                                size: 17,
                              ),
                        label: Text(
                          isPdf ? 'Buka PDF' : 'Lihat Penuh',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: sedangSibuk
                          ? null
                          : () => _bagikanBerkas(
                                sumberPath,
                                fileNama,
                                isPdf,
                              ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _deepBlue,
                        side: const BorderSide(color: _oceanBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 16),
                      label: const Text(
                        'Bagikan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        // KARTU RINCIAN INFORMASI DOKUMEN
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: _oceanBlue.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'INFORMASI DOKUMEN',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 16),

              _itemDetail(
                icon: _ikonKategori(kategori),
                label: 'Kategori Dokumen',
                nilai: kategori,
              ),

              _itemDetail(
                icon: Icons.description_outlined,
                label: 'Judul Dokumen',
                nilai: judul.isEmpty ? 'Belum diisi' : judul,
                kosong: judul.isEmpty,
              ),

              _itemDetail(
                icon: Icons.confirmation_number_outlined,
                label: isSk
                    ? 'Nomor SK Pembentukan'
                    : 'Nomor Dokumen / Surat',
                nilai:
                    nomorDokumen.isEmpty ? 'Belum diisi' : nomorDokumen,
                kosong: nomorDokumen.isEmpty,
              ),

              _itemDetail(
                icon: Icons.calendar_today_outlined,
                label: 'Tahun Terbit',
                nilai: tahunKosong ? 'Belum diisi' : tahunRaw,
                kosong: tahunKosong,
              ),

              _itemDetail(
                icon: Icons.notes_rounded,
                label: 'Keterangan',
                nilai: keterangan.isEmpty ? 'Tidak ada catatan' : keterangan,
                kosong: keterangan.isEmpty,
              ),

              _itemDetail(
                icon: Icons.schedule_outlined,
                label: 'Terakhir Diperbarui',
                nilai: _formatWaktu(waktuPerubahan),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // TOMBOL EDIT DOKUMEN
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: sedangSibuk ? null : _bukaEditArsip,
            style: ElevatedButton.styleFrom(
              backgroundColor: _deepBlue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _deepBlue.withValues(alpha: 0.55),
              disabledForegroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            icon: const Icon(Icons.edit_outlined, size: 19),
            label: const Text(
              'Edit Dokumen / Lampirkan File',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // TOMBOL HAPUS DOKUMEN
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed:
                sedangSibuk ? null : () => _konfirmasiHapusArsip(data),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red.shade700,
              side: BorderSide(
                color: sedangSibuk
                    ? Colors.red.withValues(alpha: 0.3)
                    : Colors.red.shade400,
              ),
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _isMemprosesAksi
                ? SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.red.shade600,
                    ),
                  )
                : Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Colors.red.shade700,
                  ),
            label: Text(
              _isMemprosesAksi ? 'Memproses...' : 'Hapus Dokumen',
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _kembaliKeDaftar();
      },
      child: Scaffold(
        backgroundColor: _pageBackground,
        appBar: AppBar(
          backgroundColor: _pageBackground,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            onPressed: (_isMemprosesAksi || _sedangMembukaBerkas)
                ? null
                : () => _kembaliKeDaftar(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _deepBlue,
            ),
            tooltip: 'Kembali',
          ),
          title: const Text(
            'Detail Dokumen',
            style: TextStyle(
              color: _deepBlue,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              onPressed:
                  (_isLoading || _isMemprosesAksi || _sedangMembukaBerkas)
                      ? null
                      : () => _muatDetailArsip(tampilkanLoading: true),
              icon: const Icon(
                Icons.refresh_rounded,
                color: _deepBlue,
              ),
              tooltip: 'Muat ulang',
            ),
          ],
        ),
        body: RefreshIndicator(
          color: _oceanBlue,
          onRefresh: () => _muatDetailArsip(tampilkanLoading: false),
          child: _isLoading
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(
                      height: 350,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: _oceanBlue,
                        ),
                      ),
                    ),
                  ],
                )
              : _errorMessage != null || _dataArsip == null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 350,
                          child: _tampilanError(),
                        ),
                      ],
                    )
                  : _kontenDetail(_dataArsip!),
        ),
      ),
    );
  }
}

class _LayarBacaPdf extends StatelessWidget {
  final String judul;
  final String namaFile;
  final Uint8List bytesPdf;

  const _LayarBacaPdf({
    required this.judul,
    required this.namaFile,
    required this.bytesPdf,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        backgroundColor: _pageBackground,
        elevation: 0,
        title: Text(
          judul,
          style: const TextStyle(
            color: _deepBlue,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: _deepBlue),
      ),
      body: PdfPreview(
        build: (_) async => bytesPdf,
        pdfFileName: namaFile,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
      ),
    );
  }
}
