import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/arsip_dokumen_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/pengaturan_xampp_dialog.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class FormArsipScreen extends StatefulWidget {
  final String pokdarwisId;
  final String? arsipId;
  final Map<String, dynamic>? initialData;
  final String? kategoriAwal;

  const FormArsipScreen({
    super.key,
    required this.pokdarwisId,
    this.arsipId,
    this.initialData,
    this.kategoriAwal,
  });

  bool get isEdit => arsipId != null && arsipId!.isNotEmpty;

  @override
  State<FormArsipScreen> createState() => _FormArsipScreenState();
}

class _FormArsipScreenState extends State<FormArsipScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ArsipDokumenService _arsipService = ArsipDokumenService();
  final XamppFileService _xamppService = XamppFileService.instance;
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _nomorController = TextEditingController();
  final TextEditingController _tahunController = TextEditingController();
  final TextEditingController _keteranganController =
      TextEditingController();

  String _kategoriDipilih = ArsipDokumenService.kategoriSkPembentukan;
  String _fileNamaAwal = '';
  String _fileUrlAwal = '';
  String _fileTipeAwal = '';

  File? _fileBaruDipilih;
  String _namaFileBaruLokal = '';
  String _ekstensiFileBaru = '';

  bool _isSaving = false;
  String _tahapProses = '';

  bool get _isSkPembentukan =>
      _kategoriDipilih == ArsipDokumenService.kategoriSkPembentukan;

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;
    if (data != null) {
      _judulController.text = data['judul']?.toString() ?? '';
      _nomorController.text = data['nomorDokumen']?.toString() ?? '';
      _keteranganController.text =
          data['keterangan']?.toString() ?? '';
      _fileNamaAwal = data['fileNama']?.toString() ?? '';
      _fileUrlAwal = data['fileUrl']?.toString() ?? '';
      _fileTipeAwal = data['fileTipe']?.toString() ?? '';

      final tahun = data['tahunBergabung'] ?? data['tahunDokumen'];
      if (tahun != null && tahun.toString() != '0') {
        _tahunController.text = tahun.toString();
      }

      final kat = data['kategori']?.toString() ?? '';
      if (ArsipDokumenService.daftarKategori.contains(kat)) {
        _kategoriDipilih = kat;
      }
    } else if (widget.kategoriAwal != null &&
        ArsipDokumenService.daftarKategori
            .contains(widget.kategoriAwal)) {
      _kategoriDipilih = widget.kategoriAwal!;
    }
  }

  @override
  void dispose() {
    _judulController.dispose();
    _nomorController.dispose();
    _tahunController.dispose();
    _keteranganController.dispose();
    super.dispose();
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

  String _formatUkuranFile(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  bool _apakahGambar(String ekstensi) {
    final e = ekstensi.toLowerCase();
    return e == 'jpg' || e == 'jpeg' || e == 'png';
  }

  // =====================================
  // PILIH SUMBER BERKAS (PDF / GALERI / KAMERA)
  // =====================================

  Future<void> _tampilkanPilihanBerkas() async {
    final sumber = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Berkas Dokumen',
                  style: TextStyle(
                    color: _deepBlue,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih dokumen PDF atau foto dokumen (maks. 10 MB):',
                  style: TextStyle(
                    color: _secondaryText,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _paleBlue,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: _oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Pilih File PDF / Gambar dari Memori',
                    style: TextStyle(
                      color: _navyText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Mendukung format PDF, JPG, JPEG, dan PNG',
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 10.5,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'dokumen'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _paleBlue,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: _oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri Foto',
                    style: TextStyle(
                      color: _navyText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Pilih foto hasil scan atau gambar dokumen',
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 10.5,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'galeri'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _paleBlue,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: _oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Foto Dokumen dengan Kamera',
                    style: TextStyle(
                      color: _navyText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Ambil foto fisik SK atau sertifikat secara langsung',
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 10.5,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'kamera'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (sumber == null || !mounted) return;

    if (sumber == 'dokumen') {
      await _pilihLewatFilePicker();
    } else if (sumber == 'galeri') {
      await _pilihLewatImagePicker(ImageSource.gallery);
    } else if (sumber == 'kamera') {
      await _pilihLewatImagePicker(ImageSource.camera);
    }
  }

  Future<void> _pilihLewatFilePicker() async {
    try {
      final hasil = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );

      if (hasil == null || hasil.files.isEmpty) return;

      final item = hasil.files.single;
      final path = item.path;
      if (path == null || path.isEmpty) {
        _showMessage('Gagal membaca lokasi berkas.');
        return;
      }

      final file = File(path);
      final ukuran = await file.length();
      if (ukuran > 10 * 1024 * 1024) {
        _showMessage('Ukuran berkas melebihi batas maksimal 10 MB.');
        return;
      }

      final ekstensi = (item.extension ?? '').toLowerCase();

      setState(() {
        _fileBaruDipilih = file;
        _namaFileBaruLokal = item.name;
        _ekstensiFileBaru = ekstensi;
      });

      if (_judulController.text.trim().isEmpty) {
        final tanpaEkstensi = item.name.replaceAll(
          RegExp(r'\.[a-zA-Z0-9]+$'),
          '',
        );
        _judulController.text = tanpaEkstensi;
      }
    } catch (e) {
      _showMessage('Gagal memilih berkas: $e');
    }
  }

  Future<void> _pilihLewatImagePicker(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
      );

      if (picked == null) return;

      final file = File(picked.path);
      final ukuran = await file.length();
      if (ukuran > 10 * 1024 * 1024) {
        _showMessage('Ukuran foto melebihi batas maksimal 10 MB.');
        return;
      }

      final nama = picked.name;
      final ekstensi = nama.contains('.')
          ? nama.split('.').last.toLowerCase()
          : 'jpg';

      setState(() {
        _fileBaruDipilih = file;
        _namaFileBaruLokal = nama;
        _ekstensiFileBaru = ekstensi;
      });
    } catch (e) {
      _showMessage('Gagal mengambil foto dokumen: $e');
    }
  }

  // =====================================
  // UPLOAD KE XAMPP LALU SIMPAN KE FIRESTORE
  // =====================================

  Future<void> _simpanArsip() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final ownerId = FirebaseAuth.instance.currentUser?.uid;

    if (ownerId == null) {
      _showMessage('Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }

    final teksTahun = _tahunController.text.trim();
    final int tahunDokumen =
        teksTahun.isEmpty ? 0 : (int.tryParse(teksTahun) ?? 0);

    setState(() {
      _isSaving = true;
      _tahapProses = _fileBaruDipilih != null
          ? 'Mengunggah berkas ke XAMPP...'
          : 'Menyimpan data ke Firestore...';
    });

    try {
      String? fileUrlSimpan;
      String? fileNamaSimpan;
      String? fileTipeSimpan;

      // 1. Jika ada berkas baru dipilih, unggah ke server XAMPP terlebih dahulu
      if (_fileBaruDipilih != null) {
        final hasilUpload = await _xamppService.unggahBerkas(
          file: _fileBaruDipilih!,
          folder: 'arsip',
          pokdarwisId: widget.pokdarwisId,
          oldFileName: _fileNamaAwal,
        );

        fileUrlSimpan = hasilUpload.fileUrl;
        fileNamaSimpan = hasilUpload.fileName;
        fileTipeSimpan = hasilUpload.fileType;

        if (mounted) {
          setState(() {
            _tahapProses = 'Menyimpan metadata ke Firestore...';
          });
        }
      }

      // 2. Simpan metadata ke Cloud Firestore
      if (widget.isEdit) {
        await _arsipService.perbaruiArsip(
          arsipId: widget.arsipId!,
          pokdarwisId: widget.pokdarwisId,
          ownerId: ownerId,
          judul: _judulController.text.trim(),
          kategori: _kategoriDipilih,
          nomorDokumen: _nomorController.text.trim(),
          tahunDokumen: tahunDokumen,
          keterangan: _keteranganController.text.trim(),
          fileUrl: fileUrlSimpan,
          fileNama: fileNamaSimpan,
          fileTipe: fileTipeSimpan,
        );
      } else {
        await _arsipService.tambahArsip(
          pokdarwisId: widget.pokdarwisId,
          ownerId: ownerId,
          judul: _judulController.text.trim(),
          kategori: _kategoriDipilih,
          nomorDokumen: _nomorController.text.trim(),
          tahunDokumen: tahunDokumen,
          keterangan: _keteranganController.text.trim(),
          fileUrl: fileUrlSimpan ?? '',
          fileNama: fileNamaSimpan ?? '',
          fileTipe: fileTipeSimpan ?? '',
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      final pesanBersih =
          e.toString().replaceFirst('Exception: ', '');
      _showMessage(pesanBersih);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _tahapProses = '';
        });
      }
    }
  }

  // =====================================
  // KOMPONEN INPUT FORM
  // =====================================

  Widget _labelInput(String teks, {bool wajib = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          Text(
            teks,
            style: const TextStyle(
              color: _navyText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (wajib)
            const Text(
              ' *',
              style: TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
  }

  InputDecoration _dekorasiInput({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: _secondaryText,
        fontSize: 12,
      ),
      prefixIcon: Icon(
        icon,
        color: _oceanBlue,
        size: 20,
      ),
      filled: true,
      fillColor: _paleBlue,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: _oceanBlue,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.2,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.4,
        ),
      ),
    );
  }

  // =====================================
  // KOTAK UPLOAD SATU PINTU (XAMPP)
  // =====================================

  Widget _areaUploadBerkas() {
    final adaFileBaru = _fileBaruDipilih != null;
    final adaFileLama =
        _fileNamaAwal.isNotEmpty || _fileUrlAwal.isNotEmpty;

    return Container(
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'UPLOAD BERKAS (SERVER XAMPP)',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _isSaving
                    ? null
                    : () async {
                        final diubah =
                            await tampilkanDialogPengaturanXampp(context);
                        if (diubah == true && mounted) {
                          setState(() {});
                          _showMessage('Alamat server XAMPP diperbarui.');
                        }
                      },
                child: const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.settings_ethernet_rounded,
                        size: 14,
                        color: _oceanBlue,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'IP Server',
                        style: TextStyle(
                          color: _oceanBlue,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _paleBlue.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: adaFileBaru
                    ? Colors.green.shade400
                    : _oceanBlue.withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                if (adaFileBaru && _apakahGambar(_ekstensiFileBaru))
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      _fileBaruDipilih!,
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else if (!adaFileBaru &&
                    adaFileLama &&
                    _apakahGambar(_fileTipeAwal) &&
                    _fileUrlAwal.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      _xamppService.resolveUrl(_fileUrlAwal),
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 70,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: _secondaryText,
                          size: 32,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      (adaFileBaru && _ekstensiFileBaru == 'pdf') ||
                              (!adaFileBaru &&
                                  _fileTipeAwal.toLowerCase() == 'pdf')
                          ? Icons.picture_as_pdf_rounded
                          : Icons.upload_file_rounded,
                      color: (adaFileBaru &&
                                  _ekstensiFileBaru == 'pdf') ||
                              (!adaFileBaru &&
                                  _fileTipeAwal.toLowerCase() == 'pdf')
                          ? Colors.red.shade600
                          : _oceanBlue,
                      size: 28,
                    ),
                  ),

                const SizedBox(height: 10),

                if (adaFileBaru) ...[
                  Text(
                    _namaFileBaruLokal,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navyText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  FutureBuilder<int>(
                    future: _fileBaruDipilih!.length(),
                    builder: (context, snapshot) {
                      final teksUkuran = snapshot.hasData
                          ? _formatUkuranFile(snapshot.data!)
                          : '';
                      return Text(
                        'Siap diunggah ke XAMPP • ${_ekstensiFileBaru.toUpperCase()} $teksUkuran',
                        style: TextStyle(
                          color: Colors.green.shade800,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    },
                  ),
                ] else if (adaFileLama) ...[
                  Text(
                    _fileNamaAwal.isNotEmpty
                        ? _fileNamaAwal
                        : 'Berkas tersimpan di XAMPP',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _navyText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Berkas saat ini sudah tersimpan di server XAMPP.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 10.5,
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Belum ada berkas dipilih',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navyText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pilih file PDF SK, AD/ART, sertifikat, atau foto dokumen '
                    '(PDF, JPG, JPEG, PNG • maks. 10 MB).',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _secondaryText,
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed:
                          _isSaving ? null : _tampilkanPilihanBerkas,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _oceanBlue,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.attach_file_rounded,
                        size: 17,
                      ),
                      label: Text(
                        (adaFileBaru || adaFileLama)
                            ? 'Ganti Berkas'
                            : 'Pilih Berkas / Foto',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (adaFileBaru)
                      OutlinedButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () {
                                setState(() {
                                  _fileBaruDipilih = null;
                                  _namaFileBaruLokal = '';
                                  _ekstensiFileBaru = '';
                                });
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text(
                          'Batal Pilih',
                          style: TextStyle(fontSize: 11.5),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // BUILD
  // =====================================

  @override
  Widget build(BuildContext context) {
    final judulHalaman = widget.isEdit
        ? 'Edit Dokumen Arsip'
        : 'Tambah Dokumen & Arsip';
    final teksTombolSimpan = _isSaving
        ? (_tahapProses.isNotEmpty
            ? _tahapProses
            : 'Menyimpan Dokumen...')
        : (widget.isEdit ? 'Simpan Perubahan' : 'Simpan Dokumen');

    return Scaffold(
      backgroundColor: _pageBackground,
      appBar: AppBar(
        backgroundColor: _pageBackground,
        elevation: 0,
        centerTitle: true,
        title: Text(
          judulHalaman,
          style: const TextStyle(
            color: _deepBlue,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: _deepBlue,
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
            children: [
              // 1. KARTU PILIHAN JENIS DOKUMEN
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
                      'JENIS DOKUMEN',
                      style: TextStyle(
                        color: _deepBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Pilih kategori dokumen yang ingin disimpan (SK Pembentukan atau Arsip Dokumen lainnya):',
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ArsipDokumenService.daftarKategori
                          .map((kategori) {
                        final bool dipilih =
                            _kategoriDipilih == kategori;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _kategoriDipilih = kategori;
                                  });
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: dipilih ? _oceanBlue : _paleBlue,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: dipilih
                                    ? _oceanBlue
                                    : _oceanBlue.withValues(alpha: 0.15),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _ikonKategori(kategori),
                                  size: 16,
                                  color: dipilih
                                      ? Colors.white
                                      : _oceanBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  kategori,
                                  style: TextStyle(
                                    color: dipilih
                                        ? Colors.white
                                        : _navyText,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_isSkPembentukan) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: _paleBlue,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: _oceanBlue,
                              size: 17,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Nomor SK pada kategori SK Pembentukan akan otomatis '
                                'ditampilkan pada kartu Profil Pokdarwis dan menandai '
                                'status legalitas menjadi Terverifikasi.',
                                style: TextStyle(
                                  color: _deepBlue,
                                  fontSize: 10.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. KARTU UPLOAD BERKAS KE SERVER XAMPP
              _areaUploadBerkas(),

              const SizedBox(height: 16),

              // 3. KARTU DETAIL METADATA DOKUMEN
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
                      'RINCIAN DOKUMEN',
                      style: TextStyle(
                        color: _deepBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 14),

                    _labelInput('Judul / Nama Dokumen', wajib: true),
                    TextFormField(
                      controller: _judulController,
                      enabled: !_isSaving,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: _dekorasiInput(
                        hint: _isSkPembentukan
                            ? 'Contoh: SK Pembentukan Pokdarwis Bahari'
                            : 'Contoh: AD/ART Pokdarwis atau Sertifikat HPI',
                        icon: Icons.description_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Judul dokumen wajib diisi.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _labelInput(
                      _isSkPembentukan
                          ? 'Nomor SK Pembentukan'
                          : 'Nomor Dokumen / Surat',
                      wajib: _isSkPembentukan,
                    ),
                    TextFormField(
                      controller: _nomorController,
                      enabled: !_isSaving,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: _dekorasiInput(
                        hint: _isSkPembentukan
                            ? 'Contoh: 141/08/KPTS/2024'
                            : 'Masukkan nomor surat/sertifikat (opsional)',
                        icon: Icons.confirmation_number_outlined,
                      ),
                      validator: (value) {
                        if (_isSkPembentukan &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Nomor SK Pembentukan wajib diisi.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Tahun Terbit / Tahun SK'),
                    TextFormField(
                      controller: _tahunController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: _dekorasiInput(
                        hint: 'Contoh: 2024 (opsional)',
                        icon: Icons.calendar_today_outlined,
                      ),
                      validator: (value) {
                        final teks = value?.trim() ?? '';
                        if (teks.isEmpty) return null;

                        final angka = int.tryParse(teks);
                        if (angka == null ||
                            angka < 1970 ||
                            angka > DateTime.now().year + 1) {
                          return 'Masukkan tahun 4 digit yang valid.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Keterangan / Catatan'),
                    TextFormField(
                      controller: _keteranganController,
                      enabled: !_isSaving,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: _isSkPembentukan
                            ? 'Contoh: Ditetapkan oleh Kepala Desa / Dinas Pariwisata'
                            : 'Catatan tambahan mengenai dokumen ini (opsional)',
                        hintStyle: const TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 42),
                          child: Icon(
                            Icons.notes_rounded,
                            color: _oceanBlue,
                            size: 20,
                          ),
                        ),
                        filled: true,
                        fillColor: _paleBlue,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(11),
                          borderSide: const BorderSide(
                            color: _oceanBlue,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _simpanArsip,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _deepBlue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        _deepBlue.withValues(alpha: 0.6),
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined, size: 20),
                  label: Text(
                    teksTombolSimpan,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
