import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'home_screen.dart';
import 'tambah_paket_screen.dart';
import 'tambah_addon_screen.dart';
import 'pesanan_screen.dart';
import 'kalkulator_screen.dart';
import 'keuangan_screen.dart';
import 'profil_screen.dart';
import '../widgets/foto_profil_header.dart';
import '../widgets/paket_foto_widget.dart';

const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _bg = Color(0xFFF4F9FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);

const String _kCol = 'paket_wisata';

class PaketScreen extends StatefulWidget {
  const PaketScreen({super.key});

  @override
  State<PaketScreen> createState() => _PaketScreenState();
}

class _PaketScreenState extends State<PaketScreen> {
  String _search = '';
  String _activeFilter = 'Semua';

  static const Map<String, List<String>> _kelompokKategori = {
    'Pantai & Bahari': [
      'Wisata Pantai',
      'Snorkeling',
      'Diving',
      'Memancing',
    ],
    'Pulau & Jelajah': [
      'Wisata Pulau',
      'Jelajah Sunset',
    ],
    'Ekowisata Alam': [
      'Ekowisata Mangrove',
      'Camping',
    ],
    'Budaya & Kuliner': [
      'Wisata Budaya',
      'Wisata Kuliner',
    ],
    'Edukasi Bahari': [
      'Paket Edukasi Bahari',
    ],
  };

