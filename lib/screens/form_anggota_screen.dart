import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../services/anggota_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/foto_avatar_xampp.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class FormAnggotaScreen extends StatefulWidget {
  final String pokdarwisId;
  final String? anggotaId;
  final Map<String, dynamic>? initialData;

  const FormAnggotaScreen({
    super.key,
    required this.pokdarwisId,
    this.anggotaId,
    this.initialData,
  });

  bool get isEdit => anggotaId != null && anggotaId!.isNotEmpty;

  @override
  State<FormAnggotaScreen> createState() => _FormAnggotaScreenState();
}

class _FormAnggotaScreenState extends State<FormAnggotaScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final AnggotaService _anggotaService = AnggotaService();
  final XamppFileService _xamppService = XamppFileService.instance;
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _peranController = TextEditingController();
  final TextEditingController _tahunBergabungController =
      TextEditingController();
  final TextEditingController _nomorTeleponController =
      TextEditingController();
  final TextEditingController _alamatController = TextEditingController();

  String _jenisKelamin = 'Laki-laki';
  String _fotoUrlAwal = '';
  String _fotoNamaFileAwal = '';

  File? _fotoBaruLokal;
  bool _hapusFotoLama = false;
  bool _isSaving = false;
  String _tahapProses = '';

  static const List<String> _pilihanPeranCepat = [
    'Pemandu Wisata',
    'Nakhoda Kapal',
    'Pelaku UMKM',
    'Penyedia Homestay',
    'Sewa Alat Snorkeling',
    'Fotografer Wisata',
    'Tim Konservasi',
    'Keamanan Pantai',
    'Anggota Umum',
  ];

  @override
  void initState() {
    super.initState();

    final data = widget.initialData;
    if (data != null) {
      _namaController.text = data['nama']?.toString() ?? '';
      _peranController.text = data['peran']?.toString() ?? '';
      _nomorTeleponController.text =
          data['nomorTelepon']?.toString() ?? '';
      _alamatController.text = data['alamat']?.toString() ?? '';
      _fotoUrlAwal = data['fotoUrl']?.toString() ?? '';
      _fotoNamaFileAwal = data['fotoNamaFile']?.toString() ?? '';

      final tahun = data['tahunBergabung'];
      if (tahun != null && tahun.toString() != '0') {
        _tahunBergabungController.text = tahun.toString();
      }

      final jk = data['jenisKelamin']?.toString() ?? '';
      if (jk == 'Perempuan' || jk == 'Laki-laki') {
        _jenisKelamin = jk;
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _peranController.dispose();
    _tahunBergabungController.dispose();
    _nomorTeleponController.dispose();
    _alamatController.dispose();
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

  // =====================================
  // PILIH FOTO ANGGOTA (GALERI / KAMERA)
  // =====================================

  Future<void> _tampilkanMenuFoto() async {
    final adaFotoSaatIni = _fotoBaruLokal != null ||
        (_fotoUrlAwal.isNotEmpty && !_hapusFotoLama);

    final pilihan = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Foto Anggota',
                  style: TextStyle(
                    color: _deepBlue,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _paleBlue,
                      borderRadius: BorderRadius.circular(10),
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
                  onTap: () => Navigator.pop(sheetContext, 'galeri'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _paleBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: _oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Ambil Foto dengan Kamera',
                    style: TextStyle(
                      color: _navyText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'kamera'),
                ),
                if (adaFotoSaatIni)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEEEE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.red.shade600,
                      ),
                    ),
                    title: Text(
                      'Hapus Foto',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => Navigator.pop(sheetContext, 'hapus'),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (pilihan == null || !mounted) return;

    if (pilihan == 'hapus') {
      setState(() {
        _fotoBaruLokal = null;
        _hapusFotoLama = true;
      });
      return;
    }

    try {
      final picked = await _imagePicker.pickImage(
        source: pilihan == 'kamera'
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );

      if (picked == null) return;

      final file = File(picked.path);
      if (await file.length() > 10 * 1024 * 1024) {
        _showMessage('Ukuran foto maksimal 10 MB.');
        return;
      }

      setState(() {
        _fotoBaruLokal = file;
        _hapusFotoLama = false;
      });
    } catch (e) {
      _showMessage('Gagal mengambil foto: $e');
    }
  }

  // =====================================
  // SIMPAN ATAU PERBARUI DATA ANGGOTA
  // =====================================

  Future<void> _simpanAnggota() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final ownerId = FirebaseAuth.instance.currentUser?.uid;

    if (ownerId == null) {
      _showMessage('Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }

    final teksTahun = _tahunBergabungController.text.trim();
    final int tahunBergabung =
        teksTahun.isEmpty ? 0 : (int.tryParse(teksTahun) ?? 0);

    setState(() {
      _isSaving = true;
      _tahapProses = _fotoBaruLokal != null
          ? 'Mengunggah foto ke XAMPP...'
          : 'Menyimpan data anggota...';
    });

    try {
      String? fotoUrlSimpan;
      String? fotoNamaFileSimpan;

      if (_fotoBaruLokal != null) {
        final hasilUpload = await _xamppService.unggahBerkas(
          file: _fotoBaruLokal!,
          folder: 'anggota',
          pokdarwisId: widget.pokdarwisId,
          oldFileName: _fotoNamaFileAwal,
        );
        fotoUrlSimpan = hasilUpload.fileUrl;
        fotoNamaFileSimpan = hasilUpload.fileName;

        if (mounted) {
          setState(() {
            _tahapProses = 'Menyimpan ke Firestore...';
          });
        }
      } else if (_hapusFotoLama) {
        if (_fotoNamaFileAwal.isNotEmpty) {
          await _xamppService.hapusBerkas(
            folder: 'anggota',
            fileName: _fotoNamaFileAwal,
          );
        }
        fotoUrlSimpan = '';
        fotoNamaFileSimpan = '';
      }

      if (widget.isEdit) {
        await _anggotaService.perbaruiAnggota(
          anggotaId: widget.anggotaId!,
          pokdarwisId: widget.pokdarwisId,
          ownerId: ownerId,
          nama: _namaController.text.trim(),
          peran: _peranController.text.trim(),
          jenisKelamin: _jenisKelamin,
          nomorTelepon: _nomorTeleponController.text.trim(),
          alamat: _alamatController.text.trim(),
          tahunBergabung: tahunBergabung,
          fotoUrl: fotoUrlSimpan,
          fotoNamaFile: fotoNamaFileSimpan,
        );
      } else {
        await _anggotaService.tambahAnggota(
          pokdarwisId: widget.pokdarwisId,
          ownerId: ownerId,
          nama: _namaController.text.trim(),
          peran: _peranController.text.trim(),
          jenisKelamin: _jenisKelamin,
          nomorTelepon: _nomorTeleponController.text.trim(),
          alamat: _alamatController.text.trim(),
          tahunBergabung: tahunBergabung,
          fotoUrl: fotoUrlSimpan ?? '',
          fotoNamaFile: fotoNamaFileSimpan ?? '',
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

  Widget _pilihanJenisKelamin({
    required String label,
    required IconData icon,
  }) {
    final bool dipilih = _jenisKelamin == label;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: _isSaving
            ? null
            : () {
                setState(() {
                  _jenisKelamin = label;
                });
              },
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 10,
          ),
          decoration: BoxDecoration(
            color: dipilih ? _oceanBlue : _paleBlue,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: dipilih
                  ? _oceanBlue
                  : _oceanBlue.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: dipilih ? Colors.white : _oceanBlue,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: dipilih ? Colors.white : _navyText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final judulHalaman =
        widget.isEdit ? 'Edit Anggota' : 'Tambah Anggota';
    final teksTombolSimpan = _isSaving
        ? (_tahapProses.isNotEmpty ? _tahapProses : 'Menyimpan Data...')
        : (widget.isEdit ? 'Simpan Perubahan' : 'Simpan Anggota');

    final fotoUrlTampil = _hapusFotoLama ? '' : _fotoUrlAwal;
    final adaFoto = _fotoBaruLokal != null || fotoUrlTampil.isNotEmpty;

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
              // KARTU UPLOAD FOTO ANGGOTA (XAMPP)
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
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        FotoAvatarXampp(
                          fotoUrl: fotoUrlTampil,
                          fileLokal: _fotoBaruLokal,
                          radius: 42,
                          onTap: _isSaving ? null : _tampilkanMenuFoto,
                        ),
                        Positioned(
                          right: -8,
                          bottom: -8,
                          child: Semantics(
                            button: true,
                            label: 'Ubah foto anggota',
                            child: InkResponse(
                              radius: 24,
                              onTap: _isSaving ? null : _tampilkanMenuFoto,
                              child: SizedBox(
                                width: 48,
                                height: 48,
                                child: Center(
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: _oceanBlue,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Foto Anggota',
                      style: TextStyle(
                        color: _navyText,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _fotoBaruLokal != null
                          ? 'Foto baru dipilih (akan diunggah ke XAMPP saat disimpan).'
                          : 'Format JPG, JPEG, atau PNG (disimpan ke server lokal XAMPP).',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _fotoBaruLokal != null
                            ? Colors.green.shade800
                            : _secondaryText,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : _tampilkanMenuFoto,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _deepBlue,
                        side: const BorderSide(color: _oceanBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add_a_photo_outlined,
                        size: 16,
                      ),
                      label: Text(
                        adaFoto ? 'Ubah / Hapus Foto' : 'Pilih Foto',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // KARTU FORM IDENTITAS & KONTAK ANGGOTA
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
                      'INFORMASI ANGGOTA',
                      style: TextStyle(
                        color: _deepBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 14),

                    _labelInput('Nama Lengkap', wajib: true),
                    TextFormField(
                      controller: _namaController,
                      enabled: !_isSaving,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: _dekorasiInput(
                        hint: 'Masukkan nama lengkap anggota',
                        icon: Icons.badge_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama anggota wajib diisi.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Peran / Bidang Usaha', wajib: true),
                    TextFormField(
                      controller: _peranController,
                      enabled: !_isSaving,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      onChanged: (_) => setState(() {}),
                      decoration: _dekorasiInput(
                        hint: 'Contoh: Pemandu Wisata, Nakhoda Kapal',
                        icon: Icons.sailing_outlined,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Peran atau bidang anggota wajib diisi.';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 9),

                    const Text(
                      'Pilihan cepat peran wisata bahari:',
                      style: TextStyle(
                        color: _secondaryText,
                        fontSize: 10.5,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _pilihanPeranCepat.map((peran) {
                        final bool aktif = _peranController.text
                                .trim()
                                .toLowerCase() ==
                            peran.toLowerCase();

                        return InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _isSaving
                              ? null
                              : () {
                                  setState(() {
                                    _peranController.text = peran;
                                  });
                                },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Center(
                              widthFactor: 1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: aktif ? _oceanBlue : _paleBlue,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  peran,
                                  style: TextStyle(
                                    color: aktif ? Colors.white : _deepBlue,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Jenis Kelamin', wajib: true),
                    Row(
                      children: [
                        _pilihanJenisKelamin(
                          label: 'Laki-laki',
                          icon: Icons.male_rounded,
                        ),
                        const SizedBox(width: 10),
                        _pilihanJenisKelamin(
                          label: 'Perempuan',
                          icon: Icons.female_rounded,
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Tahun Bergabung'),
                    TextFormField(
                      controller: _tahunBergabungController,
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
                          return 'Masukkan tahun bergabung yang valid (4 digit).';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Nomor Telepon / WhatsApp'),
                    TextFormField(
                      controller: _nomorTeleponController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9+\-\s]'),
                        ),
                      ],
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: _dekorasiInput(
                        hint: 'Contoh: 081234567890',
                        icon: Icons.phone_outlined,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _labelInput('Alamat'),
                    TextFormField(
                      controller: _alamatController,
                      enabled: !_isSaving,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(
                        color: _navyText,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Masukkan alamat tempat tinggal anggota',
                        hintStyle: const TextStyle(
                          color: _secondaryText,
                          fontSize: 12,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 42),
                          child: Icon(
                            Icons.location_on_outlined,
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

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _simpanAnggota,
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
