import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;

import 'paket_screen.dart';
import 'pesanan_screen.dart';
import 'profil_screen.dart';
import '../widgets/foto_profil_header.dart';

// =====================================================
// WARNA
// =====================================================

const Color _ocean = Color(0xFF087EAB);
const Color _deep = Color(0xFF006591);
const Color _pale = Color(0xFFE8F4FF);
const Color _background = Color(0xFFF4F9FF);
const Color _navy = Color(0xFF163B50);
const Color _secondary = Color(0xFF66808D);

enum _JenisPeriode { harian, mingguan, bulanan }

class KeuanganScreen extends StatefulWidget {
  const KeuanganScreen({super.key});

  @override
  State<KeuanganScreen> createState() => _KeuanganScreenState();
}

class _KeuanganScreenState extends State<KeuanganScreen> {
  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  DateTime _tanggalAcuan = DateTime.now();
  _JenisPeriode _jenisPeriode = _JenisPeriode.bulanan;

  int _tabAktif = 0;
  bool _sedangEkspor = false;

  // =====================================================
  // PERIODE
  // =====================================================

  DateTime get _mulaiPeriode {
    switch (_jenisPeriode) {
      case _JenisPeriode.harian:
        return DateTime(
          _tanggalAcuan.year,
          _tanggalAcuan.month,
          _tanggalAcuan.day,
        );

      case _JenisPeriode.mingguan:
        final tanggal = DateTime(
          _tanggalAcuan.year,
          _tanggalAcuan.month,
          _tanggalAcuan.day,
        );

        return tanggal.subtract(
          Duration(days: tanggal.weekday - DateTime.monday),
        );

      case _JenisPeriode.bulanan:
        return DateTime(
          _tanggalAcuan.year,
          _tanggalAcuan.month,
        );
    }
  }

  DateTime get _akhirPeriode {
    switch (_jenisPeriode) {
      case _JenisPeriode.harian:
        return _mulaiPeriode.add(const Duration(days: 1));

      case _JenisPeriode.mingguan:
        return _mulaiPeriode.add(const Duration(days: 7));

      case _JenisPeriode.bulanan:
        return DateTime(
          _tanggalAcuan.year,
          _tanggalAcuan.month + 1,
        );
    }
  }

  // =====================================================
  // FIRESTORE STREAM
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      _transaksiStream() {
    return FirebaseFirestore.instance
        .collection('transaksi_keuangan')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      _pesananStream() {
    return FirebaseFirestore.instance
        .collection('pesanan')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      _paketStream() {
    return FirebaseFirestore.instance
        .collection('paket_wisata')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
  }

  // =====================================================
  // HELPER
  // =====================================================

  int _angka(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _rupiah(num value) {
    final angka = value.round().toString();
    final hasil = StringBuffer();

    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        hasil.write('.');
      }

      hasil.write(angka[i]);
    }

    return 'Rp ${hasil.toString()}';
  }

  String _namaBulan(int bulan) {
    const daftar = [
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

    return daftar[bulan - 1];
  }

  String _tanggal(DateTime tanggal) {
    const bulan = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${tanggal.day} ${bulan[tanggal.month - 1]} ${tanggal.year}';
  }

  String _jenisTransaksi(String jenis) {
    switch (jenis) {
      case 'dp':
        return 'Pembayaran DP';

      case 'pelunasan':
        return 'Pelunasan';

      case 'pembayaran_lunas':
        return 'Pembayaran Lunas';

      default:
        return 'Pembayaran';
    }
  }

  DateTime? _tanggalTransaksi(
    Map<String, dynamic> data,
  ) {
    final value = data['tanggalTransaksi'];

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  bool _sesuaiPeriode(DateTime tanggal) {
    return !tanggal.isBefore(_mulaiPeriode) &&
        tanggal.isBefore(_akhirPeriode);
  }

  String _labelJenisPeriode() {
    switch (_jenisPeriode) {
      case _JenisPeriode.harian:
        return 'Harian';

      case _JenisPeriode.mingguan:
        return 'Mingguan';

      case _JenisPeriode.bulanan:
        return 'Bulanan';
    }
  }

  String _labelPeriode() {
    final awal = _mulaiPeriode;
    final akhir = _akhirPeriode.subtract(
      const Duration(days: 1),
    );

    switch (_jenisPeriode) {
      case _JenisPeriode.harian:
        return '${awal.day} ${_namaBulan(awal.month)} ${awal.year}';

      case _JenisPeriode.mingguan:
        if (awal.month == akhir.month &&
            awal.year == akhir.year) {
          return '${awal.day}–${akhir.day} ${_namaBulan(akhir.month)} ${akhir.year}';
        }

        return '${_tanggal(awal)} – ${_tanggal(akhir)}';

      case _JenisPeriode.bulanan:
        return '${_namaBulan(awal.month)} ${awal.year}';
    }
  }

  bool get _bisaMaju {
    return _akhirPeriode.isBefore(DateTime.now());
  }

  // =====================================================
  // PILIH PERIODE
  // =====================================================

  Future<void> _bukaPilihanPeriode() async {
    final pilihan = await showModalBottomSheet<_JenisPeriode>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9E4EC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Pilih Periode Laporan',
                style: TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              const Text(
                'Tentukan laporan berdasarkan tanggal, minggu, atau bulan.',
                style: TextStyle(
                  color: _secondary,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 14),

              _opsiPeriode(
                context,
                _JenisPeriode.harian,
                Icons.today_rounded,
                'Harian',
                'Lihat transaksi pada satu tanggal',
              ),

              _opsiPeriode(
                context,
                _JenisPeriode.mingguan,
                Icons.view_week_rounded,
                'Mingguan',
                'Lihat transaksi selama tujuh hari',
              ),

              _opsiPeriode(
                context,
                _JenisPeriode.bulanan,
                Icons.calendar_month_rounded,
                'Bulanan',
                'Lihat transaksi dalam satu bulan',
              ),
            ],
          ),
        );
      },
    );

