
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'login_screen.dart';
import '../services/profil_pokdarwis_service.dart';
import '../services/anggota_service.dart';
import '../services/pengurus_service.dart';
import '../services/arsip_dokumen_service.dart';
import '../services/xampp_file_service.dart';
import 'pengurus_screen.dart';
import 'anggota_screen.dart';
import 'arsip_legalitas_screen.dart';
import '../widgets/foto_avatar_xampp.dart';
import '../widgets/pengaturan_xampp_dialog.dart';

const Color oceanBlue = Color(0xFF087EAB);
const Color deepBlue = Color(0xFF006591);
const Color paleBlue = Color(0xFFE8F4FF);
const Color pageBackground = Color(0xFFF4F9FF);
const Color navyText = Color(0xFF163B50);
const Color secondaryText = Color(0xFF66808D);

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final ProfilPokdarwisService _profilService =
      ProfilPokdarwisService();
  final AnggotaService _anggotaService = AnggotaService();
  final PengurusService _pengurusService = PengurusService();
  final ArsipDokumenService _arsipService = ArsipDokumenService();
  final XamppFileService _xamppService = XamppFileService.instance;
  final ImagePicker _imagePicker = ImagePicker();

  final TextEditingController _namaController =
      TextEditingController();

  bool _isLoading = false;
  bool _isMemuatProfil = true;

  String? _pokdarwisId;
  Map<String, dynamic> _dataProfil = {};
  int _jumlahPengurus = 0;
  int _jumlahAnggota = 0;
  int _jumlahBerkas = 0;

  User? get _user => _auth.currentUser;

  String get _namaPokdarwis =>
      _dataProfil['nama']?.toString().isNotEmpty == true
          ? _dataProfil['nama'].toString()
          : 'Nama Pokdarwis';

  @override
  void initState() {
    super.initState();
    _inisialisasiPokdarwis();
  }

  @override
  void dispose() {
    _namaController.dispose();
    super.dispose();
  }

  // =====================================
  // MEMUAT DATA POKDARWIS
  // =====================================

  Future<void> _inisialisasiPokdarwis() async {
    final user = _user;

    if (user == null) {
      if (mounted) {
        setState(() => _isMemuatProfil = false);
      }
      return;
    }

    try {
      final id = await _profilService
          .buatAtauAmbilPokdarwis(user);

      final data = await _profilService
          .ambilDataPokdarwis(id);

      if (!mounted) return;

      setState(() {
        _pokdarwisId = id;
        _dataProfil = data ?? {};
      });

      await _muatJumlahAnggota(id);
    } catch (e) {
      _showMessage(
        'Gagal memuat profil Pokdarwis. Periksa koneksi internet.',
      );
    } finally {
      if (mounted) {
        setState(() => _isMemuatProfil = false);
      }
    }
  }

  // =====================================
  // MEMPERBARUI DATA LOKAL
  // =====================================

  Future<void> _refreshProfil() async {
    final id = _pokdarwisId;

    if (id == null) return;

    try {
      final data =
          await _profilService.ambilDataPokdarwis(id);

      if (!mounted || data == null) return;

      setState(() {
        _dataProfil = data;
      });

      await _muatJumlahAnggota(id);
    } catch (e) {
      _showMessage('Gagal memperbarui data profil.');
    }
  }

  Future<void> _muatJumlahAnggota(String pokdarwisId) async {
    final user = _user;
    if (user == null) return;

    // Setiap statistik dimuat terpisah agar kegagalan satu koleksi
    // tidak menghalangi statistik lainnya.
    int? pengurus;
    int? anggota;
    int? berkas;

    try {
      pengurus = (await _pengurusService.ambilDaftarPengurus(
        pokdarwisId: pokdarwisId,
        ownerId: user.uid,
      ))
          .length;
    } catch (_) {}

    try {
      anggota = (await _anggotaService.ambilDaftarAnggota(
        pokdarwisId: pokdarwisId,
        ownerId: user.uid,
      ))
          .length;
    } catch (_) {}

    try {
      berkas = (await _arsipService.ambilDaftarArsip(
        pokdarwisId: pokdarwisId,
        ownerId: user.uid,
      ))
          .length;
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _jumlahPengurus = pengurus ?? _jumlahPengurus;
      _jumlahAnggota = anggota ?? _jumlahAnggota;
      _jumlahBerkas = berkas ?? _jumlahBerkas;
    });
  }

  // =====================================
  // PESAN
  // =====================================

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
  // UPLOAD / UBAH FOTO PROFIL POKDARWIS (XAMPP)
  // =====================================

  Future<void> _kelolaFotoProfil() async {
    final id = _pokdarwisId;
    if (id == null) {
      _showMessage('Data Pokdarwis belum tersedia.');
      return;
    }

    final fotoUrlSaatIni =
        _dataProfil['fotoUrl']?.toString().trim() ?? '';
    final fotoNamaLama =
        _dataProfil['fotoNamaFile']?.toString().trim() ?? '';
    final sudahAdaFoto = fotoUrlSaatIni.isNotEmpty;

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
                  'Foto / Logo Profil Pokdarwis',
                  style: TextStyle(
                    color: deepBlue,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                if (sudahAdaFoto)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: paleBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.zoom_in_rounded,
                        color: oceanBlue,
                      ),
                    ),
                    title: const Text(
                      'Lihat Foto Penuh',
                      style: TextStyle(
                        color: navyText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () => Navigator.pop(sheetContext, 'lihat'),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: paleBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Pilih dari Galeri Foto',
                    style: TextStyle(
                      color: navyText,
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
                      color: paleBlue,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: oceanBlue,
                    ),
                  ),
                  title: const Text(
                    'Ambil Foto dengan Kamera',
                    style: TextStyle(
                      color: navyText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'kamera'),
                ),
                if (sudahAdaFoto)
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
                      'Hapus Foto Profil',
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

    if (pilihan == 'lihat') {
      bukaFotoPenuhXampp(
        context,
        fotoUrl: fotoUrlSaatIni,
        judul: _namaPokdarwis,
      );
      return;
    }

    if (pilihan == 'hapus') {
      setState(() => _isLoading = true);
      try {
        if (fotoNamaLama.isNotEmpty) {
          await _xamppService.hapusBerkas(
            folder: 'profil',
            fileName: fotoNamaLama,
          );
        }

        await _firestore.collection('pokdarwis').doc(id).update({
          'fotoUrl': '',
          'fotoNamaFile': '',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        await _refreshProfil();
        _showMessage('Foto profil berhasil dihapus.');
      } catch (e) {
        _showMessage('Gagal menghapus foto profil: $e');
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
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

      if (picked == null || !mounted) return;

      final file = File(picked.path);
      if (await file.length() > 10 * 1024 * 1024) {
        _showMessage('Ukuran foto maksimal 10 MB.');
        return;
      }

      setState(() => _isLoading = true);

      final hasilUpload = await _xamppService.unggahBerkas(
        file: file,
        folder: 'profil',
        pokdarwisId: id,
        oldFileName: fotoNamaLama,
      );

      await _firestore.collection('pokdarwis').doc(id).update({
        'fotoUrl': hasilUpload.fileUrl,
        'fotoNamaFile': hasilUpload.fileName,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _refreshProfil();
      _showMessage('Foto profil Pokdarwis berhasil diperbarui.');
    } catch (e) {
      final pesanBersih =
          e.toString().replaceFirst('Exception: ', '');
      _showMessage(pesanBersih);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _kotakFotoProfil() {
    final fotoUrl = _dataProfil['fotoUrl']?.toString().trim() ?? '';
    final resolved = _xamppService.resolveUrl(fotoUrl);

    return GestureDetector(
      onTap: (_isLoading || _isMemuatProfil) ? null : _kelolaFotoProfil,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 65,
            width: 65,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: Colors.white54,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: resolved.isNotEmpty
                ? Image.network(
                    resolved,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.groups_rounded,
                      color: Colors.white,
                      size: 35,
                    ),
                  )
                : const Icon(
                    Icons.groups_rounded,
                    color: Colors.white,
                    size: 35,
                  ),
          ),
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: deepBlue,
                size: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================
  // EDIT NAMA POKDARWIS
  // =====================================

  Future<void> _editNama() async {
    final user = _user;
    final id = _pokdarwisId;

    if (user == null || id == null) {
      _showMessage('Data Pokdarwis belum tersedia.');
      return;
    }

    _namaController.text =
        _dataProfil['nama']?.toString() ?? '';

    final hasil = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Ubah Nama Pokdarwis',
            style: TextStyle(
              color: deepBlue,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          content: TextField(
            controller: _namaController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Masukkan nama Pokdarwis',
              filled: true,
              fillColor: paleBlue,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: deepBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  _namaController.text.trim(),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (hasil == null) return;

    if (hasil.isEmpty) {
      _showMessage('Nama Pokdarwis tidak boleh kosong.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _profilService.perbaruiNamaPokdarwis(
        pokdarwisId: id,
        uid: user.uid,
        nama: hasil,
      );

      await user.updateDisplayName(hasil);

      if (!mounted) return;

      setState(() {
        _dataProfil['nama'] = hasil;
      });

      _showMessage('Nama Pokdarwis berhasil diperbarui.');
    } catch (e) {
      _showMessage('Gagal memperbarui nama Pokdarwis: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // =====================================
  // EDIT INFORMASI USAHA
  // =====================================

  Future<void> _editInformasiUsaha() async {
    final id = _pokdarwisId;

    if (id == null) {
      _showMessage('Data Pokdarwis belum tersedia.');
      return;
    }

    final alamatController = TextEditingController(
      text: _dataProfil['alamat']?.toString() ?? '',
    );
    final kelurahanController = TextEditingController(
      text: _dataProfil['kelurahan']?.toString() ?? '',
    );
    final kecamatanController = TextEditingController(
      text: _dataProfil['kecamatan']?.toString() ?? '',
    );
    final kotaController = TextEditingController(
      text: _dataProfil['kota']?.toString() ?? '',
    );
    final provinsiController = TextEditingController(
      text: _dataProfil['provinsi']?.toString() ?? '',
    );

    // Controller Kode Pos
    final kodePosController = TextEditingController(
      text: _dataProfil['kodePos']?.toString() ?? '',
    );

    final teleponController = TextEditingController(
      text: _dataProfil['nomorTelepon']?.toString() ?? '',
    );
    final emailController = TextEditingController(
      text: _dataProfil['email']?.toString() ?? '',
    );
    final tahunController = TextEditingController(
      text: (_dataProfil['tahunBerdiri'] ?? '').toString(),
    );
    final deskripsiController = TextEditingController(
      text: _dataProfil['deskripsi']?.toString() ?? '',
    );

    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Informasi Usaha',
            style: TextStyle(
              color: deepBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _inputDialog(
                    'Deskripsi Pokdarwis',
                    deskripsiController,
                    maxLines: 3,
                  ),
                  _inputDialog('Alamat', alamatController),
                  _inputDialog('Kelurahan', kelurahanController),
                  _inputDialog('Kecamatan', kecamatanController),
                  _inputDialog('Kota / Kabupaten', kotaController),
                  _inputDialog('Provinsi', provinsiController),

                  // Input Kode Pos
                  _inputDialog(
                    'Kode Pos',
                    kodePosController,
                    keyboardType: TextInputType.number,
                  ),

                  _inputDialog('Nomor Telepon', teleponController),
                  _inputDialog('Email', emailController),
                  _inputDialog(
                    'Tahun Berdiri',
                    tahunController,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: deepBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (hasil != true) {
      alamatController.dispose();
      kelurahanController.dispose();
      kecamatanController.dispose();
      kotaController.dispose();
      provinsiController.dispose();
      kodePosController.dispose();
      teleponController.dispose();
      emailController.dispose();
      tahunController.dispose();
      deskripsiController.dispose();
      return;
    }

    setState(() => _isLoading = true);

    try {
      final tahun = int.tryParse(tahunController.text.trim());

      await _firestore
          .collection('pokdarwis')
          .doc(id)
          .update({
        'deskripsi': deskripsiController.text.trim(),
        'alamat': alamatController.text.trim(),
        'kelurahan': kelurahanController.text.trim(),
        'kecamatan': kecamatanController.text.trim(),
        'kota': kotaController.text.trim(),
        'provinsi': provinsiController.text.trim(),

        // Simpan Kode Pos ke Firestore
        'kodePos': kodePosController.text.trim(),

        'nomorTelepon': teleponController.text.trim(),
        'email': emailController.text.trim(),
        'tahunBerdiri': tahun ?? 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _refreshProfil();

      _showMessage('Informasi usaha berhasil diperbarui.');
    } catch (e) {
      _showMessage('Gagal menyimpan informasi usaha: $e');
    } finally {
      alamatController.dispose();
      kelurahanController.dispose();
      kecamatanController.dispose();
      kotaController.dispose();
      provinsiController.dispose();
      kodePosController.dispose();
      teleponController.dispose();
      emailController.dispose();
      tahunController.dispose();
      deskripsiController.dispose();

      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _inputDialog(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: paleBlue,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // =====================================
  // RESET PASSWORD
  // =====================================

  Future<void> _resetPassword() async {
    final email = _user?.email;

    if (email == null || email.isEmpty) {
      _showMessage('Email akun tidak ditemukan.');
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Ubah Kata Sandi',
            style: TextStyle(
              color: deepBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Kami akan mengirimkan tautan untuk mengatur ulang kata sandi ke:\n\n$email',
            style: const TextStyle(
              fontSize: 13,
              color: navyText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: deepBlue,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Kirim'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true) return;

    try {
      await _auth.sendPasswordResetEmail(email: email);
      _showMessage(
        'Tautan pengaturan ulang kata sandi telah dikirim.',
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(
        e.message ?? 'Gagal mengirim email pengaturan ulang.',
      );
    } catch (e) {
      _showMessage('Terjadi kesalahan. Silakan coba kembali.');
    }
  }

  // =====================================
  // LOGOUT
  // =====================================

  Future<void> _logout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Keluar dari Akun?',
            style: TextStyle(
              color: deepBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Apakah kamu yakin ingin keluar dari aplikasi?',
            style: TextStyle(
              fontSize: 13,
              color: navyText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true) return;

    try {
      await _auth.signOut();

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      _showMessage('Gagal keluar dari akun.');
    }
  }

  // =====================================
  // WIDGET KOMPONEN
  // =====================================

  Widget _judulBagian(String judul) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 24,
        bottom: 12,
      ),
      child: Text(
        judul,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: deepBlue,
        ),
      ),
    );
  }

  Widget _kartuStatistik({
    required IconData icon,
    required String angka,
    required String judul,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 5,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: oceanBlue,
              size: 23,
            ),
            const SizedBox(height: 8),
            Text(
              angka,
              style: const TextStyle(
                color: navyText,
                fontWeight: FontWeight.bold,
                fontSize: 19,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              judul,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: secondaryText,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemInformasi({
    required IconData icon,
    required String judul,
    required String nilai,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: oceanBlue,
            size: 19,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    color: secondaryText,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  nilai.isEmpty ? 'Belum diisi' : nilai,
                  style: const TextStyle(
                    color: navyText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuMenu({
    required IconData icon,
    required String judul,
    required String deskripsi,
    required VoidCallback onTap,
    Color warna = oceanBlue,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: paleBlue,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(
            icon,
            color: warna,
            size: 22,
          ),
        ),
        title: Text(
          judul,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: navyText,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            deskripsi,
            style: const TextStyle(
              fontSize: 10,
              color: secondaryText,
            ),
          ),
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: secondaryText,
        ),
      ),
    );
  }

  // =====================================
  // BUILD
  // =====================================

  @override
  Widget build(BuildContext context) {
    final user = _user;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text('Pengguna belum login.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Profil Pokdarwis',
          style: TextStyle(
            color: deepBlue,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: deepBlue,
        ),
        actions: [
          IconButton(
            onPressed: _isMemuatProfil
                ? null
                : _refreshProfil,
            icon: const Icon(
              Icons.refresh_rounded,
              color: deepBlue,
            ),
            tooltip: 'Muat ulang profil',
          ),
        ],
      ),

      body: Stack(
        children: [
          RefreshIndicator(
            color: oceanBlue,
            onRefresh: _refreshProfil,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                18,
                10,
                18,
                35,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // =====================================
                  // KARTU PROFIL USAHA
                  // =====================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF006B94),
                          Color(0xFF36A8E4),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: [
                        BoxShadow(
                          color: oceanBlue.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'PROFIL USAHA',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                _dataProfil['statusLegalitas'] ==
                                        'terverifikasi'
                                    ? 'Terverifikasi'
                                    : 'Belum lengkap',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 19),

                        Row(
                          children: [
                            _kotakFotoProfil(),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _namaPokdarwis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _dataProfil['alamat']?.toString()
                                                .isNotEmpty ==
                                            true
                                        ? _dataProfil['alamat'].toString()
                                        : 'Alamat belum dilengkapi',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _isLoading ||
                                      _isMemuatProfil
                                  ? null
                                  : _editNama,
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        Container(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),

                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: _infoHeader(
                                'TAHUN BERDIRI',
                                (_dataProfil['tahunBerdiri'] ?? 0)
                                    .toString() ==
                                    '0'
                                    ? 'Belum diisi'
                                    : _dataProfil['tahunBerdiri']
                                        .toString(),
                              ),
                            ),
                            Expanded(
                              child: _infoHeader(
                                'NOMOR SK',
                                _dataProfil['nomorSK']?.toString()
                                        .isNotEmpty ==
                                    true
                                    ? _dataProfil['nomorSK'].toString()
                                    : 'Belum diisi',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // =====================================
                  // STATISTIK
                  // =====================================

                  _judulBagian('STATISTIK POKDARWIS'),

                  Row(
                    children: [
                      _kartuStatistik(
                        icon: Icons.account_tree_outlined,
                        angka: '$_jumlahPengurus',
                        judul: 'Pengurus',
                      ),
                      const SizedBox(width: 10),
                      _kartuStatistik(
                        icon: Icons.people_alt_outlined,
                        angka: '$_jumlahAnggota',
                        judul: 'Anggota',
                      ),
                      const SizedBox(width: 10),
                      _kartuStatistik(
                        icon: Icons.folder_copy_outlined,
                        angka: '$_jumlahBerkas',
                        judul: 'Berkas',
                      ),
                    ],
                  ),

                  // =====================================
                  // INFORMASI USAHA
                  // =====================================

                  _judulBagian('INFORMASI USAHA'),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        _itemInformasi(
                          icon: Icons.location_on_outlined,
                          judul: 'Alamat Lengkap',
                          nilai: [
                            _dataProfil['alamat'],
                            _dataProfil['kelurahan'],
                            _dataProfil['kecamatan'],
                            _dataProfil['kota'],
                            _dataProfil['provinsi'],
                          ]
                              .where((e) =>
                                  e != null &&
                                  e.toString().trim().isNotEmpty)
                              .join(', '),
                        ),
                        _itemInformasi(
                          icon: Icons.markunread_mailbox_outlined,
                          judul: 'Kode Pos',
                          nilai: _dataProfil['kodePos']?.toString() ?? '',
                        ),
                        _itemInformasi(
                          icon: Icons.phone_outlined,
                          judul: 'Nomor Telepon',
                          nilai: _dataProfil['nomorTelepon']
                                  ?.toString() ??
                              '',
                        ),
                        _itemInformasi(
                          icon: Icons.email_outlined,
                          judul: 'Email Usaha',
                          nilai: _dataProfil['email']?.toString() ?? '',
                        ),
                        _itemInformasi(
                          icon: Icons.info_outline,
                          judul: 'Deskripsi',
                          nilai: _dataProfil['deskripsi']?.toString() ??
                              '',
                        ),
                        const SizedBox(height: 5),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _isLoading ||
                                    _isMemuatProfil
                                ? null
                                : _editInformasiUsaha,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Ubah Informasi Usaha'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: deepBlue,
                              side: const BorderSide(
                                color: oceanBlue,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // =====================================
                  // STRUKTUR ORGANISASI
                  // =====================================

                  _judulBagian('STRUKTUR ORGANISASI'),

                  _kartuMenu(
                    icon: Icons.account_tree_outlined,
                    judul: 'Pengurus Pokdarwis',
                    deskripsi:
                        'Kelola ketua, sekretaris, bendahara, dan pengurus lainnya.',
                    onTap: () async {
                      if (_pokdarwisId == null || _user == null) {
                        _showMessage('Data Pokdarwis belum tersedia.');
                        return;
                      }

                      final id = _pokdarwisId!;

                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PengurusScreen(
                            pokdarwisId: id,
                          ),
                        ),
                      );

                      if (mounted) {
                        await _muatJumlahAnggota(id);
                      }
                    },
                  ),

                  _kartuMenu(
                    icon: Icons.groups_outlined,
                    judul: 'Data Anggota',
                    deskripsi:
                        'Lihat dan kelola daftar anggota Pokdarwis.',
                    onTap: () async {
                      if (_pokdarwisId == null || _user == null) {
                        _showMessage('Data Pokdarwis belum tersedia.');
                        return;
                      }

                      final id = _pokdarwisId!;

                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AnggotaScreen(
                            pokdarwisId: id,
                          ),
                        ),
                      );

                      if (mounted) {
                        await _muatJumlahAnggota(id);
                      }
                    },
                  ),

                  // =====================================
                  // ARSIP DAN LEGALITAS
                  // =====================================

                  _judulBagian('ARSIP & LEGALITAS'),

                  _kartuMenu(
                    icon: Icons.folder_special_outlined,
                    judul: 'Arsip & Legalitas Dokumen',
                    deskripsi:
                        'Kelola SK Pembentukan, AD-ART, sertifikat, dan arsip dokumen di satu tempat.',
                    onTap: () async {
                      if (_pokdarwisId == null || _user == null) {
                        _showMessage('Data Pokdarwis belum tersedia.');
                        return;
                      }

                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ArsipLegalitasScreen(
                            pokdarwisId: _pokdarwisId!,
                          ),
                        ),
                      );

                      if (mounted) {
                        await _refreshProfil();
                      }
                    },
                  ),

                  // =====================================
                  // PENGATURAN AKUN
                  // =====================================

                  _judulBagian('PENGATURAN AKUN'),

                  _kartuMenu(
                    icon: Icons.dns_outlined,
                    judul: 'Server Penyimpanan XAMPP',
                    deskripsi:
                        'Atur alamat IP laptop dan tes koneksi server berkas lokal.',
                    onTap: () async {
                      final diubah =
                          await tampilkanDialogPengaturanXampp(context);
                      if (diubah == true && mounted) {
                        setState(() {});
                        _showMessage(
                          'Alamat server XAMPP berhasil disimpan.',
                        );
                      }
                    },
                  ),

                  _kartuMenu(
                    icon: Icons.lock_outline_rounded,
                    judul: 'Ubah Kata Sandi',
                    deskripsi: 'Atur ulang kata sandi akun.',
                    onTap: _resetPassword,
                  ),

                  _kartuMenu(
                    icon: Icons.logout_rounded,
                    judul: 'Keluar dari Akun',
                    deskripsi: 'Keluar dari akun Pokdarwis Manager.',
                    warna: Colors.red,
                    onTap: _logout,
                  ),

                  const SizedBox(height: 20),

                  const Center(
                    child: Text(
                      'Pokdarwis Manager',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  const Center(
                    child: Text(
                      'Kelola Usaha Wisata Bahari',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading || _isMemuatProfil)
            Container(
              color: Colors.black.withValues(alpha: 0.08),
              child: const Center(
                child: CircularProgressIndicator(
                  color: oceanBlue,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =====================================
  // INFORMASI DI HEADER
  // =====================================

  Widget _infoHeader(String judul, String nilai) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          nilai,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}