  List<String> get _daftarFilter {
    return [
      'Semua',
      ..._kelompokKategori.keys,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildHeroSection(context),
                  ),
                  SliverToBoxAdapter(
                    child: _buildSearchBar(),
                  ),
                  _buildPackageList(),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 24),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      
      bottomNavigationBar: _BottomNavigation(
        currentIndex: 1,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const HomeScreen(),
              ),
            );
          } else if (i == 2) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const PesananScreen(),
              ),
            );
          } else if (i == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const KeuanganScreen(),
              ),
            );
          } else if (i == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ProfilScreen(),
              ),
            );
          }
        },
      ),
    );
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: _pale,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: _ocean,
              size: 22,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Paket',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
          ),
          const FotoProfilHeader(radius: 19),
        ],
      ),
    );
  }

  // =====================================================
  // HERO SECTION
  // =====================================================

  Widget _buildHeroSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paket Wisata Bahari',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: _navy,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Kelola harga, kapasitas & status penawaran paket.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _sub,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                children: [
                  SizedBox(
                    width: 135,
                    height: 38,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TambahPaketScreen(),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add,
                        size: 16,
                      ),
                      label: const Text(
                        'Tambah Paket',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _ocean,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 135,
                    height: 38,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TambahAddonScreen(),
                        ),
                      ),
                      icon: const Icon(
                        Icons.add,
                        size: 16,
                      ),
                      label: const Text(
                        'Tambah Add-on',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _ocean,
                        side: const BorderSide(
                          color: _ocean,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // =====================================================
  // SEARCH BAR
  // =====================================================

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: (v) {
                setState(() {
                  _search = v.trim().toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari paket wisata atau aktivitas...',
                hintStyle: const TextStyle(
                  color: _sub,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _sub,
                  size: 20,
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFDDE7EF),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFDDE7EF),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: _ocean,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: const Border.fromBorderSide(
                BorderSide(
                  color: Color(0xFFDDE7EF),
                ),
              ),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: _sub,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // FILTER CATEGORY
  // =====================================================

  Widget _buildFilterTabs(
    List<QueryDocumentSnapshot> docs,
  ) {
    final Map<String, int> jumlahKategori = {
      'Semua': docs.length,
    };

    for (final kelompok in _kelompokKategori.keys) {
      jumlahKategori[kelompok] = 0;
    }

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;

      final kategori = _ambilKategori(data)
          .map((item) => item.toLowerCase())
          .toSet();

      for (final entry in _kelompokKategori.entries) {
        final cocok = entry.value.any(
          (item) => kategori.contains(item.toLowerCase()),
        );

        if (cocok) {
          jumlahKategori[entry.key] =
              (jumlahKategori[entry.key] ?? 0) + 1;
        }
      }
    }

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          18,
          10,
          18,
          0,
        ),
        itemCount: _daftarFilter.length,
        separatorBuilder: (_, index) =>
            const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final label = _daftarFilter[i];
          final active = label == _activeFilter;
          final jumlah = jumlahKategori[label] ?? 0;

          return GestureDetector(
            onTap: () {
              setState(() {
                _activeFilter = label;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: active ? _ocean : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active
                      ? _ocean
                      : const Color(0xFFDDE7EF),
                ),
              ),
              child: Center(
                child: Text(
                  '$label ($jumlah)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : _sub,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // =====================================================
  // AMBIL KATEGORI DARI FIRESTORE
  // =====================================================

  List<String> _ambilKategori(
    Map<String, dynamic> data,
  ) {
    final raw = data['kategori'];

    if (raw is List) {
      return raw.map((item) => item.toString()).toList();
    }

    if (raw is String && raw.isNotEmpty) {
      return [raw];
    }

    return [];
  }

  // =====================================================
  // CEK KELOMPOK KATEGORI
  // =====================================================

  bool _cocokKelompokKategori(
    Map<String, dynamic> data,
    String kelompok,
  ) {
    final kategoriPaket = _ambilKategori(data)
        .map((item) => item.toLowerCase())
        .toSet();

    final daftarKategori = _kelompokKategori[kelompok];

    if (daftarKategori == null) {
      return false;
    }

    return daftarKategori.any(
      (item) => kategoriPaket.contains(item.toLowerCase()),
    );
  }

  // =====================================================
  // PACKAGE LIST + FIRESTORE
  // =====================================================

  Widget _buildPackageList() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const SliverFillRemaining(
        child: Center(
          child: Text('Silakan login terlebih dahulu.'),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(_kCol)
          .where(
            'ownerId',
            isEqualTo: user.uid,
          )
          .orderBy(
            'createdAt',
            descending: true,
          )
          .snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SliverFillRemaining(
            child: Center(
              child: CircularProgressIndicator(
                color: _ocean,
              ),
            ),
          );
        }

        if (snap.hasError) {
          return SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Gagal memuat paket wisata:\n${snap.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),
            ),
          );
        }

        final semuaDocs = snap.data?.docs ?? [];

        var docs = List<QueryDocumentSnapshot>.from(
          semuaDocs,
        );

        // FILTER PENCARIAN

        if (_search.isNotEmpty) {
          docs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;

            final nama = (data['nama'] ?? '')
                .toString()
                .toLowerCase();

            final deskripsi = (data['deskripsi'] ?? '')
                .toString()
                .toLowerCase();

            final kategori = _ambilKategori(data)
                .join(' ')
                .toLowerCase();

            return nama.contains(_search) ||
                deskripsi.contains(_search) ||
                kategori.contains(_search);
          }).toList();
        }

        // FILTER KELOMPOK KATEGORI

        if (_activeFilter != 'Semua') {
          docs = docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;

            return _cocokKelompokKategori(
              data,
              _activeFilter,
            );
          }).toList();
        }

        return SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            18,
            0,
            18,
            0,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: 14,
                    ),
                    child: _buildFilterTabs(semuaDocs),
                  );
                }

                if (docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 20),
                    child: _EmptyState(),
                  );
                }

                final index = i - 1;
                final data =
                    docs[index].data() as Map<String, dynamic>;
                final docId = docs[index].id;

                return Padding(
                  padding: const EdgeInsets.only(
                    bottom: 16,
                  ),
                  child: _PaketCard(
                    docId: docId,
                    data: data,
                    onEdit: () {
                      Navigator.push(
                        ctx,
                        MaterialPageRoute(
                          builder: (_) => TambahPaketScreen(
                            docId: docId,
                            initialData: data,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
              childCount: docs.isEmpty ? 2 : docs.length + 1,
            ),
          ),
        );
      },
    );
  }
}

// =======================================================
// PAKET CARD
// =======================================================

class _PaketCard extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;
  final VoidCallback onEdit;

  const _PaketCard({
    required this.docId,
    required this.data,
    required this.onEdit,
  });

  @override
  State<_PaketCard> createState() => _PaketCardState();
}

class _PaketCardState extends State<_PaketCard> {
  late bool _isActive;

  @override
  void initState() {
    super.initState();

    _isActive =
        (widget.data['status'] ?? 'aktif') == 'aktif';
  }

