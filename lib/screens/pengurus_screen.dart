import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/pengurus_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/foto_avatar_xampp.dart';
import 'detail_pengurus_screen.dart';
import 'form_pengurus_screen.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class PengurusScreen extends StatefulWidget {
  final String pokdarwisId;

  const PengurusScreen({
    super.key,
    required this.pokdarwisId,
  });

  @override
  State<PengurusScreen> createState() => _PengurusScreenState();
}

class _PengurusScreenState extends State<PengurusScreen> {
  final PengurusService _pengurusService = PengurusService();

  List<Map<String, dynamic>> _daftarPengurus = [];

  bool _isLoading = true;
  bool _isMemprosesAksi = false;
  String? _errorMessage;
  String _filterStatus = 'semua'; // 'semua', 'aktif', 'nonaktif'

  String? get _ownerId => FirebaseAuth.instance.currentUser?.uid;

  List<Map<String, dynamic>> get _daftarTerfilter {
    if (_filterStatus == 'aktif') {
      return _daftarPengurus
          .where((item) => (item['status'] ?? 'aktif') == 'aktif')
          .toList();
    }
    if (_filterStatus == 'nonaktif') {
      return _daftarPengurus
          .where((item) => (item['status'] ?? 'aktif') == 'nonaktif')
          .toList();
    }
    return _daftarPengurus;
  }

  @override
  void initState() {
    super.initState();
    _muatPengurus();
  }

  // =====================================
  // MEMUAT DATA PENGURUS
  // =====================================

  Future<void> _muatPengurus() async {
    final ownerId = _ownerId;

    if (ownerId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Pengguna belum login.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _pengurusService.ambilDaftarPengurus(
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      setState(() {
        _daftarPengurus = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar pengurus.';
      });
    }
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
  // BUKA HALAMAN TAMBAH PENGURUS
  // =====================================

  Future<void> _bukaTambahPengurus() async {
    if (_isMemprosesAksi) return;

    final berhasilSimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormPengurusScreen(
          pokdarwisId: widget.pokdarwisId,
        ),
      ),
    );

    if (berhasilSimpan == true && mounted) {
      await _muatPengurus();
      _showMessage('Data pengurus berhasil ditambahkan.');
    }
  }

  // =====================================
  // BUKA HALAMAN EDIT PENGURUS DARI KARTU
  // =====================================

