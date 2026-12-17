import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/arsip_dokumen_service.dart';
import '../services/xampp_file_service.dart';
import '../widgets/pengaturan_xampp_dialog.dart';
import 'detail_arsip_screen.dart';
import 'form_arsip_screen.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _deepBlue = Color(0xFF006591);
const Color _paleBlue = Color(0xFFE8F4FF);
const Color _pageBackground = Color(0xFFF4F9FF);
const Color _navyText = Color(0xFF163B50);
const Color _secondaryText = Color(0xFF66808D);

class ArsipLegalitasScreen extends StatefulWidget {
  final String pokdarwisId;

  const ArsipLegalitasScreen({
    super.key,
    required this.pokdarwisId,
  });

  @override
  State<ArsipLegalitasScreen> createState() =>
      _ArsipLegalitasScreenState();
}

class _ArsipLegalitasScreenState extends State<ArsipLegalitasScreen> {
  final ArsipDokumenService _arsipService = ArsipDokumenService();
  final TextEditingController _cariController = TextEditingController();

  List<Map<String, dynamic>> _daftarArsip = [];

  bool _isLoading = true;
  bool _isMemprosesAksi = false;
  String? _errorMessage;
  String _filterKategori = 'Semua';
  String _kataKunci = '';

  String? get _ownerId => FirebaseAuth.instance.currentUser?.uid;

  List<Map<String, dynamic>> get _daftarTerfilter {
    return _daftarArsip.where((item) {
      final kategori = (item['kategori'] ?? '').toString();
      if (_filterKategori != 'Semua' && kategori != _filterKategori) {
        return false;
      }

      if (_kataKunci.isNotEmpty) {
        final q = _kataKunci.toLowerCase();
        final judul = (item['judul'] ?? '').toString().toLowerCase();
        final nomor =
            (item['nomorDokumen'] ?? '').toString().toLowerCase();
        final ket =
            (item['keterangan'] ?? '').toString().toLowerCase();
        return judul.contains(q) ||
            nomor.contains(q) ||
            ket.contains(q);
      }

      return true;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _muatArsip();
  }

  @override
  void dispose() {
    _cariController.dispose();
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

  // =====================================
  // MEMUAT DATA ARSIP & LEGALITAS
  // =====================================

  Future<void> _muatArsip() async {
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
      final data = await _arsipService.ambilDaftarArsip(
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      setState(() {
        _daftarArsip = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage =
            'Gagal memuat data arsip. Pastikan aturan Firestore terbaru sudah dipublikasikan.';
      });
    }
  }

  // =====================================
  // TAMBAH DOKUMEN (SATU TEMPAT TERPADU)
  // =====================================

  Future<void> _bukaTambahArsip({String? kategoriAwal}) async {
    if (_isMemprosesAksi) return;

    final katDefault = kategoriAwal ??
        (_filterKategori != 'Semua' ? _filterKategori : null);

    final berhasilSimpan = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormArsipScreen(
          pokdarwisId: widget.pokdarwisId,
          kategoriAwal: katDefault,
        ),
      ),
    );

    if (berhasilSimpan == true && mounted) {
      await _muatArsip();
      _showMessage('Dokumen berhasil disimpan.');
    }
  }

  // =====================================
  // EDIT DOKUMEN DARI KARTU
  // =====================================

  Future<void> _bukaEditArsip(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final arsipId = data['id']?.toString() ?? '';
    if (arsipId.isEmpty) {
      _showMessage('ID dokumen tidak valid.');
      return;
    }

    final berhasilEdit = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => FormArsipScreen(
          pokdarwisId: widget.pokdarwisId,
          arsipId: arsipId,
          initialData: data,
        ),
      ),
    );