  @override
  void didUpdateWidget(covariant _PaketCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.data['status'] != widget.data['status']) {
      _isActive =
          (widget.data['status'] ?? 'aktif') == 'aktif';
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;

    final nama = d['nama'] ?? 'Paket Wisata';
    final deskripsi = d['deskripsi'] ?? '';

    final harga =
        (d['harga'] as num?)?.toInt() ?? 0;

    final hargaOp =
        (d['hargaOperasional'] as num?)?.toInt() ?? 0;

    final minTamu =
        (d['minTamu'] as num?)?.toInt() ?? 0;

    final maxTamu =
        (d['maxTamu'] as num?)?.toInt() ?? 0;

    final durasi = d['durasi'] ?? '';
    final unggulan = d['unggulan'] == true;
    final fotoUrl = (d['fotoUrl'] ?? '').toString().trim();
    final fotoAsset = (d['fotoAsset'] ?? '').toString().trim();
    final kategori = d['kategori'];

    final fasilitas = (d['fasilitas'] as List?)
            ?.map((item) => item.toString())
            .toList() ??
        [];

    final isNonaktif = !_isActive;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE7EFF5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGE / BANNER

          Stack(
            children: [
              SizedBox(
                height: 160,
                width: double.infinity,
                child: PaketFotoView(
                  fotoUrl: fotoUrl,
                  fotoAsset: fotoAsset,
                  kategori: kategori,
                  fit: BoxFit.cover,
                ),
              ),

              if (durasi.toString().isNotEmpty)
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          durasi.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              if (unggulan)
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Unggulan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

              if (isNonaktif)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.red.shade400.withValues(alpha: 0.85),
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: const Center(
                      child: Text(
                        '⚠ Nonaktif (Perawatan Alat)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),

              if (minTamu > 0 || maxTamu > 0)
                Positioned(
                  top: isNonaktif ? 32 : 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width - 76,
                      ),
                      child: Text(
                        'Min $minTamu • Maks $maxTamu org',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // PACKAGE INFORMATION

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        nama.toString(),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _navy,
                        ),
                      ),
                    ),
                    Transform.scale(
                      scale: 0.85,
                      child: Switch(
                        value: _isActive,
                        activeThumbColor: _ocean,
                        onChanged: (val) async {
                          // Ambil messenger sebelum operasi async.
                          final messenger =
                              ScaffoldMessenger.of(context);

                          final statusSebelumnya = _isActive;

                          setState(() {
                            _isActive = val;
                          });

                          try {
                            await FirebaseFirestore.instance
                                .collection(_kCol)
                                .doc(widget.docId)
                                .update({
                              'status': val ? 'aktif' : 'nonaktif',
                            });
                          } catch (e) {
                            if (!mounted) return;

                            setState(() {
                              _isActive = statusSebelumnya;
                            });

                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal mengubah status: $e',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),

                if (deskripsi.toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    deskripsi.toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _sub,
                    ),
                  ),
                ],

                if (fasilitas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    fasilitas.take(3).join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: _sub,
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                const Divider(
                  height: 1,
                  color: Color(0xFFEAF0F5),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Harga Paket',
                          style: TextStyle(
                            fontSize: 11,
                            color: _sub,
                          ),
                        ),
                        Text(
                          '${_rupiah(harga)} / pax',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _deep,
                          ),
                        ),
                      ],
                    ),
                    if (hargaOp > 0) ...[
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Biaya Operasional:',
                            style: TextStyle(
                              fontSize: 10,
                              color: _sub,
                            ),
                          ),
                          Text(
                            _rupiah(hargaOp),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _navy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const KalkulatorScreen(),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.calculate_outlined,
                          size: 15,
                        ),
                        label: const Text(
                          'Hitung Biaya',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _navy,
                          side: const BorderSide(
                            color: Color(0xFFCDD6DE),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onEdit,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 15,
                        ),
                        label: const Text(
                          'Ubah Detail',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _ocean,
                          side: const BorderSide(color: _ocean),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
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
}

// =======================================================
// EMPTY STATE
// =======================================================

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: _pale,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 48,
                color: _ocean,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum Ada Paket Wisata',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan paket wisata pertama Anda\ndengan menekan tombol "Tambah Paket".',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: _sub,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// BOTTOM NAVIGATION
// =======================================================

class _BottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNavigation({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.grid_view_rounded, 'Beranda'),
      (Icons.inventory_2_outlined, 'Paket'),
      (Icons.assignment_outlined, 'Pesanan'),
      (Icons.account_balance_wallet_outlined, 'Keuangan'),
      (Icons.person_outline_rounded, 'Profil'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final sel = i == currentIndex;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onTap(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i].$1,
                        size: 24,
                        color: sel ? _ocean : _sub,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[i].$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              sel ? FontWeight.bold : FontWeight.w500,
                          color: sel ? _ocean : _sub,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// =======================================================
// FORMAT RUPIAH
// =======================================================

String _rupiah(int v) {
  if (v == 0) return 'Rp 0';

  final s = v.toString();
  final buf = StringBuffer('Rp ');

  final start = s.length % 3;

  if (start > 0) {
    buf.write(s.substring(0, start));
  }

  for (var i = start; i < s.length; i += 3) {
    if (i > 0) {
      buf.write('.');
    }

    buf.write(s.substring(i, i + 3));
  }

  return buf.toString();
}