  Future<void> _bukaEditPengurus(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final pengurusId = data['id']?.toString() ?? '';
    if (pengurusId.isEmpty) {
      _showMessage('ID pengurus tidak valid.');
      return;
    }

    final berhasilEdit = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormPengurusScreen(
          pokdarwisId: widget.pokdarwisId,
          pengurusId: pengurusId,
          initialData: data,
        ),
      ),
    );

    if (berhasilEdit == true && mounted) {
      await _muatPengurus();
      _showMessage('Data pengurus berhasil diperbarui.');
    }
  }

  // =====================================
  // BUKA HALAMAN DETAIL PENGURUS
  // =====================================

  Future<void> _bukaDetailPengurus(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final pengurusId = data['id']?.toString() ?? '';

    if (pengurusId.isEmpty) {
      _showMessage('ID pengurus tidak valid.');
      return;
    }

    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => DetailPengurusScreen(
          pokdarwisId: widget.pokdarwisId,
          pengurusId: pengurusId,
          initialData: data,
        ),
      ),
    );

    if (!mounted || hasil == null) return;

    await _muatPengurus();

    if (hasil == 'dihapus') {
      _showMessage('Data pengurus berhasil dihapus.');
    }
  }

  // =====================================
  // UBAH STATUS PENGURUS DARI KARTU
  // =====================================

  Future<void> _konfirmasiUbahStatus(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    final pengurusId = data['id']?.toString() ?? '';

    if (ownerId == null || pengurusId.isEmpty) {
      _showMessage('Data pengguna atau pengurus tidak valid.');
      return;
    }

    final nama = data['nama']?.toString().trim() ?? 'pengurus ini';
    final isAktif = (data['status']?.toString() ?? 'aktif') == 'aktif';
    final statusBaru = isAktif ? 'nonaktif' : 'aktif';
    final labelStatusBaru = isAktif ? 'Nonaktif' : 'Aktif';

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Ubah Status Pengurus',
            style: TextStyle(
              color: _deepBlue,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin mengubah status "$nama" menjadi $labelStatusBaru?',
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
                backgroundColor: _deepBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text('Ya, Jadikan $labelStatusBaru'),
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
      await _pengurusService.ubahStatusPengurus(
        pengurusId: pengurusId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
        status: statusBaru,
      );

      if (!mounted) return;

      await _muatPengurus();
      _showMessage('Status pengurus berhasil diubah menjadi $labelStatusBaru.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mengubah status pengurus: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isMemprosesAksi = false;
        });
      }
    }
  }

  // =====================================
  // HAPUS PENGURUS DARI KARTU
  // =====================================

  Future<void> _konfirmasiHapusPengurus(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    final pengurusId = data['id']?.toString() ?? '';

    if (ownerId == null || pengurusId.isEmpty) {
      _showMessage('Data pengguna atau pengurus tidak valid.');
      return;
    }

    final nama = data['nama']?.toString().trim() ?? 'pengurus ini';
    final fotoNamaFile =
        data['fotoNamaFile']?.toString().trim() ?? '';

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
                  'Hapus Data Pengurus',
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
            'Apakah Anda yakin ingin menghapus data pengurus "$nama"? '
            'Data yang dihapus tidak dapat dikembalikan.',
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
      if (fotoNamaFile.isNotEmpty) {
        await XamppFileService.instance.hapusBerkas(
          folder: 'pengurus',
          fileName: fotoNamaFile,
        );
      }

      await _pengurusService.hapusPengurus(
        pengurusId: pengurusId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      await _muatPengurus();
      _showMessage('Data pengurus berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus data pengurus: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isMemprosesAksi = false;
        });
      }
    }
  }

  // =====================================
  // CHIP FILTER STATUS
  // =====================================

  Widget _chipFilter({
    required String nilai,
    required String label,
  }) {
    final bool dipilih = _filterStatus == nilai;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        setState(() {
          _filterStatus = nilai;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: dipilih ? _oceanBlue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: dipilih
                ? _oceanBlue
                : _oceanBlue.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: dipilih ? Colors.white : _navyText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  // =====================================
  // KARTU PENGURUS
  // =====================================

  Widget _kartuPengurus(Map<String, dynamic> data) {
    final nama = data['nama']?.toString() ?? '';
    final jabatan = data['jabatan']?.toString() ?? '';
    final nomorTelepon = data['nomorTelepon']?.toString() ?? '';
    final fotoUrl = data['fotoUrl']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'aktif';

    final isAktif = status == 'aktif';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _bukaDetailPengurus(data),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(
              children: [
                // FOTO PENGURUS
                FotoAvatarXampp(
                  fotoUrl: fotoUrl,
                  radius: 30,
                ),

                const SizedBox(width: 13),

                // INFORMASI PENGURUS
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama.isEmpty ? 'Nama belum diisi' : nama,
                        style: const TextStyle(
                          color: _navyText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        jabatan.isEmpty ? 'Jabatan belum diisi' : jabatan,
                        style: const TextStyle(
                          color: _oceanBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),

                      if (nomorTelepon.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 13,
                              color: _secondaryText,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                nomorTelepon,
                                style: const TextStyle(
                                  color: _secondaryText,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 7),

                      // STATUS PENGURUS
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isAktif
                              ? const Color(0xFFE7F7ED)
                              : const Color(0xFFFFEEEE),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isAktif ? 'Aktif' : 'Nonaktif',
                          style: TextStyle(
                            color: isAktif
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // MENU AKSI CEPAT (DETAIL, EDIT, STATUS, HAPUS)
                PopupMenuButton<String>(
                  enabled: !_isMemprosesAksi,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: _secondaryText,
                    size: 21,
                  ),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onSelected: (aksi) {
                    if (aksi == 'detail') {
                      _bukaDetailPengurus(data);
                    } else if (aksi == 'edit') {
                      _bukaEditPengurus(data);
                    } else if (aksi == 'status') {
                      _konfirmasiUbahStatus(data);
                    } else if (aksi == 'hapus') {
                      _konfirmasiHapusPengurus(data);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'detail',
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: _oceanBlue,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Lihat Detail',
                            style: TextStyle(
                              color: _navyText,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: _deepBlue,
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Edit Pengurus',
                            style: TextStyle(
                              color: _navyText,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'status',
                      child: Row(
                        children: [
                          Icon(
                            isAktif
                                ? Icons.pause_circle_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: isAktif
                                ? Colors.orange.shade700
                                : Colors.green.shade700,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isAktif ? 'Nonaktifkan' : 'Aktifkan',
                            style: const TextStyle(
                              color: _navyText,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'hapus',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Colors.red.shade600,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Hapus Pengurus',
                            style: TextStyle(
                              color: Colors.red.shade700,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================================
  // TAMPILAN KETIKA DATA KOSONG
  // =====================================

  Widget _tampilanKosong() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 30,
          vertical: 40,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                color: _paleBlue,
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.groups_outlined,
                color: _oceanBlue,
                size: 50,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Belum Ada Data Pengurus',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navyText,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Data pengurus Pokdarwis masih kosong. '
              'Tekan tombol "Tambah Pengurus" di kanan bawah untuk mulai menambahkan pengurus.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _secondaryText,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================
  // TAMPILAN ERROR
  // =====================================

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
              onPressed: _muatPengurus,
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

  // =====================================
  // BUILD
  // =====================================

  @override
  Widget build(BuildContext context) {
    final jumlahTotal = _daftarPengurus.length;
    final jumlahAktif = _daftarPengurus
        .where((item) => (item['status'] ?? 'aktif') == 'aktif')
        .length;
    final jumlahNonaktif = jumlahTotal - jumlahAktif;
    final dataTampil = _daftarTerfilter;

    return Scaffold(
      backgroundColor: _pageBackground,

      appBar: AppBar(
        backgroundColor: _pageBackground,
        elevation: 0,
        centerTitle: true,

        title: const Text(
          'Pengurus Pokdarwis',
          style: TextStyle(
            color: _deepBlue,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),

        iconTheme: const IconThemeData(
          color: _deepBlue,
        ),

        actions: [
          IconButton(
            onPressed:
                (_isLoading || _isMemprosesAksi) ? null : _muatPengurus,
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
        onRefresh: _muatPengurus,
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
            : _errorMessage != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: 350,
                        child: _tampilanError(),
                      ),
                    ],
                  )
                : _daftarPengurus.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: 450,
                            child: _tampilanKosong(),
                          ),
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          18,
                          12,
                          18,
                          85,
                        ),
                        children: [
                          // HEADER RINGKASAN PENGURUS
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF006B94),
                                  Color(0xFF36A8E4),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.groups_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Data Pengurus',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      const SizedBox(height: 4),

                                      Text(
                                        '$jumlahTotal pengurus terdaftar '
                                        '($jumlahAktif aktif • $jumlahNonaktif nonaktif)',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 18),

                          const Text(
                            'DAFTAR PENGURUS',
                            style: TextStyle(
                              color: _deepBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),

                          const SizedBox(height: 10),

                          // FILTER STATUS
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _chipFilter(
                                nilai: 'semua',
                                label: 'Semua ($jumlahTotal)',
                              ),
                              _chipFilter(
                                nilai: 'aktif',
                                label: 'Aktif ($jumlahAktif)',
                              ),
                              _chipFilter(
                                nilai: 'nonaktif',
                                label: 'Nonaktif ($jumlahNonaktif)',
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // DAFTAR PENGURUS SESUAI FILTER
                          if (dataTampil.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 32,
                                horizontal: 18,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.filter_list_off_rounded,
                                    color: _oceanBlue,
                                    size: 34,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _filterStatus == 'aktif'
                                        ? 'Belum ada pengurus berstatus Aktif.'
                                        : 'Belum ada pengurus berstatus Nonaktif.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: _secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...dataTampil.map(
                              (data) => _kartuPengurus(data),
                            ),
                        ],
                      ),
      ),

      // TOMBOL TAMBAH
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isMemprosesAksi ? null : _bukaTambahPengurus,
        backgroundColor: _oceanBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Pengurus'),
      ),
    );
  }
}
