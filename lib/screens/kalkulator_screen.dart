
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../utils/kalkulator_helper.dart';

// =======================================================
// WARNA
// =======================================================

const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);
const Color _bg = Color(0xFFF4F9FF);

// =======================================================
// KALKULATOR SCREEN
// =======================================================

class KalkulatorScreen extends StatefulWidget {
  const KalkulatorScreen({super.key});

  @override
  State<KalkulatorScreen> createState() => _KalkulatorScreenState();
}

class _KalkulatorScreenState extends State<KalkulatorScreen> {
  String? _paketId;

  final _formKey = GlobalKey<FormState>();
  final _namaTamuCtrl = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _catatanCtrl = TextEditingController();
  DateTime _tanggalKeberangkatan = DateTime.now();
  bool _isSaving = false;

  int _jumlahPeserta = 5;
  int _marginPersen = 20;

  double get _margin => _marginPersen / 100.0;

  final Map<String, bool> _addonSelected = {};
  final Map<String, int> _addonQty = {};

  final ScrollController _scrollController = ScrollController();

  late final Stream<QuerySnapshot> _paketStream;
  late final Stream<QuerySnapshot> _addonStream;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();

    _paketStream = FirebaseFirestore.instance
        .collection('paket_wisata')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();

    _addonStream = FirebaseFirestore.instance
        .collection('addon_wisata')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _namaTamuCtrl.dispose();
    _teleponCtrl.dispose();
    _catatanCtrl.dispose();
    super.dispose();
  }

  // =======================================================
  // HELPER
  // =======================================================

  int _number(dynamic value) => KalkulatorHelper.parseNumber(value);

  String _rp(num value) => KalkulatorHelper.formatRupiah(value);

  bool _isPax(String satuan) => KalkulatorHelper.isPax(satuan);

  bool _isGroup(String tipHarga) => KalkulatorHelper.isGroup(tipHarga);

  // =======================================================
  // BUILD
  // =======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _paketStream,
                builder: (context, paketSnap) {
                  if (paketSnap.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: _ocean,
                      ),
                    );
                  }

                  if (paketSnap.hasError) {
                    return const Center(
                      child: Text(
                        'Gagal mengambil data paket wisata.',
                      ),
                    );
                  }

                  final paketDocs = paketSnap.data?.docs ?? [];

                  final paketList = paketDocs.where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    return d['status'] == 'aktif';
                  }).toList();

                  if (paketList.isEmpty) {
                    return _emptyPackage();
                  }

                  if (_paketId == null ||
                      !paketList.any((d) => d.id == _paketId)) {
                    _paketId = paketList.first.id;

                    final firstData = paketList.first.data()
                        as Map<String, dynamic>;

                    _jumlahPeserta =
                        _number(firstData['minTamu'] ?? 5);

                    _addonSelected.clear();
                    _addonQty.clear();
                  }

                  final selectedDoc = paketList.firstWhere(
                    (d) => d.id == _paketId,
                  );

                  final paket = selectedDoc.data()
                      as Map<String, dynamic>;

                  return StreamBuilder<QuerySnapshot>(
                    stream: _addonStream,
                    builder: (context, addonSnap) {
                      if (addonSnap.hasError) {
                        return const Center(
                          child: Text(
                            'Gagal mengambil data add-on.',
                          ),
                        );
                      }

                      final addonDocs = addonSnap.data?.docs ?? [];

                      final addons = addonDocs.where((doc) {
                        final d = doc.data()
                            as Map<String, dynamic>;

                        return d['aktif'] == true;
                      }).toList();

                      return ListView(
                        controller: _scrollController,
                        key: const PageStorageKey(
                          'kalkulator_scroll',
                        ),
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          30,
                        ),
                        children: [
                          _buildPackageHeader(
                            paket,
                            paketList,
                          ),
                          const SizedBox(height: 18),
                          _buildOperationalSection(paket),
                          const SizedBox(height: 14),
                          _buildParticipantSection(paket),
                          const SizedBox(height: 14),
                          _buildAddonSection(addons),
                          const SizedBox(height: 14),
                          _buildMarginSection(),
                          const SizedBox(height: 14),
                          _buildCustomerSection(),
                          const SizedBox(height: 18),
                          _buildCalculation(paket, addons),
                          const SizedBox(height: 18),
                          _buildSaveButton(paket, addons),
                          const SizedBox(height: 12),
                          _buildResetButton(paket),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =======================================================
  // APP BAR
  // =======================================================

  Widget _buildAppBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 5,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _navy,
              size: 21,
            ),
          ),
          const Expanded(
            child: Text(
              'Kalkulator',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _deep,
              ),
            ),
          ),
          const Icon(
            Icons.calculate_rounded,
            color: _ocean,
            size: 25,
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  // =======================================================
  // HEADER PAKET
  // =======================================================

  Widget _buildPackageHeader(
    Map<String, dynamic> paket,
    List<QueryDocumentSnapshot> paketList,
  ) {
    final nama = paket['nama'] ?? 'Paket Wisata';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _pale,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Color(0xFF77CBF5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.sailing_rounded,
                  color: _deep,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PAKET WISATA',
                      style: TextStyle(
                        color: _deep,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      nama,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.circle,
                      color: Color(0xFF43B6A7),
                      size: 9,
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Aktif',
                      style: TextStyle(
                        color: _deep,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (paketList.length > 1) ...[
            const SizedBox(height: 14),
            const Text(
              'Ganti Paket Wisata',
              style: TextStyle(
                color: _sub,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _paketId,
              isExpanded: true,
              decoration: _inputDecoration(),
              items: paketList.map((doc) {
                final d = doc.data() as Map<String, dynamic>;

                return DropdownMenuItem<String>(
                  value: doc.id,
                  child: Text(
                    d['nama'] ?? 'Paket Wisata',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                final selected = paketList.firstWhere(
                  (d) => d.id == value,
                );

                final data = selected.data()
                    as Map<String, dynamic>;

                setState(() {
                  _paketId = value;

                  final min = _number(data['minTamu'] ?? 1);
                  final max = _number(data['maxTamu'] ?? 20);

                  _jumlahPeserta = min.clamp(1, max);

                  _addonSelected.clear();
                  _addonQty.clear();
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  // =======================================================
  // HARGA POKOK DAN BIAYA OPERASIONAL
  // =======================================================

  Widget _buildOperationalSection(
    Map<String, dynamic> paket,
  ) {
    final hargaPokokDasar = _number(paket['harga']);
    final biayaOperasional = _number(paket['hargaOperasional']);

    final totalBiayaDasar =
        hargaPokokDasar + biayaOperasional;

    final fasilitas =
        (paket['fasilitasList'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            [];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                color: _ocean,
                size: 21,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Rincian Biaya Dasar',
                  style: TextStyle(
                    color: _deep,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _smallBadge('Per Pax'),
            ],
          ),

          const SizedBox(height: 16),

          _costRow(
            label: 'Harga Pokok Dasar',
            value: hargaPokokDasar,
          ),

          const SizedBox(height: 10),

          _costRow(
            label: 'Biaya Operasional',
            value: biayaOperasional,
          ),

          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _pale,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total Biaya Dasar / Pax',
                    style: TextStyle(
                      color: _deep,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  _rp(totalBiayaDasar),
                  style: const TextStyle(
                    color: _deep,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Fasilitas Termasuk',
            style: TextStyle(
              color: _navy,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 9),

          if (fasilitas.isEmpty)
            const Text(
              'Tidak ada fasilitas tercatat.',
              style: TextStyle(
                color: _sub,
                fontSize: 12,
              ),
            ),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: fasilitas.map((f) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F8FD),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  f,
                  style: const TextStyle(
                    color: _sub,
                    fontSize: 11,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _costRow({
    required String label,
    required int value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F9FE),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            _rp(value),
            style: const TextStyle(
              color: _deep,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // JUMLAH PESERTA
  // =======================================================

  Widget _buildParticipantSection(
    Map<String, dynamic> paket,
  ) {
    final min = _number(paket['minTamu'] ?? 1);
    final max = _number(paket['maxTamu'] ?? 20);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Jumlah Peserta',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _smallBadge('Min. $min org'),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Kapasitas paket maksimal $max orang',
            style: const TextStyle(
              color: _sub,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF4F9FE),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _roundButton(
                  Icons.remove,
                  enabled: _jumlahPeserta > min,
                  onTap: () {
                    if (_jumlahPeserta > min) {
                      setState(() {
                        _jumlahPeserta--;
                      });
                    }
                  },
                ),
                Row(
                  children: [
                    Text(
                      '$_jumlahPeserta',
                      style: const TextStyle(
                        color: _deep,
                        fontSize: 29,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'orang',
                      style: TextStyle(
                        color: _sub,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                _roundButton(
                  Icons.add,
                  enabled: _jumlahPeserta < max,
                  onTap: () {
                    if (_jumlahPeserta < max) {
                      setState(() {
                        _jumlahPeserta++;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // ADD-ON
  // =======================================================

  Widget _buildAddonSection(
    List<QueryDocumentSnapshot> addons,
  ) {
    final selectedCount = _addonSelected.values
        .where((selected) => selected)
        .length;

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.extension_rounded,
                      color: _ocean,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Add-on & Layanan Tambahan',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _smallBadge('$selectedCount Terpilih'),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'Pilih layanan pendukung atau pesanan satuan untuk dimasukkan ke simulasi perhitungan.',
            style: TextStyle(
              color: _sub,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          if (addons.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Belum ada add-on aktif.',
                style: TextStyle(
                  color: _sub,
                  fontSize: 12,
                ),
              ),
            ),
          ...addons.map((doc) {
            final d = doc.data() as Map<String, dynamic>;

            final id = doc.id;
            final nama = d['nama'] ?? 'Add-on';
            final harga = _number(d['harga']);
            final satuan = d['satuan'] ?? 'Per Orang (Pax)';

            final isPax = _isPax(satuan);
            final selected = _addonSelected[id] ?? false;

            final qty = !selected
                ? 0
                : isPax
                    ? _jumlahPeserta
                    : (_addonQty[id] ?? 1);

            return _addonItem(
              id: id,
              nama: nama.toString(),
              harga: harga,
              satuan: satuan.toString(),
              qty: qty,
              selected: selected,
              isPax: isPax,
            );
          }),
        ],
      ),
    );
  }

  Widget _addonItem({
    required String id,
    required String nama,
    required int harga,
    required String satuan,
    required int qty,
    required bool selected,
    required bool isPax,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F9FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected
              ? _ocean.withValues(alpha: 0.45)
              : const Color(0xFFE5EDF3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 41,
                height: 41,
                decoration: const BoxDecoration(
                  color: Color(0xFFD7EDFF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _iconForAddon(nama),
                  color: _deep,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nama,
                      style: const TextStyle(
                        color: _navy,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_rp(harga)} / $satuan',
                      style: const TextStyle(
                        color: _deep,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Checkbox(
                value: selected,
                activeColor: _ocean,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (value) {
                  setState(() {
                    _addonSelected[id] = value ?? false;

                    if (_addonSelected[id] == true &&
                        !isPax &&
                        (_addonQty[id] ?? 0) == 0) {
                      _addonQty[id] = 1;
                    }

                    if (_addonSelected[id] == false) {
                      _addonQty[id] = 0;
                    }
                  });
                },
              ),
            ],
          ),
          if (selected) ...[
            const Divider(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isPax
                        ? 'Jumlah: $_jumlahPeserta Pax'
                        : 'Jumlah satuan',
                    style: const TextStyle(
                      color: _sub,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (!isPax) ...[
                  _miniStepButton(
                    Icons.remove,
                    onTap: () {
                      if (qty > 1) {
                        setState(() {
                          _addonQty[id] = qty - 1;
                        });
                      }
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                    ),
                    child: Text(
                      '$qty',
                      style: const TextStyle(
                        color: _deep,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  _miniStepButton(
                    Icons.add,
                    onTap: () {
                      setState(() {
                        _addonQty[id] = qty + 1;
                      });
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Subtotal: ${_rp(harga * qty)}',
                style: const TextStyle(
                  color: _deep,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =======================================================
  // MARGIN
  // =======================================================

  Widget _buildMarginSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Margin Keuntungan',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF36A8E4),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  '$_marginPersen%',
                  style: const TextStyle(
                    color: _navy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Text(
            'Kas Pokdarwis & insentif lokal (0% - 100%)',
            style: TextStyle(
              color: _sub,
              fontSize: 12,
            ),
          ),
          Slider(
            value: _marginPersen.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            label: '$_marginPersen%',
            activeColor: _ocean,
            inactiveColor: const Color(0xFFD9EEFF),
            onChanged: (value) {
              setState(() {
                _marginPersen = value.round().clamp(0, 100);
              });
            },
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0%',
                style: TextStyle(color: _sub, fontSize: 11),
              ),
              Text(
                '25%',
                style: TextStyle(color: _sub, fontSize: 11),
              ),
              Text(
                '50%',
                style: TextStyle(color: _sub, fontSize: 11),
              ),
              Text(
                '75%',
                style: TextStyle(color: _sub, fontSize: 11),
              ),
              Text(
                '100%',
                style: TextStyle(color: _sub, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =======================================================
  // PERHITUNGAN
  // =======================================================

  Map<String, int> _calculate(
    Map<String, dynamic> paket,
    List<QueryDocumentSnapshot> addons,
  ) {
    final addonMaps = addons.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'id': doc.id,
        ...data,
      };
    }).toList();

    return KalkulatorHelper.hitungKalkulasiPaket(
      paket: paket,
      addons: addonMaps,
      addonSelected: _addonSelected,
      addonQty: _addonQty,
      jumlahPeserta: _jumlahPeserta,
      marginPersen: _marginPersen,
    );
  }

  // =======================================================
  // HASIL PERHITUNGAN
  // =======================================================

  Widget _buildCalculation(
    Map<String, dynamic> paket,
    List<QueryDocumentSnapshot> addons,
  ) {
    final result = _calculate(paket, addons);

    final hargaRekomendasi =
        result['hargaRekomendasiTotal']!;

    final hargaPerPax =
        result['hargaRekomendasiPerPax']!;

    final omzet = result['omzet']!;
    final laba = result['labaPaket']!;
    final modalPaket = result['modalPaket']!;
    final modalAddon = result['modalAddon']!;

    final tipHarga =
        paket['tipHarga'] ?? 'Per Orang (Pax)';

    final isGroup = _isGroup(tipHarga);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFE9F5FF),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 9,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                color: _deep,
                size: 22,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Total Harga Rekomendasi',
                  style: TextStyle(
                    color: _deep,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _smallBadge('Final'),
            ],
          ),

          const SizedBox(height: 15),

          Text(
            _rp(
              isGroup
                  ? hargaRekomendasi
                  : hargaPerPax,
            ),
            style: const TextStyle(
              color: _deep,
              fontSize: 29,
              fontWeight: FontWeight.bold,
            ),
          ),

          Text(
            isGroup
                ? '/ paket rombongan'
                : '/ pax',
            style: const TextStyle(
              color: _sub,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            '(Biaya Pokok: ${_rp(modalPaket)} + keuntungan Pokdarwis ($_marginPersen%): ${_rp(laba)})',
            style: const TextStyle(
              color: _sub,
              fontSize: 11,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _summaryRow(
                  'Estimasi Total Omzet ($_jumlahPeserta pax)',
                  _rp(omzet),
                ),
                const SizedBox(height: 12),
                _summaryRow(
                  'Proyeksi Laba Bersih Kelompok',
                  _rp(laba),
                  valueColor: const Color(0xFF00866A),
                ),
                const SizedBox(height: 12),
                _summaryRow(
                  'Subtotal Add-on Terpilih',
                  _rp(modalAddon),
                  valueColor: _deep,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            '* Harga rekomendasi dihitung dari Harga Pokok Dasar ditambah Biaya Operasional, kemudian ditambah margin keuntungan. Add-on dihitung terpisah dan belum dimasukkan ke harga rekomendasi paket.',
            style: TextStyle(
              color: _sub,
              fontSize: 10,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // =======================================================
  // SIMPAN DAN TERAPKAN
  // =======================================================

  Future<void> _pilihTanggalKeberangkatan() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tanggalKeberangkatan.isBefore(DateTime.now())
          ? DateTime.now()
          : _tanggalKeberangkatan,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: 'Pilih tanggal keberangkatan',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _ocean,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: _navy,
          ),
        ),
        child: child!,
      ),
    );

    if (picked != null && mounted) {
      setState(() => _tanggalKeberangkatan = picked);
    }
  }

  String _tanggalText(DateTime date) {
    const bulan = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
    ];
    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  String _buatNomorPesanan() {
    final now = DateTime.now();
    final tanggal = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final jam = '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return 'PSN-$tanggal-$jam';
  }

  Widget _buildCustomerSection() {
    return _card(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.person_add_alt_1_rounded, color: _ocean, size: 22),
                SizedBox(width: 8),
                Text(
                  'Informasi Pelanggan',
                  style: TextStyle(color: _navy, fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Lengkapi data pelanggan untuk membuat pesanan dari hasil hitung biaya.',
              style: TextStyle(color: _sub, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _namaTamuCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: _inputDecoration().copyWith(
                labelText: 'Nama pelanggan',
                prefixIcon: const Icon(Icons.person_outline_rounded, color: _ocean),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama pelanggan wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _teleponCtrl,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration().copyWith(
                labelText: 'Nomor telepon',
                hintText: '08xxxxxxxxxx',
                prefixIcon: const Icon(Icons.phone_outlined, color: _ocean),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nomor telepon wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pilihTanggalKeberangkatan,
              borderRadius: BorderRadius.circular(10),
              child: InputDecorator(
                decoration: _inputDecoration().copyWith(
                  labelText: 'Tanggal keberangkatan',
                  prefixIcon: const Icon(Icons.calendar_month_rounded, color: _ocean),
                ),
                child: Text(_tanggalText(_tanggalKeberangkatan),
                    style: const TextStyle(color: _navy, fontSize: 14)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _catatanCtrl,
              maxLines: 3,
              decoration: _inputDecoration().copyWith(
                labelText: 'Catatan tambahan (opsional)',
                alignLabelWithHint: true,
                prefixIcon: const Icon(Icons.notes_rounded, color: _ocean),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveCalculation(
    Map<String, dynamic> paket,
    List<QueryDocumentSnapshot> addons,
  ) async {
    if (!_formKey.currentState!.validate()) {
      await _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      return;
    }
    if (_paketId == null) return;

    final result = _calculate(paket, addons);
    final tipHarga = paket['tipHarga'] ?? 'Per Orang (Pax)';
    final isGroup = _isGroup(tipHarga);
    final hargaSimpan = isGroup
        ? result['hargaRekomendasiTotal']!
        : result['hargaRekomendasiPerPax']!;

    final selectedAddons = <Map<String, dynamic>>[];
    for (final doc in addons) {
      if (!(_addonSelected[doc.id] ?? false)) continue;
      final d = doc.data() as Map<String, dynamic>;
      final satuan = (d['satuan'] ?? 'Per Orang (Pax)').toString();
      final qty = _isPax(satuan) ? _jumlahPeserta : (_addonQty[doc.id] ?? 1);
      selectedAddons.add({
        'addonId': doc.id,
        'nama': d['nama'] ?? '',
        'harga': _number(d['harga']),
        'hargaSatuan': _number(d['harga']),
        'satuan': satuan,
        'jumlah': qty,
        'subtotal': _number(d['harga']) * qty,
      });
    }

    final ringkasan = KalkulatorHelper.hitungRingkasanTagihan(
      hargaRekomendasiTotal: result['hargaRekomendasiTotal']!,
      modalAddon: result['modalAddon']!,
    );
    final subtotalTagihan = ringkasan['subtotalTagihan']!;
    final persentasePajak = ringkasan['persentasePajak']!;
    final pajak = ringkasan['pajak']!;
    final totalTagihan = ringkasan['totalTagihan']!;
    final jumlahDp = ringkasan['jumlahDp']!;
    final hargaPerPax = isGroup
        ? (_jumlahPeserta > 0 ? (result['hargaRekomendasiTotal']! / _jumlahPeserta).round() : 0)
        : result['hargaRekomendasiPerPax']!;

    final nomorPesanan = _buatNomorPesanan();
    setState(() => _isSaving = true);
    try {
      final firestore = FirebaseFirestore.instance;
      final pesananRef = firestore.collection('pesanan').doc();
      final batch = firestore.batch();

      batch.update(firestore.collection('paket_wisata').doc(_paketId), {
        'hargaRekomendasi': hargaSimpan,
        'hargaRekomendasiTotal': result['hargaRekomendasiTotal'],
        'hargaRekomendasiPerPax': result['hargaRekomendasiPerPax'],
        'jumlahPesertaKalkulasi': _jumlahPeserta,
        'marginKalkulasi': _margin,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(pesananRef, {
        'ownerId': _uid,
        'nomorPesanan': nomorPesanan,
        'namaTamu': _namaTamuCtrl.text.trim(),
        'teleponTamu': _teleponCtrl.text.trim(),
        'paketId': _paketId,
        'namaPaket': (paket['nama'] ?? 'Paket Wisata').toString(),
        'fotoPaketUrl': (paket['fotoUrl'] ?? '').toString(),
        'fotoPaketAsset': (paket['fotoAsset'] ?? '').toString(),
        'kategoriPaket': paket['kategori'] ?? [],
        'hargaPaket': hargaPerPax,
        'hargaRekomendasi': hargaSimpan,
        'hargaRekomendasiTotal': result['hargaRekomendasiTotal'],
        'jumlahOrang': _jumlahPeserta,
        'addonList': selectedAddons,
        'subtotalAddon': result['modalAddon'],
        'hargaPokokDasarPerPax': result['hargaPokokDasar'],
        'biayaOperasionalPerPax': result['biayaOperasional'],
        'totalBiayaOperasional':
            _number(result['biayaOperasional']) * _jumlahPeserta,
        'totalModalPaket': result['modalPaket'],
        'totalModal': result['totalModal'],
        'marginKalkulasi': _margin,
        'subtotalTagihan': subtotalTagihan,
        'persentasePajak': persentasePajak,
        'pajak': pajak,
        'totalTagihan': totalTagihan,
        'dpPersen': 50,
        'jumlahDP': jumlahDp,
        'jumlahPelunasan': totalTagihan - jumlahDp,
        'totalDibayar': 0,
        'sisaPembayaran': totalTagihan,
        'statusPembayaran': 'belum_bayar',
        'status': 'baru',
        'tanggal': Timestamp.fromDate(DateTime(
          _tanggalKeberangkatan.year,
          _tanggalKeberangkatan.month,
          _tanggalKeberangkatan.day,
        )),
        'catatan': _catatanCtrl.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Pesanan Berhasil Disimpan',
              style: TextStyle(color: _deep, fontWeight: FontWeight.bold, fontSize: 17)),
          content: Text(
            'Pesanan $nomorPesanan berhasil dibuat dan akan tampil di dashboard Pesanan.\n\n'
            'Paket: ${paket['nama'] ?? 'Paket Wisata'}\n'
            'Peserta: $_jumlahPeserta orang\n'
            'Subtotal: ${_rp(subtotalTagihan)}\n'
            'Pajak 11%: ${_rp(pajak)}\n'
            'Total tagihan: ${_rp(totalTagihan)}\n'
            'DP 50%: ${_rp(jumlahDp)}',
            style: const TextStyle(color: _sub, fontSize: 13, height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kembali ke Pesanan',
                  style: TextStyle(color: _ocean, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Gagal menyimpan pesanan: $e'),
        backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildSaveButton(
    Map<String, dynamic> paket,
    List<QueryDocumentSnapshot> addons,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : () => _saveCalculation(paket, addons),
        icon: _isSaving
            ? const SizedBox(width: 19, height: 19,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Icon(Icons.save_rounded, color: Colors.white),
        label: Text(
          _isSaving ? 'Menyimpan Pesanan...' : 'Simpan Pesanan',
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _deep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
        ),
      ),
    );
  }

  // =======================================================
  // RESET
  // =======================================================

  Widget _buildResetButton(
    Map<String, dynamic> paket,
  ) {
    return TextButton.icon(
      onPressed: () {
        final min = _number(paket['minTamu'] ?? 1);

        setState(() {
          _jumlahPeserta = min;
          _marginPersen = 20;
          _addonSelected.clear();
          _addonQty.clear();
          _namaTamuCtrl.clear();
          _teleponCtrl.clear();
          _catatanCtrl.clear();
          _tanggalKeberangkatan = DateTime.now();
        });
      },
      icon: const Icon(
        Icons.restart_alt_rounded,
        color: _ocean,
        size: 19,
      ),
      label: const Text(
        'Atur Ulang ke Standar',
        style: TextStyle(
          color: _deep,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // =======================================================
  // EMPTY PACKAGE
  // =======================================================

  Widget _emptyPackage() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 55,
              color: _sub,
            ),
            SizedBox(height: 12),
            Text(
              'Belum Ada Paket Aktif',
              style: TextStyle(
                color: _navy,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Terbitkan paket wisata terlebih dahulu untuk menggunakan kalkulator.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _sub,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =======================================================
  // COMPONENT
  // =======================================================

  Widget _card({
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE5EDF3),
        ),
      ),
      child: child,
    );
  }

  Widget _smallBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFDDEFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: _deep,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _roundButton(
    IconData icon, {
    required VoidCallback onTap,
    bool enabled = true,
  }) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 49,
        height: 49,
        decoration: BoxDecoration(
          color: enabled
              ? const Color(0xFFDDEFFF)
              : const Color(0xFFF0F3F5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: enabled ? _deep : Colors.grey,
          size: 25,
        ),
      ),
    );
  }

  Widget _miniStepButton(
    IconData icon, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 29,
        height: 29,
        decoration: BoxDecoration(
          color: _pale,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          color: _ocean,
          size: 17,
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value, {
    Color valueColor = _navy,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: _sub,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFFDDE7EF),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFFDDE7EF),
        ),
      ),
    );
  }

  IconData _iconForAddon(String nama) {
    final n = nama.toLowerCase();

    if (n.contains('foto') ||
        n.contains('video') ||
        n.contains('kamera')) {
      return Icons.camera_alt_outlined;
    }

    if (n.contains('antar') ||
        n.contains('jemput') ||
        n.contains('transport')) {
      return Icons.airport_shuttle_outlined;
    }

    if (n.contains('makan') ||
        n.contains('bbq') ||
        n.contains('ikan') ||
        n.contains('kuliner')) {
      return Icons.outdoor_grill_outlined;
    }

    if (n.contains('gazebo') ||
        n.contains('tikar') ||
        n.contains('pantai')) {
      return Icons.beach_access_outlined;
    }

    if (n.contains('snorkel') ||
        n.contains('selam') ||
        n.contains('alat')) {
      return Icons.scuba_diving_outlined;
    }

    if (n.contains('kano') ||
        n.contains('kayak')) {
      return Icons.kayaking_outlined;
    }

    if (n.contains('perahu') ||
        n.contains('kapal') ||
        n.contains('boat')) {
      return Icons.directions_boat_outlined;
    }

    return Icons.card_giftcard_outlined;
  }
}
