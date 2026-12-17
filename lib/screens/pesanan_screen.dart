import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'home_screen.dart' show HomeScreen;
import 'paket_screen.dart' show PaketScreen;
import 'kalkulator_screen.dart';
import 'detail_pesanan_screen.dart';
import 'keuangan_screen.dart';
import 'profil_screen.dart';
import '../utils/kalkulator_helper.dart';
import '../widgets/foto_profil_header.dart';
import '../widgets/paket_foto_widget.dart';

// ─── colour palette ───────────────────────────────────────────────────────────
const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);
const String _kPesananCol = 'pesanan';

// ─────────────────────────────────────────────────────────────────────────────
//  PesananScreen
// ─────────────────────────────────────────────────────────────────────────────
class PesananScreen extends StatefulWidget {
  const PesananScreen({super.key});

  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final Stream<QuerySnapshot> _pesananStream;
  late final Stream<QuerySnapshot> _paketStream;

  String _search = '';
  String _filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _pesananStream = FirebaseFirestore.instance
        .collection(_kPesananCol)
        .where('ownerId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
    _paketStream = FirebaseFirestore.instance
        .collection('paket_wisata')
        .where('ownerId', isEqualTo: uid)
        .snapshots();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // status tabs config
  static const _statusTabs = [
    ('Semua', Icons.list_alt_rounded, null),
    ('Baru', Icons.notifications_outlined, Color(0xFFF59E0B)),
    ('Diproses', Icons.autorenew_rounded, Color(0xFF087EAB)),
    ('Selesai', Icons.check_circle_outline_rounded, Color(0xFF16A34A)),
    ('Dibatalkan', Icons.cancel_outlined, Color(0xFFEF4444)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      
      bottomNavigationBar: _BottomNavigation(
        currentIndex: 2,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const HomeScreen(),
              ),
            );
          } else if (i == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const PaketScreen(),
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

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const KalkulatorScreen()),
          );
        },
        backgroundColor: const Color(0xFF087EAB),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.calculate_outlined),
        label: const Text('Hitung Biaya'),
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: _pale, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.anchor_rounded, color: _ocean, size: 22),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Pesanan',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _navy),
            ),
          ),
          const FotoProfilHeader(radius: 19),
        ],
      ),
    );
  }

  // ── Body ─────────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    return StreamBuilder<QuerySnapshot>(
      stream: _pesananStream,
      builder: (context, snap) {
        final isLoading =
            snap.connectionState == ConnectionState.waiting && !snap.hasData;
        final allDocs = snap.data?.docs ?? [];

        // Count per status
        final counts = <String, int>{'Semua': allDocs.length};
        for (final doc in allDocs) {
          final s = _statusKey((doc.data() as Map<String, dynamic>)['status'] ?? '');
          counts[s] = (counts[s] ?? 0) + 1;
        }

        // Total orang (baru + diproses)
        final totalOrang = allDocs.fold<int>(0, (total, doc) {
          final data = doc.data() as Map<String, dynamic>;
          final s = data['status'] ?? '';
          if (s == 'baru' || s == 'diproses') {
            return total + ((data['jumlahOrang'] ?? 0) as num).toInt();
          }
          return total;
        });

        // aktif count
        final aktifCount = (counts['Baru'] ?? 0) + (counts['Diproses'] ?? 0);

        // Filter docs
        var filtered = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          // search
          if (_search.isNotEmpty) {
            final id = (data['nomorPesanan'] ?? '').toString().toLowerCase();
            final nama = (data['namaTamu'] ?? '').toString().toLowerCase();
            final paket = (data['namaPaket'] ?? '').toString().toLowerCase();
            if (!id.contains(_search) &&
                !nama.contains(_search) &&
                !paket.contains(_search)) {
              return false;
            }
          }
          // status filter
          if (_filterStatus != 'Semua') {
            if (_statusKey(data['status'] ?? '') != _filterStatus) return false;
          }
          return true;
        }).toList();

        return CustomScrollView(
          slivers: [
            // ── hero section ──
            SliverToBoxAdapter(
              child: _buildHeroSection(aktifCount),
            ),

            // ── search ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _searchFocusNode,
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Cari ID pesanan, nama tamu, atau paket...',
                    hintStyle: const TextStyle(color: _sub, fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, color: _sub, size: 20),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                            icon: const Icon(Icons.close_rounded, color: _sub, size: 18),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: const BorderSide(color: _ocean, width: 1.5),
                    ),
                  ),
                ),
              ),
            ),

            // ── status filter tabs ──
            SliverToBoxAdapter(child: _buildStatusTabs(counts)),

            if (isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator(color: _ocean)),
              )
            else if (snap.hasError)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorView(message: snap.error.toString()),
              )
            else ...[
              // ── summary bar ──
              if (allDocs.isNotEmpty)
                SliverToBoxAdapter(
                  child: _buildSummaryBar(totalOrang),
                ),

              // ── empty state ──
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(allDocs.isEmpty),
                ),

              // ── order cards ──
              if (filtered.isNotEmpty)
                StreamBuilder<QuerySnapshot>(
                  stream: _paketStream,
                  builder: (context, paketSnap) {
                    final paketById = <String, Map<String, dynamic>>{};
                    for (final pDoc in paketSnap.data?.docs ?? []) {
                      paketById[pDoc.id] = pDoc.data() as Map<String, dynamic>;
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (ctx, i) {
                            final data = filtered[i].data() as Map<String, dynamic>;
                            final paketId = (data['paketId'] ?? '').toString();
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DetailPesananScreen(
                                        docId: filtered[i].id,
                                      ),
                                    ),
                                  );
                                },
                                child: _PesananCard(
                                  docId: filtered[i].id,
                                  data: data,
                                  paketData: paketById[paketId],
                                ),
                              ),
                            );
                          },
                          childCount: filtered.length,
                        ),
                      ),
                    );
                  },
                ),
            ],
          ],
        );
      },
    );
  }

  // ── Hero ─────────────────────────────────────────────────────────────────────
  Widget _buildHeroSection(int aktif) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MANAJEMEN WISATAWAN',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: _sub,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pemesanan',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: _navy,
                  ),
                ),
              ],
            ),
          ),
          if (aktif > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFDCEEFF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF16A34A),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$aktif Aktif',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _navy,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ── Status filter tabs ────────────────────────────────────────────────────────
  Widget _buildStatusTabs(Map<String, int> counts) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        itemCount: _statusTabs.length,
        separatorBuilder: (_, unused) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final (label, icon, color) = _statusTabs[i];
          final active = label == _filterStatus;
          final count = counts[label] ?? 0;
          if (label != 'Semua' && count == 0) return const SizedBox.shrink();
          return GestureDetector(
            onTap: () => setState(() => _filterStatus = label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? _deep : Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: active ? _deep : const Color(0xFFDDE7EF),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 14,
                    color: active ? Colors.white : (color ?? _sub),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? Colors.white : _sub,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.white.withValues(alpha: 0.25)
                          : const Color(0xFFEAF0F5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: active ? Colors.white : _navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Summary bar ──────────────────────────────────────────────────────────────
  Widget _buildSummaryBar(int totalOrang) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE7EFF5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.group_outlined, size: 18, color: _ocean),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Total Rombongan Wisata',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _navy),
              ),
            ),
            Text(
              '$totalOrang Orang',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: _ocean,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty state ──────────────────────────────────────────────────────────────
  Widget _buildEmptyState(bool noData) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(26),
              decoration: const BoxDecoration(color: _pale, shape: BoxShape.circle),
              child: Icon(
                noData ? Icons.assignment_outlined : Icons.search_off_rounded,
                size: 52,
                color: _ocean,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              noData ? 'Belum Ada Pesanan' : 'Pesanan Tidak Ditemukan',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              noData
                  ? 'Pesanan dari tamu wisata yang masuk\nakan ditampilkan di sini.'
                  : 'Coba ubah kata kunci pencarian\natau pilih filter lain.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _sub, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // helper
  String _statusKey(String raw) {
    switch (raw.toLowerCase()) {
      case 'baru': return 'Baru';
      case 'diproses': return 'Diproses';
      case 'selesai': return 'Selesai';
      case 'dibatalkan': return 'Dibatalkan';
      default: return 'Baru';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Order card
// ─────────────────────────────────────────────────────────────────────────────
class _PesananCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final Map<String, dynamic>? paketData;

  const _PesananCard({
    required this.docId,
    required this.data,
    this.paketData,
  });

  @override
  Widget build(BuildContext context) {
    final nomorLengkap = (data['nomorPesanan'] ?? '#PSN---').toString();
    final bagianNomor = nomorLengkap.split('-');
    final nomor = bagianNomor.length >= 2
      ? '${bagianNomor[0]}-${bagianNomor[1]}'
    : nomorLengkap;
    final namaPaket = data['namaPaket'] ?? 'Paket Wisata';
    final namaTamu = data['namaTamu'] ?? '';
    final jumlah = (data['jumlahOrang'] ?? 0).toInt();
    final total = (data['totalTagihan'] ?? data['totalPelunasan'] ?? 0).toInt();
    final armada = data['armada'] ?? '';
    final status = (data['status'] ?? 'baru').toString().toLowerCase();
    final tanggal = data['tanggal'] as Timestamp?;
    final isSelesai = status == 'selesai' || status == 'dibatalkan';

    final (statusLabel, statusIcon, statusBg, statusFg) = _statusStyle(status);

    final fotoUrl =
        (paketData?['fotoUrl'] ?? data['fotoPaketUrl'] ?? '').toString().trim();
    final fotoAsset =
        (paketData?['fotoAsset'] ?? data['fotoPaketAsset'] ?? '').toString().trim();
    final kategori = paketData?['kategori'] ?? data['kategoriPaket'];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EFF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── left image ──
            SizedBox(
              width: 100,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PaketFotoView(
                    fotoUrl: fotoUrl,
                    fotoAsset: fotoAsset,
                    kategori: kategori,
                    fit: BoxFit.cover,
                  ),
                  // armada label overlay
                  if (armada.isNotEmpty)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.45),
                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                        child: Text(
                          armada,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── right content ──
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // order id + status badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            nomor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _ocean,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _StatusBadge(
                          label: statusLabel,
                          icon: statusIcon,
                          bg: statusBg,
                          fg: statusFg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // package name
                    Text(
                      namaPaket,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: _navy,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // tamu name
                    if (namaTamu.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(namaTamu,
                          style: const TextStyle(fontSize: 11, color: _sub),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ],

                    const SizedBox(height: 6),

                    // date + pax
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12,
                          color: _sub,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _fmtDate(tanggal),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: _sub),
                          ),
                        ),
                        if (jumlah > 0) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 12,
                            color: _sub,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$jumlah orang',
                            maxLines: 1,
                            style: const TextStyle(fontSize: 11, color: _sub),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: Color(0xFFEAF0F5)),
                    const SizedBox(height: 8),

                    // billing row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isSelesai ? 'Total Pelunasan' : 'Total Tagihan',
                                style: const TextStyle(fontSize: 10, color: _sub),
                              ),
                              Text(
                                _rp(total),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _deep,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: _pale,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_right_rounded,
                              color: _ocean, size: 22),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, IconData, Color, Color) _statusStyle(String status) {
    switch (status) {
      case 'diproses':
        return ('Diproses', Icons.autorenew_rounded,
            const Color(0xFFEFF6FF), const Color(0xFF087EAB));
      case 'selesai':
        return ('Selesai', Icons.check_circle_outline_rounded,
            const Color(0xFFDCFCE7), const Color(0xFF16A34A));
      case 'dibatalkan':
        return ('Dibatalkan', Icons.cancel_outlined,
            const Color(0xFFFEE2E2), const Color(0xFFEF4444));
      default:
        return ('Baru', Icons.notifications_outlined,
            const Color(0xFFFFF7ED), const Color(0xFFF59E0B));
    }
  }

  String _fmtDate(Timestamp? ts) {
    if (ts == null) return '-';
    final dt = ts.toDate();
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${m[dt.month - 1]} ${dt.year}';
  }

  String _rp(int v) => KalkulatorHelper.formatRupiah(v);
}

// ─── Status badge ─────────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;

  const _StatusBadge({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
          ),
        ],
      ),
    );
  }
}

// ─── Error view ───────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text('Gagal memuat pesanan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: _sub)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Shared bottom navigation (index 2 = Pesanan active)
// ─────────────────────────────────────────────────────────────────────────────
class _BottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNavigation({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.grid_view_rounded, 'Beranda'),
      (Icons.sailing_outlined, 'Paket'),
      (Icons.assignment_outlined, 'Pesanan'),
      (Icons.account_balance_wallet_outlined, 'Keuangan'),
      (Icons.manage_accounts_outlined, 'Profil'),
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
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(items[i].$1, size: 24, color: sel ? _ocean : _sub),
                      const SizedBox(height: 4),
                      Text(
                        items[i].$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: sel ? FontWeight.bold : FontWeight.w500,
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