    if (berhasilEdit == true && mounted) {
      await _muatArsip();
      _showMessage('Dokumen berhasil diperbarui.');
    }
  }

  // =====================================
  // DETAIL DOKUMEN
  // =====================================

  Future<void> _bukaDetailArsip(Map<String, dynamic> data) async {
    if (_isMemprosesAksi) return;

    final arsipId = data['id']?.toString() ?? '';
    if (arsipId.isEmpty) {
      _showMessage('ID dokumen tidak valid.');
      return;
    }

    final hasil = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (context) => DetailArsipScreen(
          pokdarwisId: widget.pokdarwisId,
          arsipId: arsipId,
          initialData: data,
        ),
      ),
    );

    if (!mounted || hasil == null) return;

    await _muatArsip();

    if (hasil == 'dihapus') {
      _showMessage('Dokumen berhasil dihapus.');
    }
  }

  // =====================================
  // HAPUS DOKUMEN DARI KARTU
  // =====================================

  Future<void> _konfirmasiHapusArsip(Map<String, dynamic> data) async {
    final ownerId = _ownerId;
    final arsipId = data['id']?.toString() ?? '';

    if (ownerId == null || arsipId.isEmpty) {
      _showMessage('Data pengguna atau dokumen tidak valid.');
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
      if (fileNama.isNotEmpty) {
        await XamppFileService.instance.hapusBerkas(
          folder: 'arsip',
          fileName: fileNama,
        );
      }

      await _arsipService.hapusArsip(
        arsipId: arsipId,
        pokdarwisId: widget.pokdarwisId,
        ownerId: ownerId,
      );

      if (!mounted) return;

      await _muatArsip();
      _showMessage('Dokumen berhasil dihapus.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus dokumen: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isMemprosesAksi = false;
        });
      }
    }
  }

  // =====================================
  // CHIP FILTER KATEGORI
  // =====================================

  Widget _chipFilter(String kategori, String label) {
    final bool dipilih = _filterKategori == kategori;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        setState(() {
          _filterKategori = kategori;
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
  // KARTU ITEM DOKUMEN ARSIP
  // =====================================

  Widget _kartuArsip(Map<String, dynamic> data) {
    final judul = data['judul']?.toString() ?? '';
    final kategori = data['kategori']?.toString() ?? 'Arsip Lainnya';
    final nomorDokumen = data['nomorDokumen']?.toString() ?? '';
    final tahunDokumen = (data['tahunDokumen'] ?? 0).toString();
    final fileNama = data['fileNama']?.toString() ?? '';

    final isSk = kategori == ArsipDokumenService.kategoriSkPembentukan;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: isSk
            ? Border.all(
                color: _oceanBlue.withValues(alpha: 0.35),
                width: 1.2,
              )
            : null,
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
          onTap: () => _bukaDetailArsip(data),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isSk ? _oceanBlue : _paleBlue,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _ikonKategori(kategori),
                    color: isSk ? Colors.white : _oceanBlue,
                    size: 24,
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isSk
                                  ? const Color(0xFFE7F7ED)
                                  : _paleBlue,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              kategori,
                              style: TextStyle(
                                color: isSk
                                    ? Colors.green.shade800
                                    : _deepBlue,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (tahunDokumen != '0' &&
                              tahunDokumen.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _pageBackground,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'Tahun $tahunDokumen',
                                style: const TextStyle(
                                  color: _secondaryText,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      Text(
                        judul.isEmpty ? 'Judul belum diisi' : judul,
                        style: const TextStyle(
                          color: _navyText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),

                      if (nomorDokumen.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'No: $nomorDokumen',
                          style: const TextStyle(
                            color: _oceanBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],

                      const SizedBox(height: 6),

                      Row(
                        children: [
                          Icon(
                            fileNama.isNotEmpty
                                ? Icons.check_circle_outline_rounded
                                : Icons.info_outline_rounded,
                            size: 13,
                            color: fileNama.isNotEmpty
                                ? Colors.green.shade700
                                : _secondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              fileNama.isNotEmpty
                                  ? 'Berkas XAMPP: $fileNama'
                                  : 'Belum ada lampiran file fisik',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: fileNama.isNotEmpty
                                    ? Colors.green.shade800
                                    : _secondaryText,
                                fontSize: 10,
                                fontWeight: fileNama.isNotEmpty
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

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
                      _bukaDetailArsip(data);
                    } else if (aksi == 'edit') {
                      _bukaEditArsip(data);
                    } else if (aksi == 'hapus') {
                      _konfirmasiHapusArsip(data);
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
                            'Edit Dokumen',
                            style: TextStyle(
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
                            'Hapus Dokumen',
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
  // TAMPILAN KOSONG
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
                Icons.folder_special_outlined,
                color: _oceanBlue,
                size: 50,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Belum Ada Dokumen & Arsip',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navyText,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Kelola SK Pembentukan, AD/ART, sertifikat, dan arsip Pokdarwis '
              'dalam satu tempat. Tekan tombol "Tambah Dokumen" untuk memulai.',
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
              onPressed: _muatArsip,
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
    final jumlahTotal = _daftarArsip.length;
    final daftarSk = _daftarArsip
        .where(
          (item) =>
              (item['kategori'] ?? '') ==
              ArsipDokumenService.kategoriSkPembentukan,
        )
        .toList();
    final sudahAdaSk = daftarSk.isNotEmpty;
    final dataTampil = _daftarTerfilter;

    return Scaffold(
      backgroundColor: _pageBackground,

      appBar: AppBar(
        backgroundColor: _pageBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Arsip & Legalitas',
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
            onPressed: _isMemprosesAksi
                ? null
                : () async {
                    final diubah =
                        await tampilkanDialogPengaturanXampp(context);
                    if (diubah == true && mounted) {
                      setState(() {});
                      _showMessage('Alamat server XAMPP disimpan.');
                    }
                  },
            icon: const Icon(
              Icons.dns_outlined,
              color: _deepBlue,
            ),
            tooltip: 'Pengaturan Server XAMPP',
          ),
          IconButton(
            onPressed:
                (_isLoading || _isMemprosesAksi) ? null : _muatArsip,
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
        onRefresh: _muatArsip,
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
                : _daftarArsip.isEmpty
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
                          // HEADER RINGKASAN ARSIP & STATUS SK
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
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.folder_special_rounded,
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
                                            'Pusat Arsip & Legalitas',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '$jumlahTotal dokumen tersimpan dalam arsip organisasi',
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 12),

                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white
                                        .withValues(alpha: 0.16),
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        sudahAdaSk
                                            ? Icons.verified_rounded
                                            : Icons.info_outline_rounded,
                                        color: Colors.white,
                                        size: 17,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          sudahAdaSk
                                              ? 'SK Pembentukan sudah tercatat (No: ${daftarSk.first['nomorDokumen'] ?? '-'})'
                                              : 'SK Pembentukan belum ditambahkan',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (!sudahAdaSk)
                                        InkWell(
                                          onTap: () => _bukaTambahArsip(
                                            kategoriAwal: ArsipDokumenService
                                                .kategoriSkPembentukan,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets
                                                .symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      8),
                                            ),
                                            child: const Text(
                                              'Isi SK',
                                              style: TextStyle(
                                                color: _deepBlue,
                                                fontSize: 10,
                                                fontWeight:
                                                    FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // KOLOM PENCARIAN DOKUMEN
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
                              hintText:
                                  'Cari judul atau nomor dokumen...',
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
                                  color:
                                      _oceanBlue.withValues(alpha: 0.15),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color:
                                      _oceanBlue.withValues(alpha: 0.15),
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
                            'KATEGORI DOKUMEN',
                            style: TextStyle(
                              color: _deepBlue,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),

                          const SizedBox(height: 10),

                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _chipFilter(
                                  'Semua',
                                  'Semua ($jumlahTotal)',
                                ),
                                const SizedBox(width: 8),
                                ...ArsipDokumenService.daftarKategori
                                    .map((kat) {
                                  final jml = _daftarArsip
                                      .where((e) =>
                                          (e['kategori'] ?? '') == kat)
                                      .length;
                                  return Padding(
                                    padding:
                                        const EdgeInsets.only(right: 8),
                                    child: _chipFilter(
                                      kat,
                                      '$kat ($jml)',
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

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
                                    Icons.folder_off_outlined,
                                    color: _oceanBlue,
                                    size: 34,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _kataKunci.isNotEmpty
                                        ? 'Dokumen dengan kata kunci "$_kataKunci" tidak ditemukan.'
                                        : 'Belum ada dokumen pada kategori "$_filterKategori".',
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
                              (data) => _kartuArsip(data),
                            ),
                        ],
                      ),
      ),

      // SATU TOMBOL TAMBAH & UPLOAD TERPADU
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isMemprosesAksi ? null : () => _bukaTambahArsip(),
        backgroundColor: _oceanBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.note_add_outlined),
        label: const Text('Tambah Dokumen'),
      ),
    );
  }
}
