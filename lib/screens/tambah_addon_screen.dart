import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/kalkulator_helper.dart';
import '../utils/ui_helper.dart';

// ─── colour palette ───────────────────────────────────────────────────────────
const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);
const String _kAddonCol = 'addon_wisata';

// ─────────────────────────────────────────────────────────────────────────────
//  TambahAddonScreen
// ─────────────────────────────────────────────────────────────────────────────
class TambahAddonScreen extends StatefulWidget {
  const TambahAddonScreen({super.key});

  @override
  State<TambahAddonScreen> createState() => _TambahAddonScreenState();
}

class _TambahAddonScreenState extends State<TambahAddonScreen> {
  final _namaCtrl = TextEditingController();
  final _tarifCtrl = TextEditingController();
  String _satuan = 'Per Orang (Pax)';
  bool _isSaving = false;

  static const _satuanOptions = [
    'Per Orang (Pax)',
    'Per Rombongan / Sesi',
    'Per Hari / Unit',
    'Per Armada / Trip',
    'Per Porsi',
  ];

  @override
  void dispose() {
    _namaCtrl.dispose();
    _tarifCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveAddon() async {
    final nama = _namaCtrl.text.trim();
    final tarif = int.tryParse(_tarifCtrl.text.trim()) ?? 0;
    if (nama.isEmpty) {
      UiHelper.showSnackBar(context, 'Nama layanan wajib diisi');
      return;
    }
    if (tarif == 0) {
      UiHelper.showSnackBar(context, 'Tarif harus lebih dari 0');
      return;
    }
    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection(_kAddonCol).add({
        'nama': nama,
        'ownerId': FirebaseAuth.instance.currentUser!.uid,
        'harga': tarif,
        'satuan': _satuan,
        'aktif': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _namaCtrl.clear();
      _tarifCtrl.clear();
      setState(() => _satuan = 'Per Orang (Pax)');
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Add-on berhasil ditambahkan!',
          backgroundColor: _ocean,
        );
      }
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Gagal menyimpan: $e',
          backgroundColor: Colors.red,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildAppBar(context),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection(_kAddonCol)
                    .where('ownerId', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
                    .orderBy('createdAt', descending: false)
                    .snapshots(),
                builder: (ctx, snap) {
                  final docs = snap.data?.docs ?? [];
                  final isLoading = snap.connectionState == ConnectionState.waiting;

                  return CustomScrollView(
                    slivers: [
                      // ── header banner ──
                      SliverToBoxAdapter(child: _buildHeroBanner(docs.length)),

                      // ── loading ──
                      if (isLoading)
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator(color: _ocean)),
                          ),
                        ),

                      // ── empty state ──
                      if (!isLoading && docs.isEmpty)
                        SliverToBoxAdapter(child: _buildEmptyState()),

                      // ── addon cards ──
                      if (!isLoading && docs.isNotEmpty)
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) {
                                final data = docs[i].data() as Map<String, dynamic>;
                                return _AddonCard(docId: docs[i].id, data: data);
                              },
                              childCount: docs.length,
                            ),
                          ),
                        ),

                      // ── add form ──
                      SliverToBoxAdapter(child: _buildAddForm()),
                      SliverToBoxAdapter(
                        child: SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────
  Widget _buildAppBar(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _ocean, size: 20),
          ),
          const Expanded(
            child: Text(
              'Tambah Add-on',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _ocean),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.help_outline_rounded, color: _sub, size: 22),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _pale,
              shape: BoxShape.circle,
              border: Border.all(color: _ocean.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.anchor_rounded, color: _ocean, size: 20),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  // ── Hero banner ─────────────────────────────────────────────────────────────
  Widget _buildHeroBanner(int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _ocean.withValues(alpha: 0.35)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 13, color: _ocean),
                    SizedBox(width: 5),
                    Text(
                      'Fitur Pendapatan Unit Usaha',
                      style: TextStyle(fontSize: 11, color: _ocean, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '$count Layanan Terdaftar',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _ocean,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Add-on & Layanan Tambahan',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _navy),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sediakan pilihan layanan ekstra yang bisa dipilih wisatawan secara satuan di luar paket standar untuk memaksimalkan hasil kas Pokdarwis.',
            style: TextStyle(fontSize: 12, color: _sub, height: 1.5),
          ),
        ],
      ),
    );
  }

  // ── Empty state ──────────────────────────────────────────────────────────────
  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE7EFF5)),
        ),
        child: const Column(
          children: [
            Icon(Icons.add_shopping_cart_rounded, size: 54, color: Color(0xFFB8D4E8)),
            SizedBox(height: 16),
            Text(
              'Belum Ada Add-on Terdaftar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _navy),
            ),
            SizedBox(height: 8),
            Text(
              'Tambahkan layanan ekstra di bawah untuk meningkatkan pendapatan Pokdarwis.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: _sub, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // ── Add form ────────────────────────────────────────────────────────────────
  Widget _buildAddForm() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDDE7EF)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // section title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(color: _pale, borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.add_circle_outline_rounded, color: _ocean, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Buat Add-on Satuan Baru',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _ocean),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // nama layanan
            const Text('Nama Layanan Tambahan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
            const SizedBox(height: 7),
            TextField(
              controller: _namaCtrl,
              decoration: _inputDeco(hint: 'Misal: Sewa Kano / Kayak Transparan'),
            ),
            const SizedBox(height: 14),

            // satuan + tarif row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // satuan dropdown
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Satuan Tagihan',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
                      const SizedBox(height: 7),
                      DropdownButtonFormField<String>(
                        initialValue: _satuan,
                        isExpanded: true,
                        decoration: _inputDeco(),
                        style: const TextStyle(fontSize: 12, color: _navy),
                        icon: const Icon(Icons.expand_more_rounded, color: _sub),
                        dropdownColor: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        items: _satuanOptions
                            .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _satuan = v);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),

                // tarif field
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Tarif (Rp)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
                      const SizedBox(height: 7),
                      TextField(
                        controller: _tarifCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: _inputDeco(hint: '50000'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // save button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveAddon,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text(
                  '+ Simpan ke Daftar Add-on',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _deep,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _deep.withValues(alpha: 0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDeco({String hint = ''}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFB0BFC8), fontSize: 13),
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _ocean, width: 1.5),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Add-on Card
// ─────────────────────────────────────────────────────────────────────────────
class _AddonCard extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> data;

  const _AddonCard({required this.docId, required this.data});

  @override
  State<_AddonCard> createState() => _AddonCardState();
}

class _AddonCardState extends State<_AddonCard> {
  late bool _aktif;

  @override
  void initState() {
    super.initState();
    _aktif = widget.data['aktif'] ?? true;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final nama = d['nama'] ?? '';
    final deskripsi = d['deskripsi'] ?? '';
    final harga = (d['harga'] ?? 0).toInt();
    final satuan = d['satuan'] ?? 'Per Orang (Pax)';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7EFF5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── name row ──
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _pale,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(_iconFor(nama), color: _ocean, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold, color: _navy),
                    ),
                    if (deskripsi.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(deskripsi,
                          style: const TextStyle(fontSize: 11, color: _sub),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.83,
                alignment: Alignment.centerRight,
                child: Switch(
                  value: _aktif,
                  activeTrackColor: _ocean,
                  inactiveTrackColor: const Color(0xFFE0E8EF),
                  thumbColor: WidgetStateProperty.all(Colors.white),
                  onChanged: (v) {
                    setState(() => _aktif = v);
                    FirebaseFirestore.instance
                        .collection(_kAddonCol)
                        .doc(widget.docId)
                        .update({'aktif': v});
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // ── price row ──
          Row(
            children: [
              Text(
                _rp(harga),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: _deep,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F4F8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  satuan,
                  style: const TextStyle(fontSize: 11, color: _sub, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // icon mapping based on keywords
  IconData _iconFor(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('foto') || n.contains('video') || n.contains('kamera')) {
      return Icons.camera_alt_outlined;
    }
    if (n.contains('antar') || n.contains('jemput') || n.contains('mobil') || n.contains('transport')) {
      return Icons.airport_shuttle_outlined;
    }
    if (n.contains('makan') || n.contains('bbq') || n.contains('barbe') || n.contains('ikan') || n.contains('grill')) {
      return Icons.outdoor_grill_outlined;
    }
    if (n.contains('gazebo') || n.contains('tikar') || n.contains('pantai')) {
      return Icons.beach_access_outlined;
    }
    if (n.contains('snorkel') || n.contains('selam') || n.contains('diving') || n.contains('alat')) {
      return Icons.scuba_diving_outlined;
    }
    if (n.contains('kano') || n.contains('kayak')) {
      return Icons.kayaking_outlined;
    }
    if (n.contains('perahu') || n.contains('kapal') || n.contains('boat')) {
      return Icons.directions_boat_outlined;
    }
    return Icons.card_giftcard_outlined;
  }

  String _rp(int v) => KalkulatorHelper.formatRupiah(v);
}
