import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/anggota_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/foto_avatar_xampp.dart';
import 'form_anggota_screen.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class DetailAnggotaScreen extends StatefulWidget {
  final String pokdarwisId;
  final String anggotaId;
  final Map<String, dynamic>? initialData;

  const DetailAnggotaScreen({
    super.key,
    required this.pokdarwisId,
    required this.anggotaId,
    this.initialData,
  });

  @override
  State<DetailAnggotaScreen> createState() => _DetailAnggotaScreenState();
}

class _DetailAnggotaScreenState extends State<DetailAnggotaScreen> {
  final AnggotaService _anggotaService = AnggotaService();

  Map<String, dynamic>? _dataAnggota;
  bool _isLoading = false;
  bool _isMemprosesAksi = false;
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
      _dataAnggota = Map<String, dynamic>.from(widget.initialData!);
    }

    _muatDetailAnggota(
      tampilkanLoading: _dataAnggota == null,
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
    if (_isMemprosesAksi) return;

    final hasil = hasilKhusus ?? (_adaPerubahan ? 'diperbarui' : null);
    Navigator.pop(context, hasil);
  }

  // =====================================
  // MUAT DETAIL ANGGOTA DARI FIRESTORE
  // =====================================

  Future<void> _muatDetailAnggota({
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
      final hasil = await _anggotaService.ambilAnggotaById(
        anggotaId: widget.anggotaId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      if (hasil == null) {
        setState(() {
          _dataAnggota = null;
          _isLoading = false;
          _errorMessage = 'Data anggota tidak ditemukan.';
        });
        return;
      }

      setState(() {
        _dataAnggota = hasil;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        if (_dataAnggota == null) {
          _errorMessage = 'Gagal memuat detail anggota.';
        }
      });

      if (_dataAnggota != null) {
        _showMessage('Gagal menyegarkan data anggota.');
      }
    }
  }

  // =====================================
  // BUKA HALAMAN EDIT ANGGOTA
  // =====================================

  Future<void> _bukaEditAnggota() async {
    final dataSaatIni = _dataAnggota;
    if (dataSaatIni == null || _isMemprosesAksi) return;

    final berhasilEdit = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormAnggotaScreen(
          pokdarwisId: widget.pokdarwisId,
          anggotaId: widget.anggotaId,
          initialData: dataSaatIni,
        ),
      ),
    );

    if (berhasilEdit == true && mounted) {
      _adaPerubahan = true;
      await _muatDetailAnggota(tampilkanLoading: true);
      _showMessage('Data anggota berhasil diperbarui.');
    }
  }

  // =====================================
  // UBAH STATUS AKTIF / NONAKTIF
  // =====================================

  Future<void> _konfirmasiUbahStatus(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    if (ownerId == null) {
      _showMessage('Sesi login tidak ditemukan.');
      return;
    }

    final nama = data['nama']?.toString().trim() ?? 'anggota ini';
    final statusSekarang = data['status']?.toString() ?? 'aktif';
    final isAktif = statusSekarang == 'aktif';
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
        anggotaId: widget.anggotaId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
        status: statusBaru,
      );

      if (!mounted) return;

      _adaPerubahan = true;
      await _muatDetailAnggota(tampilkanLoading: false);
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
  // HAPUS DATA ANGGOTA
  // =====================================

  Future<void> _konfirmasiHapusAnggota(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    if (ownerId == null) {
      _showMessage('Sesi login tidak ditemukan.');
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
        anggotaId: widget.anggotaId,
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
      _showMessage('Gagal menghapus data anggota: $e');
    }
  }

  // =====================================
  // FORMAT TANGGAL FIRESTORE
  // =====================================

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

  // =====================================
  // ITEM BARIS INFORMASI DETAIL
  // =====================================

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
              onPressed: () => _muatDetailAnggota(tampilkanLoading: true),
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
  // BUILD ISI DETAIL
  // =====================================

  Widget _kontenDetail(Map<String, dynamic> data) {
    final nama = data['nama']?.toString().trim() ?? '';
    final peran = data['peran']?.toString().trim() ?? '';
    final jenisKelamin = data['jenisKelamin']?.toString().trim() ?? '';
    final nomorTelepon = data['nomorTelepon']?.toString().trim() ?? '';
    final alamat = data['alamat']?.toString().trim() ?? '';
    final fotoUrl = data['fotoUrl']?.toString().trim() ?? '';
    final status = data['status']?.toString().trim() ?? 'aktif';
    final isAktif = status == 'aktif';

    final tahunRaw = (data['tahunBergabung'] ?? 0).toString();
    final tahunKosong = tahunRaw.isEmpty || tahunRaw == '0';

    final waktuPerubahan = data['updatedAt'] ?? data['createdAt'];
    final sedangSibuk = _isLoading || _isMemprosesAksi;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
      children: [
        // HEADER PROFIL ANGGOTA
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
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.7),
                    width: 2,
                  ),
                ),
                child: FotoAvatarXampp(
                  fotoUrl: fotoUrl,
                  radius: 40,
                  onTap: fotoUrl.isNotEmpty
                      ? () => bukaFotoPenuhXampp(
                            context,
                            fotoUrl: fotoUrl,
                            judul: nama.isEmpty
                                ? 'Foto Anggota'
                                : nama,
                          )
                      : null,
                ),
              ),

              const SizedBox(height: 14),

              Text(
                nama.isEmpty ? 'Nama belum diisi' : nama,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                peran.isEmpty ? 'Peran belum diisi' : peran,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isAktif
                      ? const Color(0xFFE7F7ED)
                      : const Color(0xFFFFEEEE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAktif
                          ? Icons.check_circle_rounded
                          : Icons.remove_circle_outline_rounded,
                      size: 13,
                      color: isAktif
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isAktif ? 'Anggota Aktif' : 'Anggota Nonaktif',
                      style: TextStyle(
                        color: isAktif
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // KARTU INFORMASI LENGKAP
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
                'INFORMASI LENGKAP',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 16),

              _itemDetail(
                icon: Icons.badge_outlined,
                label: 'Nama Lengkap',
                nilai: nama.isEmpty ? 'Belum diisi' : nama,
                kosong: nama.isEmpty,
              ),

              _itemDetail(
                icon: Icons.sailing_outlined,
                label: 'Peran / Bidang Usaha',
                nilai: peran.isEmpty ? 'Belum diisi' : peran,
                kosong: peran.isEmpty,
              ),

              _itemDetail(
                icon: jenisKelamin == 'Perempuan'
                    ? Icons.female_rounded
                    : Icons.male_rounded,
                label: 'Jenis Kelamin',
                nilai: jenisKelamin.isEmpty ? 'Belum diisi' : jenisKelamin,
                kosong: jenisKelamin.isEmpty,
              ),

              _itemDetail(
                icon: Icons.calendar_today_outlined,
                label: 'Tahun Bergabung',
                nilai: tahunKosong ? 'Belum diisi' : tahunRaw,
                kosong: tahunKosong,
              ),

              _itemDetail(
                icon: Icons.phone_outlined,
                label: 'Nomor Telepon / WhatsApp',
                nilai:
                    nomorTelepon.isEmpty ? 'Belum diisi' : nomorTelepon,
                kosong: nomorTelepon.isEmpty,
              ),

              _itemDetail(
                icon: Icons.location_on_outlined,
                label: 'Alamat',
                nilai: alamat.isEmpty ? 'Belum diisi' : alamat,
                kosong: alamat.isEmpty,
              ),

              _itemDetail(
                icon: Icons.schedule_outlined,
                label: 'Terakhir Diperbarui',
                nilai: _formatWaktu(waktuPerubahan),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // KARTU PENGATURAN STATUS AKTIF / NONAKTIF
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
                'PENGATURAN STATUS',
                style: TextStyle(
                  color: _deepBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isAktif
                          ? const Color(0xFFE7F7ED)
                          : const Color(0xFFFFEEEE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isAktif
                          ? Icons.verified_user_outlined
                          : Icons.pause_circle_outline_rounded,
                      color: isAktif
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                      size: 21,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAktif ? 'Status Aktif' : 'Status Nonaktif',
                          style: const TextStyle(
                            color: _navyText,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isAktif
                              ? 'Anggota aktif dalam kegiatan Pokdarwis.'
                              : 'Anggota sedang berstatus nonaktif.',
                          style: const TextStyle(
                            color: _secondaryText,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Switch(
                    value: isAktif,
                    onChanged: sedangSibuk
                        ? null
                        : (_) => _konfirmasiUbahStatus(data),
                    thumbColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return Colors.white;
                      }
                      return _secondaryText;
                    }),
                    trackColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return _oceanBlue;
                      }
                      return _paleBlue;
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // TOMBOL EDIT DATA ANGGOTA
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: sedangSibuk ? null : _bukaEditAnggota,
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
              'Edit Data Anggota',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        // TOMBOL HAPUS DATA ANGGOTA
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed:
                sedangSibuk ? null : () => _konfirmasiHapusAnggota(data),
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
              _isMemprosesAksi ? 'Memproses...' : 'Hapus Data Anggota',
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

  // =====================================
  // BUILD
  // =====================================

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
            onPressed: _isMemprosesAksi ? null : () => _kembaliKeDaftar(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _deepBlue,
            ),
            tooltip: 'Kembali',
          ),
          title: const Text(
            'Detail Anggota',
            style: TextStyle(
              color: _deepBlue,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            IconButton(
              onPressed: (_isLoading || _isMemprosesAksi)
                  ? null
                  : () => _muatDetailAnggota(tampilkanLoading: true),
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
          onRefresh: () => _muatDetailAnggota(tampilkanLoading: false),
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
              : _errorMessage != null || _dataAnggota == null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 350,
                          child: _tampilanError(),
                        ),
                      ],
                    )
                  : _kontenDetail(_dataAnggota!),
        ),
      ),
    );
  }
}
