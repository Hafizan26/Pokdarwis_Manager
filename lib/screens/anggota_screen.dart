import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/anggota_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/foto_avatar_xampp.dart';
import 'detail_anggota_screen.dart';
import 'form_anggota_screen.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class AnggotaScreen extends StatefulWidget {
  final String pokdarwisId;

  const AnggotaScreen({
    super.key,
    required this.pokdarwisId,
  });

  @override
  State<AnggotaScreen> createState() => _AnggotaScreenState();
}

class _AnggotaScreenState extends State<AnggotaScreen> {
  final AnggotaService _anggotaService = AnggotaService();
  final TextEditingController _cariController = TextEditingController();

  List<Map<String, dynamic>> _daftarAnggota = [];

  bool _isLoading = true;
  bool _isMemprosesAksi = false;
  String? _errorMessage;
  String _filterStatus = 'semua'; // 'semua', 'aktif', 'nonaktif'
  String _kataKunci = '';

  String? get _ownerId => FirebaseAuth.instance.currentUser?.uid;

  List<Map<String, dynamic>> get _daftarTerfilter {
    return _daftarAnggota.where((item) {
      final status = (item['status'] ?? 'aktif').toString();
      if (_filterStatus == 'aktif' && status != 'aktif') {
        return false;
      }
      if (_filterStatus == 'nonaktif' && status != 'nonaktif') {
        return false;
      }

      if (_kataKunci.isNotEmpty) {
        final q = _kataKunci.toLowerCase();
        final nama = (item['nama'] ?? '').toString().toLowerCase();
        final peran = (item['peran'] ?? '').toString().toLowerCase();
        return nama.contains(q) || peran.contains(q);
      }

      return true;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _muatAnggota();
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  // =====================================
  // MEMUAT DATA ANGGOTA DARI FIRESTORE
  // =====================================

  Future<void> _muatAnggota() async {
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
      final data = await _anggotaService.ambilDaftarAnggota(
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      setState(() {
        _daftarAnggota = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar anggota.';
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
  // BUKA HALAMAN TAMBAH ANGGOTA
  // =====================================

  Future<void> _bukaTambahAnggota() async {
    if (_isMemprosesAksi) return;

    final berhasilSimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormAnggotaScreen(
          pokdarwisId: widget.pokdarwisId,
        ),
      ),
    );

    if (berhasilSimpan == true && mounted) {
      await _muatAnggota();
      _showMessage('Data anggota berhasil ditambahkan.');
    }
  }

  // =====================================
  // BUKA HALAMAN EDIT ANGGOTA DARI KARTU
  // =====================================

  Future<void> _bukaEditAnggota(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final anggotaId = data['id']?.toString() ?? '';
    if (anggotaId.isEmpty) {
      _showMessage('ID anggota tidak valid.');
      return;
    }

    final berhasilEdit = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormAnggotaScreen(
          pokdarwisId: widget.pokdarwisId,
          anggotaId: anggotaId,
          initialData: data,
        ),
      ),
    );

    if (berhasilEdit == true && mounted) {
      await _muatAnggota();
      _showMessage('Data anggota berhasil diperbarui.');
    }
  }

  // =====================================
  // BUKA HALAMAN DETAIL ANGGOTA
  // =====================================

  Future<void> _bukaDetailAnggota(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final anggotaId = data['id']?.toString() ?? '';

    if (anggotaId.isEmpty) {
      _showMessage('ID anggota tidak valid.');
      return;
    }

    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => DetailAnggotaScreen(
          pokdarwisId: widget.pokdarwisId,
          anggotaId: anggotaId,
          initialData: data,
        ),
      ),
    );

    if (!mounted || hasil == null) return;

    await _muatAnggota();

    if (hasil == 'dihapus') {
      _showMessage('Data anggota berhasil dihapus.');
    }
  }

  // =====================================
  // UBAH STATUS ANGGOTA DARI KARTU
  // =====================================

  Future<void> _konfirmasiUbahStatus(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    final anggotaId = data['id']?.toString() ?? '';

    if (ownerId == null || anggotaId.isEmpty) {
      _showMessage('Data pengguna atau anggota tidak valid.');
      return;
    }

    final nama = data['nama']?.toString().trim() ?? 'anggota ini';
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
            'Ubah Status Anggota',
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
      await _anggotaService.ubahStatusAnggota(
        anggotaId: anggotaId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
        status: statusBaru,
      );

      if (!mounted) return;

      await _muatAnggota();
      _showMessage('Status anggota berhasil diubah menjadi $labelStatusBaru.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mengubah status anggota: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isMemprosesAksi = false;
        });
      }
    }
  }

  // =====================================
  // HAPUS ANGGOTA DARI KARTU
  // =====================================

  Future<void> _konfirmasiHapusAnggota(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    final anggotaId = data['id']?.toString() ?? '';

    if (ownerId == null || anggotaId.isEmpty) {
      _showMessage('Data pengguna atau anggota tidak valid.');
      return;
    }

    final nama = data['nama']?.toString().trim() ?? 'anggota ini';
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
                  'Hapus Data Anggota',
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
            'Apakah Anda yakin ingin menghapus data anggota "$nama"? '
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
          folder: 'anggota',
          fileName: fotoNamaFile,
        );
      }

      await _anggotaService.hapusAnggota(
        anggotaId: anggotaId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      await _muatAnggota();
      _showMessage('Data anggota berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus data anggota: $e');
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
  // KARTU ANGGOTA
  // =====================================

  Widget _kartuAnggota(Map<String, dynamic> data) {
    final nama = data['nama']?.toString() ?? '';
    final peran = data['peran']?.toString() ?? '';
    final nomorTelepon = data['nomorTelepon']?.toString() ?? '';
    final fotoUrl = data['fotoUrl']?.toString() ?? '';
    final status = data['status']?.toString() ?? 'aktif';
    final tahunBergabung = (data['tahunBergabung'] ?? 0).toString();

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
          onTap: () => _bukaDetailAnggota(data),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(
              children: [
                // FOTO ANGGOTA
                FotoAvatarXampp(
                  fotoUrl: fotoUrl,
                  radius: 30,
                ),

                const SizedBox(width: 13),

                // INFORMASI ANGGOTA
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
                        peran.isEmpty ? 'Peran belum diisi' : peran,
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

                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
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
                          if (tahunBergabung != '0' &&
                              tahunBergabung.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _paleBlue,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Sejak $tahunBergabung',
                                style: const TextStyle(
                                  color: _deepBlue,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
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
                      _bukaDetailAnggota(data);
                    } else if (aksi == 'edit') {
                      _bukaEditAnggota(data);
                    } else if (aksi == 'status') {
                      _konfirmasiUbahStatus(data);
                    } else if (aksi == 'hapus') {
                      _konfirmasiHapusAnggota(data);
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
                            'Edit Anggota',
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
                            'Hapus Anggota',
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
                Icons.people_alt_outlined,
                color: _oceanBlue,
                size: 50,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Belum Ada Data Anggota',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navyText,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Data anggota Pokdarwis masih kosong. '
              'Tekan tombol "Tambah Anggota" di kanan bawah untuk mulai menambahkan anggota.',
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
              onPressed: _muatAnggota,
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
    final jumlahTotal = _daftarAnggota.length;
    final jumlahAktif = _daftarAnggota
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
          'Data Anggota',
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
                (_isLoading || _isMemprosesAksi) ? null : _muatAnggota,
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
        onRefresh: _muatAnggota,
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
                : _daftarAnggota.isEmpty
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
                          // HEADER RINGKASAN ANGGOTA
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
                                  Icons.people_alt_rounded,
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
                                        'Anggota Pokdarwis',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      const SizedBox(height: 4),

                                      Text(
                                        '$jumlahTotal anggota terdaftar '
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

                          const SizedBox(height: 14),

                          // KOLOM PENCARIAN ANGGOTA
                          TextField(
                            controller: _cariController,
                            onChanged: (nilai) {
                              setState(() {
                                _kataKunci = nilai.trim();
                              });
                            },
                            style: const TextStyle(
                              color: _navyText,
                              fontSize: 12.5,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari nama atau peran anggota...',
                              hintStyle: const TextStyle(
                                color: _secondaryText,
                                fontSize: 12,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: _oceanBlue,
                                size: 20,
                              ),
                              suffixIcon: _kataKunci.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _cariController.clear();
                                        setState(() {
                                          _kataKunci = '';
                                        });
                                      },
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: _secondaryText,
                                        size: 18,
                                      ),
                                    )
                                  : null,
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: _oceanBlue.withValues(alpha: 0.15),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: _oceanBlue.withValues(alpha: 0.15),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: _oceanBlue,
                                  width: 1.3,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),

                          const Text(
                            'DAFTAR ANGGOTA',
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

                          // DAFTAR ANGGOTA SESUAI FILTER & PENCARIAN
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
                                    Icons.search_off_rounded,
                                    color: _oceanBlue,
                                    size: 34,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _kataKunci.isNotEmpty
                                        ? 'Anggota dengan kata kunci "$_kataKunci" tidak ditemukan.'
                                        : (_filterStatus == 'aktif'
                                            ? 'Belum ada anggota berstatus Aktif.'
                                            : 'Belum ada anggota berstatus Nonaktif.'),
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
                              (data) => _kartuAnggota(data),
                            ),
                        ],
                      ),
      ),

      // TOMBOL TAMBAH
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isMemprosesAksi ? null : _bukaTambahAnggota,
        backgroundColor: _oceanBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Anggota'),
      ),
    );
  }
}