    if (pilihan == null || !mounted) return;

    final sekarang = DateTime.now();

    final tanggalAwal = _tanggalAcuan.isAfter(sekarang)
        ? sekarang
        : _tanggalAcuan;

    final picked = await showDatePicker(
      context: context,
      initialDate: tanggalAwal,
      firstDate: DateTime(2020),
      lastDate: sekarang,
      helpText: pilihan == _JenisPeriode.harian
          ? 'Pilih tanggal laporan'
          : pilihan == _JenisPeriode.mingguan
              ? 'Pilih salah satu tanggal dalam minggu'
              : 'Pilih salah satu tanggal dalam bulan',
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

    if (picked == null || !mounted) return;

    setState(() {
      _jenisPeriode = pilihan;
      _tanggalAcuan = picked;
    });
  }

  Widget _opsiPeriode(
    BuildContext context,
    _JenisPeriode jenis,
    IconData ikon,
    String judul,
    String keterangan,
  ) {
    final aktif = _jenisPeriode == jenis;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 4,
        vertical: 2,
      ),
      leading: Container(
        width: 43,
        height: 43,
        decoration: BoxDecoration(
          color: _pale,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(ikon, color: _ocean),
      ),
      title: Text(
        judul,
        style: const TextStyle(
          color: _navy,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        keterangan,
        style: const TextStyle(
          color: _secondary,
          fontSize: 11,
        ),
      ),
      trailing: aktif
          ? const Icon(
              Icons.check_circle_rounded,
              color: _ocean,
            )
          : const Icon(
              Icons.chevron_right_rounded,
              color: _secondary,
            ),
      onTap: () => Navigator.pop(context, jenis),
    );
  }

  void _geserPeriode(int arah) {
    setState(() {
      switch (_jenisPeriode) {
        case _JenisPeriode.harian:
          _tanggalAcuan = _tanggalAcuan.add(
            Duration(days: arah),
          );
          break;

        case _JenisPeriode.mingguan:
          _tanggalAcuan = _tanggalAcuan.add(
            Duration(days: 7 * arah),
          );
          break;

        case _JenisPeriode.bulanan:
          _tanggalAcuan = DateTime(
            _tanggalAcuan.year,
            _tanggalAcuan.month + arah,
            1,
          );
          break;
      }
    });
  }

  // =====================================================
  // EKSPOR EXCEL
  // =====================================================

