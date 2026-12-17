import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../services/xampp_file_service.dart';
import '../utils/ui_helper.dart';
import '../widgets/foto_profil_header.dart';
import '../widgets/paket_foto_widget.dart';

const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);

const String _kCol = 'paket_wisata';

class TambahPaketScreen extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? initialData;

  const TambahPaketScreen({super.key, this.docId, this.initialData});

  bool get isEdit => docId != null;

  @override
  State<TambahPaketScreen> createState() => _TambahPaketScreenState();
}

class _TambahPaketScreenState extends State<TambahPaketScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _isPublishing = false;

  final _namaCtrl = TextEditingController();
  final _deskripsiCtrl = TextEditingController();
  final _hargaCtrl = TextEditingController();
  final _hargaOpCtrl = TextEditingController();

  static const List<String> _allKategori = [
    'Wisata Pantai',
    'Wisata Pulau',
    'Snorkeling',
    'Diving',
    'Ekowisata Mangrove',
    'Wisata Budaya',
    'Wisata Kuliner',
    'Paket Edukasi Bahari',
    'Jelajah Sunset',
    'Camping',
    'Memancing',
  ];
  final Set<String> _selectedKategori = {'Wisata Pantai'};

  final ImagePicker _imagePicker = ImagePicker();
  File? _fotoBaruLokal;
  String _fotoUrlAwal = '';
  String _fotoNamaFileAwal = '';

  static const _durasiOptions = ['One Day Trip', '2 Hari 1 Malam', 'Setengah Hari'];
  String _selectedDurasi = 'One Day Trip';

  TimeOfDay _jamBerangkat = const TimeOfDay(hour: 7, minute: 30);
  TimeOfDay _jamKembali = const TimeOfDay(hour: 16, minute: 0);

  int _minTamu = 5;
  int _maxTamu = 20;


  String _tipHarga = 'Per Orang (Pax)';

  // Ã¢â€â‚¬Ã¢â€â‚¬ fasilitas Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  static final _defaultFasilitas = [
    (Icons.directions_boat_outlined, 'Sewa Perahu Jukung Berangkat-Pulang'),
    (Icons.shield_outlined, 'Pelampung (Life Jacket) Berstandar'),
    (Icons.confirmation_number_outlined, 'Tiket Retribusi Konservasi Karang'),
    (Icons.restaurant_outlined, 'Makan Siang Prasmanan Ikan Bakar Lokal'),
    (Icons.water_drop_outlined, 'Air Mineral & Kelapa Muda Segar'),
    (Icons.person_pin_outlined, 'Pemandu Lokal HPI Berlisensi'),
  ];

  final List<_FasilitasItem> _fasilitasList = [];
  bool _bukaRemesanan = true;
  bool _unggulan = false;

  final _fasilitasCustomCtrl = TextEditingController();

  // Ã¢â€â‚¬Ã¢â€â‚¬ icon workaround (life_buoy not available, use local replacement) Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  @override
  void initState() {
    super.initState();
    // Pre-populate default fasilitas
    for (final f in _defaultFasilitas) {
      _fasilitasList.add(_FasilitasItem(icon: f.$1, label: f.$2, selected: true));
    }

    // If editing, load data
    final d = widget.initialData ?? {};
    if (d.isNotEmpty) {
      _namaCtrl.text = d['nama'] ?? '';
      _deskripsiCtrl.text = d['deskripsi'] ?? '';
      _hargaCtrl.text = d['harga']?.toString() ?? '';
      _hargaOpCtrl.text = d['hargaOperasional']?.toString() ?? '';
      _minTamu = (d['minTamu'] ?? 5).toInt();
      _maxTamu = (d['maxTamu'] ?? 20).toInt();
      _selectedDurasi = d['durasi'] ?? 'One Day Trip';
      _bukaRemesanan = d['bukaRemesanan'] ?? true;
      _unggulan = d['unggulan'] ?? false;
      _tipHarga = d['tipHarga'] ?? 'Per Orang (Pax)';
      final cats = (d['kategori'] as List?)?.cast<String>() ?? [];
      if (cats.isNotEmpty) {
        _selectedKategori
          ..clear()
          ..addAll(cats);
      }
      _fotoUrlAwal = (d['fotoUrl'] ?? '').toString().trim();
      _fotoNamaFileAwal = (d['fotoNamaFile'] ?? '').toString().trim();
      final fasData = (d['fasilitasList'] as List?)?.cast<String>() ?? [];
      if (fasData.isNotEmpty) {
        _fasilitasList.clear();
        for (final f in fasData) {
          _fasilitasList.add(_FasilitasItem(icon: Icons.check_circle_outline, label: f, selected: true));
        }
      }
    }
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _deskripsiCtrl.dispose();
    _hargaCtrl.dispose();
    _hargaOpCtrl.dispose();
    _fasilitasCustomCtrl.dispose();
    super.dispose();
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ save / publish Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Future<void> _save({bool publish = false}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => publish ? _isPublishing = true : _isSaving = true);

    final fasSelected = _fasilitasList.where((f) => f.selected).map((f) => f.label).toList();
    final uid = FirebaseAuth.instance.currentUser!.uid;

    try {
      String fotoUrlSimpan = _fotoUrlAwal;
      String fotoNamaFileSimpan = _fotoNamaFileAwal;
      String fotoAssetSimpan = '';

      if (_fotoBaruLokal != null) {
        final hasilUpload = await XamppFileService.instance.unggahBerkas(
          file: _fotoBaruLokal!,
          folder: 'paket',
          pokdarwisId: uid,
          oldFileName: _fotoNamaFileAwal,
        );
        fotoUrlSimpan = hasilUpload.fileUrl;
        fotoNamaFileSimpan = hasilUpload.fileName;
        fotoAssetSimpan = '';
      } else if (_fotoUrlAwal.isNotEmpty) {
        fotoUrlSimpan = _fotoUrlAwal;
        fotoNamaFileSimpan = _fotoNamaFileAwal;
        fotoAssetSimpan = '';
      } else {
        fotoUrlSimpan = '';
        fotoNamaFileSimpan = '';
        fotoAssetSimpan =
            PaketFotoHelper.tentukanAssetDariKategori(_selectedKategori);
      }

      final data = {
        'nama': _namaCtrl.text.trim(),
        'deskripsi': _deskripsiCtrl.text.trim(),
        'harga': int.tryParse(_hargaCtrl.text.trim()) ?? 0,
        'hargaOperasional': int.tryParse(_hargaOpCtrl.text.trim()) ?? 0,
        'kategori': _selectedKategori.toList(),
        'durasi': _selectedDurasi,
        'jamBerangkat': '${_jamBerangkat.hour.toString().padLeft(2, '0')}:${_jamBerangkat.minute.toString().padLeft(2, '0')} WIB',
        'jamKembali': '${_jamKembali.hour.toString().padLeft(2, '0')}:${_jamKembali.minute.toString().padLeft(2, '0')} WIB',
        'minTamu': _minTamu,
        'maxTamu': _maxTamu,
        'tipHarga': _tipHarga,
        'fasilitasList': fasSelected,
        'fasilitas': fasSelected,
        'bukaRemesanan': _bukaRemesanan,
        'unggulan': _unggulan,
        'fotoUrl': fotoUrlSimpan,
        'fotoNamaFile': fotoNamaFileSimpan,
        'fotoAsset': fotoAssetSimpan,
        'status': publish ? 'aktif' : 'draft',
      };

      final col = FirebaseFirestore.instance.collection(_kCol);
      if (widget.isEdit) {
        await col.doc(widget.docId).update(data);
      } else {
        data['ownerId'] = uid;
        data['createdAt'] = FieldValue.serverTimestamp();
        await col.add(data);
      }
      if (mounted) {
        Navigator.pop(context);
        UiHelper.showSnackBar(
          context,
          publish
              ? 'Paket berhasil diterbitkan!'
              : 'Draf paket berhasil disimpan.',
          backgroundColor: publish ? _ocean : _sub,
        );
      }
    } catch (e) {
      if (mounted) {
        final pesan = e.toString().replaceFirst('Exception: ', '');
        UiHelper.showSnackBar(
          context,
          'Gagal menyimpan: $pesan',
          backgroundColor: Colors.red,
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = _isPublishing = false);
    }
  }

  Future<void> _pickTime(bool isBerangkat) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isBerangkat ? _jamBerangkat : _jamKembali,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _ocean),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        if (isBerangkat) { _jamBerangkat = picked; } else { _jamKembali = picked; }
      });
    }
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ BUILD Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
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
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  children: [
                    const SizedBox(height: 12),
                    _buildTopActions(),
                    const SizedBox(height: 16),
                    _buildFotoSection(),
                    const SizedBox(height: 16),
                    _buildSection(
                      icon: Icons.info_outline_rounded,
                      title: 'Informasi Dasar Paket',
                      subtitle: 'Identitas utama rute & karakteristik atraksi',
                      child: _buildInfoDasar(),
                    ),
                    const SizedBox(height: 16),
                    _buildSection(
                      icon: Icons.group_outlined,
                      title: 'Kapasitas & Tarif Dasar',
                      subtitle: 'Batas kuota penumpang jukung & patokan harga',
                      child: _buildKapasitasTarif(),
                    ),
                    const SizedBox(height: 16),
                    _buildSection(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Fasilitas Termasuk',
                      subtitle: 'Paket standar tanpa biaya tambahan',
                      badge: '${_fasilitasList.where((f) => f.selected).length} Terpilih',
                      child: _buildFasilitas(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildBottomActions(),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ AppBar Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildAppBar(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _navy, size: 20),
          ),
          const Expanded(
            child: Text(
              'Tambah Paket Wisata',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _navy),
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.help_outline_rounded, color: _sub, size: 22),
          ),
          const FotoProfilHeader(radius: 18),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Top actions bar Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildTopActions() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: const Border.fromBorderSide(BorderSide(color: Color(0xFFDDE7EF))),
      ),
      child: Row(
        children: [
          // Draf Baru chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20),
              border: const Border.fromBorderSide(BorderSide(color: _ocean)),
            ),
            child: const Text(
              'Draf Baru',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _ocean),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Buka Pemesanan',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
                Text('Tampilkan ke kanal reservasi tamu',
                    style: TextStyle(fontSize: 11, color: _sub)),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: _bukaRemesanan,
              activeThumbColor: _ocean,
              onChanged: (v) => setState(() => _bukaRemesanan = v),
            ),
          ),
        ],
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Foto section Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  String get _fotoAssetAktif =>
      PaketFotoHelper.tentukanAssetDariKategori(_selectedKategori);

  String get _fotoUrlAktif => _fotoUrlAwal;

  Future<void> _tampilkanPilihanFoto() async {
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
                  'Ganti Foto Sampul Paket',
                  style: TextStyle(
                    color: _deep,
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
                      color: _pale,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: _ocean,
                    ),
                  ),
                  title: const Text(
                    'Unggah dari Galeri Foto',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Simpan foto sendiri ke server XAMPP',
                    style: TextStyle(color: _sub, fontSize: 11),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'galeri'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _pale,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: _ocean,
                    ),
                  ),
                  title: const Text(
                    'Ambil Foto dengan Kamera',
                    style: TextStyle(
                      color: _navy,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'kamera'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (pilihan == null || !mounted) return;

    try {
      final picked = await _imagePicker.pickImage(
        source: pilihan == 'kamera'
            ? ImageSource.camera
            : ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );

      if (picked == null) return;

      final file = File(picked.path);
      if (await file.length() > 10 * 1024 * 1024) {
        if (!mounted) return;
        UiHelper.showSnackBar(
          context,
          'Ukuran foto maksimal 10 MB.',
          backgroundColor: Colors.red,
        );
        return;
      }

      setState(() {
        _fotoBaruLokal = file;
      });
    } catch (e) {
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Gagal mengambil foto: $e',
        backgroundColor: Colors.red,
      );
    }
  }

  void _tampilkanPratinjau() {
    final nama = _namaCtrl.text.trim().isEmpty
        ? 'Nama Paket Wisata'
        : _namaCtrl.text.trim();
    final harga = int.tryParse(_hargaCtrl.text.trim()) ?? 0;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
              child: SizedBox(
                height: 170,
                width: double.maxFinite,
                child: PaketFotoView(
                  fileLokal: _fotoBaruLokal,
                  fotoUrl: _fotoUrlAktif,
                  fotoAsset: _fotoAssetAktif,
                  kategori: _selectedKategori.toList(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$_selectedDurasi • $_minTamu-$_maxTamu tamu',
                    style: const TextStyle(
                      color: _sub,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Rp $harga / pax',
                    style: const TextStyle(
                      color: _deep,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _buildFotoSection() {
    final statusFoto = _fotoBaruLokal != null
        ? 'Foto baru dipilih (diunggah ke XAMPP saat disimpan)'
        : (_fotoUrlAktif.isNotEmpty
            ? 'Menggunakan foto unggahan kustom'
            : 'Otomatis sesuai kategori');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Foto Utama Paket',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _navy)),
            Flexible(
              child: Text(
                statusFoto,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: _ocean, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 185,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFCCE8F5),
            borderRadius: BorderRadius.circular(14),
          ),
          clipBehavior: Clip.hardEdge,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PaketFotoView(
                fileLokal: _fotoBaruLokal,
                fotoUrl: _fotoUrlAktif,
                fotoAsset: _fotoAssetAktif,
                kategori: _selectedKategori.toList(),
                fit: BoxFit.cover,
              ),

              // bottom buttons
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black.withValues(alpha: 0.60)],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 24, 12, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _photoBtn(
                        Icons.camera_alt_outlined,
                        'Ganti Foto Sampul',
                        onTap: _tampilkanPilihanFoto,
                      ),
                      _photoBtn(
                        Icons.preview_outlined,
                        'Pratinjau Tamu',
                        onTap: _tampilkanPratinjau,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _photoBtn(
    IconData icon,
    String label, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white30),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Card section wrapper Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildSection({
    required IconData icon,
    required String title,
    required String subtitle,
    required Widget child,
    String? badge,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: const Border.fromBorderSide(BorderSide(color: Color(0xFFE7EFF5))),
      ),
      child: Column(
        children: [
          // section header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _pale, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: _ocean, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _navy)),
                      Text(subtitle, style: const TextStyle(fontSize: 11, color: _sub)),
                    ],
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6F5E3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(badge,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1A7A42))),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEAF0F5)),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Informasi Dasar Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildInfoDasar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // nama paket
        _label('Nama Paket Wisata'),
        _textField(
          controller: _namaCtrl,
          hint: 'Paket Jelajah Pulau Gusung & Snorkeling',
          validator: (v) => (v?.isEmpty ?? true) ? 'Nama paket wajib diisi' : null,
        ),

        const SizedBox(height: 16),

        // kategori
        _label('Kategori Atraksi Bahari'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _allKategori.map((k) {
            final sel = _selectedKategori.contains(k);
            return GestureDetector(
              onTap: () => setState(() {
                sel ? _selectedKategori.remove(k) : _selectedKategori.add(k);
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: sel ? _ocean : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: sel ? _ocean : const Color(0xFFCDD6DE)),
                ),
                child: Text(k,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: sel ? Colors.white : _sub,
                    )),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        // durasi
        _label('Pilihan Durasi Kunjungan'),
        const SizedBox(height: 8),
        Row(
          children: _durasiOptions.map((opt) {
            final sel = opt == _selectedDurasi;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedDurasi = opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: EdgeInsets.only(right: opt != _durasiOptions.last ? 6 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: sel ? _deep : Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sel ? _deep : const Color(0xFFCDD6DE)),
                  ),
                  child: Text(
                    opt,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : _sub,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),

        // jadwal
        _label('Jadwal Keberangkatan Kapal'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _timePicker(
                icon: Icons.schedule_rounded,
                label: _formatTime(_jamBerangkat),
                onTap: () => _pickTime(true),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10),
              child: Text('sampai', style: TextStyle(fontSize: 12, color: _sub)),
            ),
            Expanded(
              child: _timePicker(
                icon: Icons.anchor_rounded,
                label: _formatTime(_jamKembali),
                onTap: () => _pickTime(false),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // deskripsi
        _label('Deskripsi Singkat & Ketentuan Trip'),
        TextFormField(
          controller: _deskripsiCtrl,
          maxLines: 5,
          decoration: _inputDecoration(
            hint: 'Jelaskan keindahan dan detail paket wisata ini...',
          ),
        ),
      ],
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Kapasitas & Tarif Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildKapasitasTarif() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // min max tamu
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Minimal Tamu'),
                  const Text('Pax / Trip', style: TextStyle(fontSize: 10, color: _sub)),
                  const SizedBox(height: 8),
                  _stepper(
                    value: _minTamu,
                    onDec: () { if (_minTamu > 1) { setState(() => _minTamu--); } },
                    onInc: () { if (_minTamu < _maxTamu) { setState(() => _minTamu++); } },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label('Maksimal Tamu'),
                  const Text('Kapasitas Armada', style: TextStyle(fontSize: 10, color: _sub)),
                  const SizedBox(height: 8),
                  _stepper(
                    value: _maxTamu,
                    onDec: () { if (_maxTamu > _minTamu) setState(() => _maxTamu--); },
                    onInc: () => setState(() => _maxTamu++),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),
        const Divider(height: 1, color: Color(0xFFEAF0F5)),
        const SizedBox(height: 16),

        // harga pokok dasar
        Row(
          children: [
            _label('Harga Pokok Dasar'),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20),
                border: const Border.fromBorderSide(BorderSide(color: _ocean)),
              ),
              child: const Text('Reguler',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _ocean)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Rp', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _navy)),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _hargaCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: _deep,
                ),
                decoration: const InputDecoration(
                  hintText: '000.000',
                  hintStyle: TextStyle(fontSize: 26, color: Color(0xFFCDD6DE), fontWeight: FontWeight.bold),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                validator: (v) => (v?.isEmpty ?? true) ? 'Harga wajib diisi' : null,
              ),
            ),
            const Text('/ Pax', style: TextStyle(fontSize: 12, color: _sub)),
          ],
        ),

        const SizedBox(height: 12),

        // tip harga
        Row(
          children: ['Per Orang (Pax)', 'Per Paket Grup Rombongan'].map((opt) {
            final sel = _tipHarga == opt;

            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _tipHarga = opt),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: EdgeInsets.only(
                    right: opt == 'Per Orang (Pax)' ? 6 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 9,
                  ),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? _deep : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: sel ? _deep : const Color(0xFFCDD6DE),
                    ),
                  ),
                  child: Text(
                    opt,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: sel ? Colors.white : _sub,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),
        _label('Biaya Operasional (opsional)'),
        const SizedBox(height: 8),
        _textField(
          controller: _hargaOpCtrl,
          hint: 'Contoh: 185000',
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefixText: 'Rp ',
        ),

        const SizedBox(height: 16),

        // unggulan toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8EC),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFE0A0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: Colors.orange, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tandai sebagai Unggulan',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
                    Text('Ditampilkan dengan badge di halaman paket',
                        style: TextStyle(fontSize: 11, color: _sub)),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: _unggulan,
                  activeThumbColor: Colors.orange,
                  onChanged: (v) => setState(() => _unggulan = v),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Fasilitas Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildFasilitas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._fasilitasList.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: item.selected,
                    activeColor: _ocean,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    onChanged: (v) => setState(() => _fasilitasList[i].selected = v ?? false),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _pale,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(item.icon, size: 16, color: _ocean),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13,
                      color: item.selected ? _navy : _sub,
                      decoration: item.selected ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),

        // tambah custom
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _fasilitasCustomCtrl,
                style: const TextStyle(fontSize: 13),
                decoration: _inputDecoration(hint: '+ Tulis fasilitas khusus lainnya…').copyWith(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () {
                final txt = _fasilitasCustomCtrl.text.trim();
                if (txt.isNotEmpty) {
                  setState(() {
                    _fasilitasList.add(
                      _FasilitasItem(icon: Icons.add_circle_outline, label: txt, selected: true),
                    );
                    _fasilitasCustomCtrl.clear();
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _pale,
                foregroundColor: _ocean,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('+ Tambah', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ),
          ],
        ),
      ],
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Bottom save bar Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildBottomActions() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          // Simpan Draf
          Expanded(
            child: OutlinedButton(
              onPressed: _isSaving || _isPublishing ? null : () => _save(publish: false),
              style: OutlinedButton.styleFrom(
                foregroundColor: _navy,
                side: const BorderSide(color: Color(0xFFCDD6DE), width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan Draf', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ),
          ),
          const SizedBox(width: 12),
          // Terbitkan Paket
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _isSaving || _isPublishing ? null : () => _save(publish: true),
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: _isPublishing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Terbitkan Paket', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _deep,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ helpers Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
    );
  }

  InputDecoration _inputDecoration({String hint = '', String? prefixText}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFB0BFC8), fontSize: 13),
      prefixText: prefixText,
      prefixStyle: const TextStyle(fontWeight: FontWeight.w600, color: _navy),
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFDDE7EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _ocean, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.red.shade300),
      ),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    String hint = '',
    String? prefixText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: _inputDecoration(hint: hint, prefixText: prefixText),
    );
  }

  Widget _timePicker({required IconData icon, required String label, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FBFE),
          borderRadius: BorderRadius.circular(12),
          border: const Border.fromBorderSide(BorderSide(color: Color(0xFFDDE7EF))),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: _ocean),
            const SizedBox(width: 8),
            Text(label,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _navy)),
          ],
        ),
      ),
    );
  }

  Widget _stepper({required int value, required VoidCallback onDec, required VoidCallback onInc}) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFDDE7EF)),
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xFFF8FBFE),
      ),
      child: Row(
        children: [
          _stepBtn(Icons.remove_rounded, onDec),
          Expanded(
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _deep),
            ),
          ),
          _stepBtn(Icons.add_rounded, onInc),
        ],
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 38,
        height: 42,
        decoration: BoxDecoration(
          color: _pale,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: _ocean),
      ),
    );
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} WIB';
}

// Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬ Fasilitas item model Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
class _FasilitasItem {
  final IconData icon;
  final String label;
  bool selected;

  _FasilitasItem({required this.icon, required this.label, required this.selected});
}