  Future<void> _pilihEkspor() async {
    if (_sedangEkspor) return;

    final pilihan = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(24),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ekspor Laporan Keuangan',
                style: TextStyle(
                  color: _navy,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Pilih data yang ingin disimpan ke Excel.',
                style: TextStyle(
                  color: _secondary,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 15),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: _pale,
                  child: Icon(
                    Icons.calendar_month,
                    color: _ocean,
                  ),
                ),
                title: const Text(
                  'Periode Terpilih',
                  style: TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${_labelJenisPeriode()} • ${_labelPeriode()}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: _ocean,
                ),
                onTap: () => Navigator.pop(context, false),
              ),

              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: _pale,
                  child: Icon(
                    Icons.history,
                    color: _ocean,
                  ),
                ),
                title: const Text(
                  'Semua Riwayat',
                  style: TextStyle(
                    color: _navy,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text(
                  'Ekspor seluruh transaksi yang tersimpan',
                  style: TextStyle(fontSize: 11),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: _ocean,
                ),
                onTap: () => Navigator.pop(context, true),
              ),
            ],
          ),
        );
      },
    );

    if (pilihan == null || !mounted) return;

    await _eksporExcel(semuaRiwayat: pilihan);
  }


  Future<void> _eksporExcel({
    required bool semuaRiwayat,
  }) async {
    if (_sedangEkspor) return;

    setState(() {
      _sedangEkspor = true;
    });

    xlsio.Workbook? workbook;

    try {
      // Ambil data transaksi.
      final transaksiSnapshot = await FirebaseFirestore.instance
          .collection('transaksi_keuangan')
          .where('ownerId', isEqualTo: _uid)
          .get();

      // Ambil data pesanan.
      final pesananSnapshot = await FirebaseFirestore.instance
          .collection('pesanan')
          .where('ownerId', isEqualTo: _uid)
          .get();

      // Ambil data paket.
      final paketSnapshot = await FirebaseFirestore.instance
          .collection('paket_wisata')
          .where('ownerId', isEqualTo: _uid)
          .get();

      final semuaTransaksi = transaksiSnapshot.docs;

      // Filter transaksi sesuai periode.
      final transaksi = semuaTransaksi.where((doc) {
        final tanggal = _tanggalTransaksi(doc.data());

        if (tanggal == null) return false;

        return semuaRiwayat || _sesuaiPeriode(tanggal);
      }).toList();

      // Urutkan transaksi terbaru.
      transaksi.sort((a, b) {
        final tanggalA = _tanggalTransaksi(a.data())!;
        final tanggalB = _tanggalTransaksi(b.data())!;

        return tanggalB.compareTo(tanggalA);
      });

      final pesananById = {
        for (final doc in pesananSnapshot.docs)
          doc.id: doc.data(),
      };

      final paketById = {
        for (final doc in paketSnapshot.docs)
          doc.id: doc.data(),
      };

      // Kelompokkan pembayaran berdasarkan pesanan.
      final pembayaranPerPesanan =
          <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};

      for (final doc in transaksi) {
        final id = doc.data()['pesananId']?.toString() ?? '';

        if (id.isEmpty) continue;

        pembayaranPerPesanan.putIfAbsent(id, () => []);
        pembayaranPerPesanan[id]!.add(doc);
      }

      // Alokasi biaya dan pajak.
      final alokasi = <String, Map<String, int>>{};

      bool biayaLengkap = true;

      for (final entry in pembayaranPerPesanan.entries) {
        final pesanan = pesananById[entry.key];

        if (pesanan == null) {
          biayaLengkap = false;
          continue;
        }

        final daftarPembayaran = entry.value;

        final totalPembayaran = daftarPembayaran.fold<int>(
          0,
          (total, doc) {
            return total + _angka(doc.data()['nominal']);
          },
        );

        final totalTagihan = _angka(pesanan['totalTagihan']);

        final proporsi = totalTagihan > 0
            ? (totalPembayaran / totalTagihan).clamp(0.0, 1.0)
            : 0.0;

        final biayaOperasionalPesanan =
            _angka(pesanan['totalBiayaOperasional']);

        final totalModal = _angka(pesanan['totalModal']);

        int biayaDasar = 0;

        if (biayaOperasionalPesanan > 0) {
          biayaDasar = biayaOperasionalPesanan;
        } else if (totalModal > 0) {
          biayaDasar = totalModal;
        } else {
          final biayaPax = _angka(
            pesanan['biayaOperasionalPerPax'],
          );

          final jumlahPeserta = _angka(
            pesanan['jumlahOrang'],
          );

          biayaDasar = biayaPax * jumlahPeserta;

          if (biayaDasar == 0) {
            final paketId = pesanan['paketId']?.toString() ?? '';
            final paket = paketById[paketId];

            final biayaPaketPax = _angka(
              paket?['hargaOperasional'],
            );

            biayaDasar = biayaPaketPax * jumlahPeserta;
          }
        }

        if (biayaDasar <= 0) {
          biayaLengkap = false;
        }

        final biayaTotal = (biayaDasar * proporsi).round();

        final pajakTotal =
            (_angka(pesanan['pajak']) * proporsi).round();

        int sisaBiaya = biayaTotal;
        int sisaPajak = pajakTotal;

        for (int i = 0; i < daftarPembayaran.length; i++) {
          final doc = daftarPembayaran[i];
          final nominal = _angka(doc.data()['nominal']);

          int biayaBagian = 0;
          int pajakBagian = 0;

          if (i == daftarPembayaran.length - 1) {
            biayaBagian = sisaBiaya;
            pajakBagian = sisaPajak;
          } else if (totalPembayaran > 0) {
            biayaBagian =
                (biayaTotal * nominal / totalPembayaran).floor();

            pajakBagian =
                (pajakTotal * nominal / totalPembayaran).floor();

            sisaBiaya -= biayaBagian;
            sisaPajak -= pajakBagian;
          }

          alokasi[doc.id] = {
            'biaya': biayaBagian,
            'pajak': pajakBagian,
          };
        }
      }

      // Hitung total keuangan.
      int totalPendapatan = 0;
      int totalBiaya = 0;
      int totalPajak = 0;

      for (final doc in transaksi) {
        final bagian = alokasi[doc.id];

        totalPendapatan += _angka(doc.data()['nominal']);
        totalBiaya += bagian?['biaya'] ?? 0;
        totalPajak += bagian?['pajak'] ?? 0;
      }

      final labaBersih =
          totalPendapatan - totalBiaya - totalPajak;

      // =================================================
      // BUAT WORKBOOK
      // =================================================

      workbook = xlsio.Workbook();

      final ringkasan = workbook.worksheets[0];
      ringkasan.name = 'Ringkasan Keuangan';

      final detail = workbook.worksheets.add();
      detail.name = 'Detail Transaksi';

      // =================================================
      // STYLE
      // =================================================

      final judulStyle = workbook.styles.add('JudulStyle');
      judulStyle.bold = true;
      judulStyle.fontSize = 16;
      judulStyle.fontColor = '#006591';

      final headerStyle = workbook.styles.add('HeaderStyle');
      headerStyle.bold = true;
      headerStyle.fontColor = '#FFFFFF';
      headerStyle.backColor = '#006591';
      headerStyle.hAlign = xlsio.HAlignType.center;
      headerStyle.vAlign = xlsio.VAlignType.center;

      final angkaStyle = workbook.styles.add('AngkaStyle');
      angkaStyle.numberFormat = '#,##0';

      // =================================================
      // SHEET 1: RINGKASAN KEUANGAN
      // =================================================

      ringkasan.getRangeByName('A1:D1').merge();

      ringkasan.getRangeByName('A1').setText(
        'LAPORAN KEUANGAN POKDARWIS',
      );

      ringkasan.getRangeByName('A1:D1').cellStyle = judulStyle;

      ringkasan.getRangeByName('A3').setText('Jenis Laporan');

      ringkasan.getRangeByName('B3').setText(
        semuaRiwayat ? 'Semua Riwayat' : _labelJenisPeriode(),
      );

      ringkasan.getRangeByName('A4').setText('Periode');

      ringkasan.getRangeByName('B4').setText(
        semuaRiwayat ? 'Seluruh transaksi' : _labelPeriode(),
      );

      ringkasan.getRangeByName('A6:B6').merge();

      ringkasan.getRangeByName('A6').setText(
        'RINGKASAN PENDAPATAN',
      );

      ringkasan.getRangeByName('A6:B6').cellStyle = headerStyle;

      final ringkasanData = <List<dynamic>>[
        ['Keterangan', 'Jumlah'],
        ['Total Pendapatan', totalPendapatan],
        ['Biaya Operasional / Modal', totalBiaya],
        ['Pajak', totalPajak],
        ['Laba Bersih', labaBersih],
        ['Jumlah Transaksi', transaksi.length],
        ['Jumlah Pesanan', pembayaranPerPesanan.length],
      ];

      for (int i = 0; i < ringkasanData.length; i++) {
        final baris = i + 8;

        ringkasan
            .getRangeByIndex(baris, 1)
            .setText(ringkasanData[i][0].toString());

        if (i == 0) {
          ringkasan
              .getRangeByName('A$baris:B$baris')
              .cellStyle = headerStyle;
        } else {
          final nilai = ringkasanData[i][1];

          if (nilai is num) {
            ringkasan
                .getRangeByIndex(baris, 2)
                .setNumber(nilai.toDouble());
          }
        }
      }

      ringkasan.getRangeByName('B9:B12').cellStyle = angkaStyle;

      ringkasan.getRangeByName('A17:D17').merge();

      ringkasan.getRangeByName('A17').setText(
        biayaLengkap
            ? 'Catatan: Perhitungan biaya menggunakan data pesanan.'
            : 'Catatan: Sebagian pesanan belum memiliki informasi biaya lengkap.',
      );

      ringkasan.getRangeByIndex(1, 1).columnWidth = 32;
      ringkasan.getRangeByIndex(1, 2).columnWidth = 25;

      // =================================================
      // SHEET 2: DETAIL TRANSAKSI
      // =================================================

      final headerDetail = [
        'Tanggal',
        'ID Transaksi',
        'ID Pesanan',
        'Nama Pelanggan',
        'Jenis Transaksi',
        'Pendapatan',
        'Biaya Operasional',
        'Pajak',
        'Laba Bersih',
        'Catatan',
      ];

      for (int i = 0; i < headerDetail.length; i++) {
        detail.getRangeByIndex(1, i + 1).setText(
          headerDetail[i],
        );
      }

      detail.getRangeByName('A1:J1').cellStyle = headerStyle;
      detail.getRangeByName('A1:J1').rowHeight = 30;

      for (int i = 0; i < transaksi.length; i++) {
        final doc = transaksi[i];
        final data = doc.data();

        final baris = i + 2;

        final tanggal = _tanggalTransaksi(data);
        final nominal = _angka(data['nominal']);

        final bagian = alokasi[doc.id];

        final biaya = bagian?['biaya'] ?? 0;
        final pajak = bagian?['pajak'] ?? 0;

        final laba = nominal - biaya - pajak;

        final pesananId =
            data['pesananId']?.toString() ?? '';

        final jenis =
            data['jenisTransaksi']?.toString() ?? '';

        detail.getRangeByIndex(baris, 1).setText(
          tanggal == null ? '-' : _tanggal(tanggal),
        );

        detail.getRangeByIndex(baris, 2).setText(doc.id);
        detail.getRangeByIndex(baris, 3).setText(pesananId);

        detail.getRangeByIndex(baris, 4).setText(
          data['namaTamu']?.toString() ?? '-',
        );

        detail.getRangeByIndex(baris, 5).setText(
          _jenisTransaksi(jenis),
        );

        detail.getRangeByIndex(baris, 6).setNumber(
          nominal.toDouble(),
        );

        detail.getRangeByIndex(baris, 7).setNumber(
          biaya.toDouble(),
        );

        detail.getRangeByIndex(baris, 8).setNumber(
          pajak.toDouble(),
        );

        detail.getRangeByIndex(baris, 9).setNumber(
          laba.toDouble(),
        );

        detail.getRangeByIndex(baris, 10).setText(
          data['catatan']?.toString() ?? '',
        );
      }

      if (transaksi.isNotEmpty) {
        final barisAkhir = transaksi.length + 1;

        detail.getRangeByName('F2:I$barisAkhir')
            .cellStyle = angkaStyle;
      }

      // Atur lebar kolom Detail Transaksi
      detail.getRangeByIndex(1, 1).columnWidth = 18;  // A: Tanggal
      detail.getRangeByIndex(1, 2).columnWidth = 25;  // B: ID Transaksi
      detail.getRangeByIndex(1, 3).columnWidth = 25;  // C: ID Pesanan
      detail.getRangeByIndex(1, 4).columnWidth = 25;  // D: Nama Pelanggan
      detail.getRangeByIndex(1, 5).columnWidth = 22;  // E: Jenis Transaksi
      detail.getRangeByIndex(1, 6).columnWidth = 20;  // F: Pendapatan
      detail.getRangeByIndex(1, 7).columnWidth = 20;  // G: Biaya Operasional
      detail.getRangeByIndex(1, 8).columnWidth = 20;  // H: Pajak
      detail.getRangeByIndex(1, 9).columnWidth = 20;  // I: Laba Bersih
      detail.getRangeByIndex(1, 10).columnWidth = 30; // J: Catatan

      // =================================================
      // SIMPAN DAN BAGIKAN EXCEL
      // =================================================

      final List<int> bytes = workbook.saveAsStream();

      workbook.dispose();
      workbook = null;

      final namaFile = semuaRiwayat
          ? 'Laporan_Keuangan_Semua_Riwayat.xlsx'
          : 'Laporan_Keuangan_${_jenisPeriode.name}_${_tanggalAcuan.year}_${_tanggalAcuan.month}_${_tanggalAcuan.day}.xlsx';

      final file = XFile.fromData(
        Uint8List.fromList(bytes),
        name: namaFile,
        mimeType:
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );

      if (!mounted) return;

      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          fileNameOverrides: [namaFile],
          subject: 'Laporan Keuangan Pokdarwis',
          text: semuaRiwayat
              ? 'Laporan seluruh riwayat transaksi keuangan.'
              : 'Laporan keuangan periode ${_labelPeriode()}.',
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengekspor Excel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      workbook?.dispose();

      if (mounted) {
        setState(() {
          _sedangEkspor = false;
        });
      }
    }
  }


  // =====================================================
  // TOMBOL EKSPOR
  // =====================================================

  Widget _tombolEkspor() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _sedangEkspor ? null : _pilihEkspor,
        icon: _sedangEkspor
            ? const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _ocean,
                ),
              )
            : const Icon(
                Icons.file_download_outlined,
                size: 20,
              ),
        label: Text(
          _sedangEkspor
              ? 'Menyiapkan Excel...'
              : 'Ekspor Excel',
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _ocean,
          backgroundColor: Colors.white,
          side: const BorderSide(color: _ocean),
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login terlebih dahulu.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: _transaksiStream(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Gagal memuat transaksi: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: _ocean,
                ),
              );
            }

            final semuaTransaksi = snapshot.data!.docs;

            final transaksiPeriode = semuaTransaksi.where(
              (doc) {
                final tanggal =
                    _tanggalTransaksi(doc.data());

                return tanggal != null &&
                    _sesuaiPeriode(tanggal);
              },
            ).toList();

            transaksiPeriode.sort((a, b) {
              final tanggalA =
                  _tanggalTransaksi(a.data())!;

              final tanggalB =
                  _tanggalTransaksi(b.data())!;

              return tanggalB.compareTo(tanggalA);
            });

            final totalPendapatan =
                transaksiPeriode.fold<int>(
              0,
              (total, doc) {
                return total +
                    _angka(doc.data()['nominal']);
              },
            );

            final volumeTransaksi = transaksiPeriode.length;

            final daftarPesanan = transaksiPeriode
                .map(
                  (doc) =>
                      doc.data()['pesananId']?.toString() ?? '',
                )
                .where((id) => id.isNotEmpty)
                .toSet();

            final jumlahPesanan = daftarPesanan.length;

            final jumlahTitikGrafik = switch (_jenisPeriode) {
              _JenisPeriode.harian => 24,
              _JenisPeriode.mingguan => 7,
              _JenisPeriode.bulanan =>
                DateTime(
                  _tanggalAcuan.year,
                  _tanggalAcuan.month + 1,
                  0,
                ).day,
            };

            final pendapatanPeriode =
                List<int>.filled(jumlahTitikGrafik, 0);

            for (final doc in transaksiPeriode) {
              final data = doc.data();
              final tanggal = _tanggalTransaksi(data);

              if (tanggal == null) continue;

              final index = switch (_jenisPeriode) {
                _JenisPeriode.harian => tanggal.hour,
                _JenisPeriode.mingguan =>
                  DateTime(
                    tanggal.year,
                    tanggal.month,
                    tanggal.day,
                  ).difference(_mulaiPeriode).inDays,
                _JenisPeriode.bulanan => tanggal.day - 1,
              };

              if (index >= 0 &&
                  index < pendapatanPeriode.length) {
                pendapatanPeriode[index] +=
                    _angka(data['nominal']);
              }
            }

            return StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _pesananStream(),
              builder: (context, pesananSnapshot) {
                if (pesananSnapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Gagal memuat data biaya pesanan: ${pesananSnapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                if (!pesananSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: _ocean,
                    ),
                  );
                }

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: _paketStream(),
                  builder: (context, paketSnapshot) {
                    if (paketSnapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Gagal memuat data paket: ${paketSnapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (!paketSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: _ocean,
                        ),
                      );
                    }

                    final paketById = {
                      for (final doc in paketSnapshot.data!.docs)
                        doc.id: doc.data(),
                    };

                    final pesananById = {
                      for (final doc in pesananSnapshot.data!.docs)
                        doc.id: doc.data(),
                    };

                    final pembayaranPerPesanan =
                        <String, int>{};

                    for (final doc in transaksiPeriode) {
                      final data = doc.data();

                      final id =
                          data['pesananId']?.toString() ?? '';

                      if (id.isEmpty) continue;

                      pembayaranPerPesanan[id] =
                          (pembayaranPerPesanan[id] ?? 0) +
                              _angka(data['nominal']);
                    }

                    var totalBiayaOperasional = 0;
                    var totalPajakPeriode = 0;

                    var biayaOperasionalLengkap = true;

                    for (final entry
                        in pembayaranPerPesanan.entries) {
                      final pesanan = pesananById[entry.key];

                      if (pesanan == null) continue;

                      final totalTagihan =
                          _angka(pesanan['totalTagihan']);

                      final dibayarPeriode = entry.value;

                      final proporsi = totalTagihan > 0
                          ? (dibayarPeriode / totalTagihan)
                              .clamp(0.0, 1.0)
                          : 0.0;

                      final biayaOperasionalPesanan =
                          _angka(
                        pesanan['totalBiayaOperasional'],
                      );

                      final totalModal =
                          _angka(pesanan['totalModal']);

                      int biayaDasar = 0;

                      if (biayaOperasionalPesanan > 0) {
                        biayaDasar = biayaOperasionalPesanan;
                      } else if (totalModal > 0) {
                        biayaDasar = totalModal;
                      } else {
                        final biayaPax = _angka(
                          pesanan['biayaOperasionalPerPax'],
                        );

                        final jumlahPeserta = _angka(
                          pesanan['jumlahOrang'],
                        );

                        biayaDasar = biayaPax * jumlahPeserta;

                        if (biayaDasar == 0) {
                          final paketId =
                              pesanan['paketId']?.toString() ?? '';

                          final paket = paketById[paketId];

                          final biayaPaketPax = _angka(
                            paket?['hargaOperasional'],
                          );

                          biayaDasar =
                              biayaPaketPax * jumlahPeserta;
                        }
                      }

                      if (biayaDasar > 0) {
                        totalBiayaOperasional +=
                            (biayaDasar * proporsi).round();
                      } else {
                        biayaOperasionalLengkap = false;
                      }

                      final pajakPesanan =
                          _angka(pesanan['pajak']);

                      totalPajakPeriode +=
                          (pajakPesanan * proporsi).round();
                    }

                    final labaBersih =
                        totalPendapatan -
                            totalBiayaOperasional -
                            totalPajakPeriode;

                    return Column(
                      children: [
                        _header(),

                        Expanded(
                          child: RefreshIndicator(
                            color: _ocean,
                            onRefresh: () async {
                              await FirebaseFirestore.instance
                                  .collection('transaksi_keuangan')
                                  .where(
                                    'ownerId',
                                    isEqualTo: _uid,
                                  )
                                  .get(
                                    const GetOptions(
                                      source: Source.server,
                                    ),
                                  );
                            },
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                18,
                                18,
                                25,
                              ),
                              children: [
                                _judulLaporan(),

                                const SizedBox(height: 12),

                                _filterPeriode(),

                                const SizedBox(height: 20),

                                _tabPendapatanTransaksi(),

                                const SizedBox(height: 17),

                                if (_tabAktif == 0) ...[
                                  _grafikPendapatan(
                                    pendapatanPeriode,
                                    totalPendapatan,
                                  ),

                                  const SizedBox(height: 18),

                                  _ringkasanKeuangan(
                                    totalPendapatan,
                                    volumeTransaksi,
                                    jumlahPesanan,
                                    totalBiayaOperasional,
                                    labaBersih,
                                    biayaOperasionalLengkap,
                                  ),

                                  const SizedBox(height: 18),

                                  _tombolEkspor(),

                                  const SizedBox(height: 15),
                                ] else ...[
                                  _ringkasanTransaksi(
                                    totalPendapatan,
                                    volumeTransaksi,
                                  ),

                                  const SizedBox(height: 15),

                                  _daftarTransaksi(
                                    transaksiPeriode,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar:
          const _BottomNavigationKeuangan(),
    );
  }

  // =====================================================
  // HEADER
  // =====================================================

  Widget _header() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.waves_rounded,
              color: _ocean,
              size: 29,
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Text(
              'Keuangan',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: _navy,
              ),
            ),
          ),

          const FotoProfilHeader(radius: 20),
        ],
      ),
    );
  }

  // =====================================================
  // JUDUL LAPORAN
  // =====================================================

  Widget _judulLaporan() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Laporan Keuangan',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: _navy,
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Pantau pendapatan dan aktivitas transaksi wisata.',
          style: TextStyle(
            fontSize: 12,
            color: _secondary,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // FILTER PERIODE
  // =====================================================

  Widget _filterPeriode() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFE7EFF5),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _bukaPilihanPeriode,
            child: Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _pale,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                color: _ocean,
              ),
            ),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: InkWell(
              onTap: _bukaPilihanPeriode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Periode ${_labelJenisPeriode()}',
                    style: const TextStyle(
                      color: _secondary,
                      fontSize: 10,
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    _labelPeriode(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _geserPeriode(-1),
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: _ocean,
            ),
          ),

          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: _bisaMaju
                ? () => _geserPeriode(1)
                : null,
            icon: Icon(
              Icons.chevron_right_rounded,
              color: _bisaMaju
                  ? _ocean
                  : Colors.grey.shade300,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TAB PENDAPATAN DAN TRANSAKSI
  // =====================================================

  Widget _tabPendapatanTransaksi() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F0F8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _tabItem('Pendapatan', 0),
          _tabItem('Transaksi', 1),
        ],
      ),
    );
  }

  Widget _tabItem(String judul, int index) {
    final aktif = _tabAktif == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _tabAktif = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: aktif ? _ocean : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            judul,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: aktif ? Colors.white : _secondary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // GRAFIK PENDAPATAN
  // =====================================================

  Widget _grafikPendapatan(
    List<int> data,
    int total,
  ) {
    final nilaiMaksimum = data.isEmpty
        ? 0
        : data.reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _dekorasiKartu(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Grafik Pendapatan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _navy,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            _labelPeriode(),
            style: const TextStyle(
              fontSize: 11,
              color: _secondary,
            ),
          ),

          const SizedBox(height: 15),

          Text(
            _rupiah(total),
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: _deep,
            ),
          ),

          const Text(
            'Total pendapatan pada periode ini',
            style: TextStyle(
              fontSize: 10,
              color: _secondary,
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 175,
            child: nilaiMaksimum == 0
                ? const Center(
                    child: Text(
                      'Belum ada pendapatan pada periode ini.',
                      style: TextStyle(
                        color: _secondary,
                        fontSize: 12,
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: _GrafikPendapatanPainter(
                      data: data,
                      warna: _ocean,
                      warnaGrid: const Color(0xFFE7EFF5),
                    ),
                    child: const SizedBox.expand(),
                  ),
          ),

          const SizedBox(height: 9),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _jenisPeriode == _JenisPeriode.harian
                    ? '00.00'
                    : '1',
                style: const TextStyle(
                  fontSize: 10,
                  color: _secondary,
                ),
              ),

              Text(
                _jenisPeriode == _JenisPeriode.harian
                    ? '12.00'
                    : _jenisPeriode == _JenisPeriode.mingguan
                        ? '4'
                        : '${(data.length / 2).round()}',
                style: const TextStyle(
                  fontSize: 10,
                  color: _secondary,
                ),
              ),

              Text(
                _jenisPeriode == _JenisPeriode.harian
                    ? '23.00'
                    : '${data.length}',
                style: const TextStyle(
                  fontSize: 10,
                  color: _secondary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 3),

          const Center(
            child: Text(
              'Tanggal / Jam',
              style: TextStyle(
                fontSize: 10,
                color: _secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // RINGKASAN KEUANGAN
  // =====================================================

  Widget _ringkasanKeuangan(
    int pendapatan,
    int volume,
    int jumlahPesanan,
    int biayaOperasional,
    int labaBersih,
    bool biayaOperasionalLengkap,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ringkasan Keuangan',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _navy,
          ),
        ),

        const SizedBox(height: 12),

        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.88,
          children: [
            _KartuRingkasan(
              judul: 'Pendapatan Kotor',
              nilai: _rupiah(pendapatan),
              catatan: 'Uang yang sudah diterima',
              ikon: Icons.account_balance_wallet_outlined,
            ),

            _KartuRingkasan(
              judul: 'Volume Transaksi',
              nilai: '$volume',
              catatan: 'Pembayaran tercatat',
              ikon: Icons.receipt_long_outlined,
            ),

            _KartuRingkasan(
              judul: 'Pesanan Wisata',
              nilai: '$jumlahPesanan',
              catatan: 'Pesanan dengan pembayaran',
              ikon: Icons.sailing_outlined,
            ),

            _KartuRingkasan(
              judul: 'Biaya Operasional',
              nilai: _rupiah(biayaOperasional),
              catatan: biayaOperasionalLengkap
                  ? 'Biaya operasional paket pada periode ini'
                  : 'Sebagian pesanan lama belum memiliki rincian biaya',
              ikon: Icons.payments_outlined,
            ),
          ],
        ),

        const SizedBox(height: 13),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                _deep,
                _ocean,
              ],
            ),
            borderRadius: BorderRadius.circular(19),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Laba Bersih',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 5),

                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _rupiah(labaBersih),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Pendapatan diterima dikurangi modal paket, add-on, dan pajak.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.trending_up_rounded,
                color: Colors.white,
                size: 34,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =====================================================
  // RINGKASAN TAB TRANSAKSI
  // =====================================================

  Widget _ringkasanTransaksi(
    int pendapatan,
    int volume,
  ) {
    return Row(
      children: [
        Expanded(
          child: _KartuRingkasan(
            judul: 'Total Pendapatan',
            nilai: _rupiah(pendapatan),
            catatan: 'Periode terpilih',
            ikon: Icons.payments_outlined,
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: _KartuRingkasan(
            judul: 'Transaksi',
            nilai: '$volume',
            catatan: 'Pembayaran tercatat',
            ikon: Icons.receipt_long_outlined,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // DAFTAR TRANSAKSI
  // =====================================================

  Widget _daftarTransaksi(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>
        transaksi,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: _dekorasiKartu(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Riwayat Transaksi',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _navy,
            ),
          ),

          const SizedBox(height: 9),

          if (transaksi.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      color: _secondary,
                      size: 40,
                    ),

                    SizedBox(height: 9),

                    Text(
                      'Belum ada transaksi pada periode ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _secondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...transaksi.map((doc) {
              final data = doc.data();

              final tanggal = _tanggalTransaksi(data);

              final jenis =
                  (data['jenisTransaksi'] ?? '').toString();

              final nominal = _angka(data['nominal']);

              return Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: Color(0xFFEAF0F5),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        color: _pale,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(
                        Icons.payments_outlined,
                        color: _ocean,
                      ),
                    ),

                    const SizedBox(width: 11),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            _jenisTransaksi(jenis),
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            '${data['namaTamu'] ?? '-'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _secondary,
                              fontSize: 11,
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            tanggal == null
                                ? 'Tanggal tidak tersedia'
                                : _tanggal(tanggal),
                            style: const TextStyle(
                              color: _secondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 7),

                    Text(
                      '+ ${_rupiah(nominal)}',
                      style: const TextStyle(
                        color: Color(0xFF16865B),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  // =====================================================
  // DEKORASI KARTU
  // =====================================================

  BoxDecoration _dekorasiKartu() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: const Color(0xFFEAF0F5),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 7,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

// =====================================================
// KARTU RINGKASAN
// =====================================================

class _KartuRingkasan extends StatelessWidget {
  final String judul;
  final String nilai;
  final String catatan;
  final IconData ikon;

  const _KartuRingkasan({
    required this.judul,
    required this.nilai,
    required this.catatan,
    required this.ikon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFEAF0F5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _pale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              ikon,
              color: _ocean,
              size: 23,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            judul,
            style: const TextStyle(
              color: _secondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 5),

          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              nilai,
              style: const TextStyle(
                color: _deep,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 4),

          Text(
            catatan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _secondary,
              fontSize: 8,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// GRAFIK BATANG
// =====================================================

class _GrafikPendapatanPainter extends CustomPainter {
  final List<int> data;
  final Color warna;
  final Color warnaGrid;

  _GrafikPendapatanPainter({
    required this.data,
    required this.warna,
    required this.warnaGrid,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    const kiri = 5.0;
    const kanan = 5.0;
    const atas = 8.0;
    const bawah = 5.0;

    final lebar = size.width - kiri - kanan;
    final tinggi = size.height - atas - bawah;

    final maksimum = data.reduce(
      (a, b) => a > b ? a : b,
    );

    if (maksimum <= 0) return;

    final paintGrid = Paint()
      ..color = warnaGrid
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = atas + (tinggi / 3) * i;

      canvas.drawLine(
        Offset(kiri, y),
        Offset(size.width - kanan, y),
        paintGrid,
      );
    }

    final jarak = lebar / data.length;

    final lebarBatang =
        (jarak * 0.55).clamp(2.0, 12.0);

    final paintBatang = Paint()
      ..shader = LinearGradient(
        colors: [
          warna,
          const Color(0xFF64B9E7),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(
        Rect.fromLTWH(
          0,
          atas,
          size.width,
          tinggi,
        ),
      );

    for (int i = 0; i < data.length; i++) {
      if (data[i] <= 0) continue;

      final tinggiBatang =
          (data[i] / maksimum) * tinggi;

      final x = kiri +
          (i * jarak) +
          (jarak - lebarBatang) / 2;

      final y = atas + tinggi - tinggiBatang;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x,
          y,
          lebarBatang,
          tinggiBatang,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(rect, paintBatang);
    }
  }

  @override
  bool shouldRepaint(
    covariant _GrafikPendapatanPainter oldDelegate,
  ) {
    return oldDelegate.data != data ||
        oldDelegate.warna != warna;
  }
}

// =====================================================
// NAVIGASI BAWAH
// =====================================================

class _BottomNavigationKeuangan extends StatelessWidget {
  const _BottomNavigationKeuangan();

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.grid_view_rounded, 'Beranda'),
      (Icons.inventory_2_outlined, 'Paket'),
      (Icons.assignment_outlined, 'Pesanan'),
      (
        Icons.account_balance_wallet_outlined,
        'Keuangan',
      ),
      (Icons.person_outline_rounded, 'Profil'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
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
            children: List.generate(
              items.length,
              (index) {
                final selected = index == 3;

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    if (index == 0) {
                      Navigator.pop(context);
                    } else if (index == 1) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PaketScreen(),
                        ),
                      );
                    } else if (index == 2) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PesananScreen(),
                        ),
                      );
                    } else if (index == 4) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfilScreen(),
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          items[index].$1,
                          size: 25,
                          color: selected
                              ? _ocean
                              : _secondary,
                        ),

                        const SizedBox(height: 4),

                        Text(
                          items[index].$2,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: selected
                                ? _ocean
                                : _secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
