
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../utils/kalkulator_helper.dart';
import '../utils/ui_helper.dart';

// =======================================================
// WARNA
// =======================================================

const Color _ocean = Color(0xFF087EAB);
const Color _pale = Color(0xFFE8F4FF);
const Color _navy = Color(0xFF163B50);
const Color _sub = Color(0xFF66808D);

const String _kPesananCol = 'pesanan';

// =======================================================
// DETAIL PESANAN SCREEN
// =======================================================

class DetailPesananScreen extends StatefulWidget {
  final String docId;

  const DetailPesananScreen({
    super.key,
    required this.docId,
  });

  @override
  State<DetailPesananScreen> createState() =>
      _DetailPesananScreenState();
}

class _DetailPesananScreenState extends State<DetailPesananScreen> {
  bool _loading = false;

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _pesananRef =>
      FirebaseFirestore.instance
          .collection(_kPesananCol)
          .doc(widget.docId);

  // =====================================================
  // HELPER
  // =====================================================

  int _angka(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _rupiah(int value) {
    final angka = value.toString();
    final hasil = StringBuffer();

    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        hasil.write('.');
      }
      hasil.write(angka[i]);
    }

    return 'Rp ${hasil.toString()}';
  }

  String _tanggal(dynamic value) {
    if (value is! Timestamp) return '-';

    final date = value.toDate();

    const bulan = [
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

    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  String _labelStatus(dynamic value) {
    switch (value.toString()) {
      case 'baru':
        return 'Baru - Menunggu DP';
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return value.toString();
    }
  }

  String _labelPembayaran(dynamic value) {
    switch (value.toString()) {
      case 'belum_bayar':
        return 'Belum Dibayar';
      case 'dp_dibayar':
        return 'DP Sudah Dibayar';
      case 'lunas':
        return 'Lunas';
      default:
        return value.toString();
    }
  }

  // =====================================================
  // BAGIKAN INVOICE PDF
  // =====================================================

  
  
  Future<void> _bagikanInvoice(
    Map<String, dynamic> data,
  ) async {
    try {
      // =====================================================
      // DATA PESANAN
      // =====================================================

      final nomor = (data['nomorPesanan'] ?? '-').toString();
      final nama = (data['namaTamu'] ?? '-').toString();
      final telepon = (data['teleponTamu'] ?? '-').toString();
      final paket = (data['namaPaket'] ?? '-').toString();

      final jumlahOrang = _angka(data['jumlahOrang']);
      final total = _angka(data['totalTagihan']);
      final dibayar = _angka(data['totalDibayar']);

      final sisa = (total - dibayar).clamp(0, total);

      final belumBayar = dibayar <= 0;
      final sudahLunas = total > 0 && dibayar >= total;

      final tanggal = _tanggal(data['tanggal']);
      final catatan = (data['catatan'] ?? '').toString();

      final status = _labelStatus(
        data['status'] ?? 'baru',
      );

      final statusBayar = _labelPembayaran(
        sudahLunas
            ? 'lunas'
            : dibayar > 0
                ? 'dp_dibayar'
                : 'belum_bayar',
      );

      // =====================================================
      // DATA ADD-ON
      // =====================================================

      final addonList = data['addonList'] is List
          ? data['addonList'] as List
          : [];

      num hargaAddonTotal = 0;

      final List<Map<String, dynamic>> rincianAddon = [];

      for (final item in addonList) {
        if (item is! Map) continue;

        final namaAddon = (
          item['nama'] ??
          item['namaAddon'] ??
          'Add-on'
        ).toString();

        final jumlahAddon = _angka(item['jumlah'] ?? 1);

        final hargaSatuan = _angka(
          item['hargaSatuan'] ?? item['harga'],
        );

        final subtotalAddon = _angka(
          item['subtotal'] ??
              item['totalHarga'] ??
              (hargaSatuan * jumlahAddon),
        );

        hargaAddonTotal += subtotalAddon;

        rincianAddon.add({
          'nama': namaAddon,
          'jumlah': jumlahAddon,
          'subtotal': subtotalAddon,
        });
      }

      // =====================================================
      // SUBTOTAL, PAJAK, DAN TOTAL
      // =====================================================

      final pajak = _angka(data['pajak']);

      final persentasePajak = _angka(
        data['persentasePajak'],
      );

      // Subtotal dari data pesanan.
      // Jika tidak tersedia, hitung dari total dikurangi pajak.
      final subtotalTagihan = _angka(
        data['subtotalTagihan'],
      ) > 0
          ? _angka(data['subtotalTagihan'])
          : total - pajak;

      // Harga paket dihitung dari subtotal dikurangi seluruh add-on.
      // Cara ini tetap bekerja jika harga paket tidak disimpan
      // sebagai field terpisah di Firestore.
      final hargaPaketTotal =
          (subtotalTagihan - hargaAddonTotal).clamp(0, subtotalTagihan);

      final pdf = pw.Document();

      // =====================================================
      // WARNA INVOICE
      // =====================================================

      final warnaBiru = PdfColor(
        8 / 255,
        126 / 255,
        171 / 255,
      );

      final warnaBiruGelap = PdfColor(
        0 / 255,
        101 / 255,
        145 / 255,
      );

      final warnaBiruMuda = PdfColor(
        232 / 255,
        244 / 255,
        255 / 255,
      );

      final warnaAbu = PdfColors.grey700;

      // =====================================================
      // FORMAT RUPIAH
      // =====================================================

      String formatRupiah(num angka) => KalkulatorHelper.formatRupiah(angka);

      // =====================================================
      // WIDGET INFORMASI
      // =====================================================

      pw.Widget informasi(
        String label,
        String value,
      ) {
        return pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(
                width: 85,
                child: pw.Text(
                  label,
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: warnaAbu,
                  ),
                ),
              ),
              pw.Text(
                ': ',
                style: const pw.TextStyle(fontSize: 9),
              ),
              pw.Expanded(
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      // =====================================================
      // WIDGET JUDUL BAGIAN
      // =====================================================

      pw.Widget judulBagian(String judul) {
        return pw.Padding(
          padding: const pw.EdgeInsets.only(
            top: 18,
            bottom: 8,
          ),
          child: pw.Text(
            judul,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: warnaBiruGelap,
            ),
          ),
        );
      }

      // =====================================================
      // WIDGET TOTAL PEMBAYARAN
      // =====================================================

      pw.Widget barisTotal(
        String label,
        String nilai, {
        bool tebal = false,
        double ukuran = 9,
        PdfColor? warna,
      }) {
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  label,
                  style: pw.TextStyle(
                    fontSize: ukuran,
                    fontWeight: tebal
                        ? pw.FontWeight.bold
                        : pw.FontWeight.normal,
                    color: warna ?? PdfColors.black,
                  ),
                ),
              ),
              pw.Text(
                nilai,
                style: pw.TextStyle(
                  fontSize: ukuran,
                  fontWeight: tebal
                      ? pw.FontWeight.bold
                      : pw.FontWeight.normal,
                  color: warna ?? PdfColors.black,
                ),
              ),
            ],
          ),
        );
      }

      // =====================================================
      // MEMBUAT PDF
      // =====================================================

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),

          build: (context) => [
            // =================================================
            // HEADER INVOICE
            // =================================================

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'POKDARWIS MANAGER',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: warnaBiruGelap,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Kelola Wisata, Majukan Bersama',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: warnaAbu,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Layanan Pengelolaan Wisata Bahari',
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: warnaAbu,
                      ),
                    ),
                  ],
                ),

                pw.Container(
                  width: 55,
                  height: 55,
                  decoration: pw.BoxDecoration(
                    color: warnaBiruMuda,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      'PM',
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: warnaBiruGelap,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 25),

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
              decoration: pw.BoxDecoration(
                color: warnaBiruGelap,
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'INVOICE',
                    style: pw.TextStyle(
                      fontSize: 23,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    nomor,
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // =================================================
            // INFORMASI PELANGGAN DAN INVOICE
            // =================================================

            pw.SizedBox(height: 22),

            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'TAGIHAN KEPADA',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: warnaBiruGelap,
                        ),
                      ),
                      pw.SizedBox(height: 9),

                      pw.Text(
                        nama,
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),

                      pw.SizedBox(height: 5),

                      pw.Text(
                        telepon,
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: warnaAbu,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(width: 20),

                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      informasi('No. Invoice', nomor),
                      informasi('Tanggal Wisata', tanggal),
                      informasi('Status Pesanan', status),
                      informasi('Pembayaran', statusBayar),
                    ],
                  ),
                ),
              ],
            ),

            // =================================================
            // DETAIL PESANAN
            // =================================================

            judulBagian('RINCIAN PESANAN'),

            pw.Table(
              border: pw.TableBorder.all(
                color: PdfColors.grey300,
                width: 0.5,
              ),
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(5),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                // HEADER TABEL
                pw.TableRow(
                  decoration: pw.BoxDecoration(
                    color: warnaBiruGelap,
                  ),
                  children: [
                    for (final judul in [
                      'QTY',
                      'DESKRIPSI',
                      'JUMLAH',
                    ])
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(9),
                        child: pw.Text(
                          judul,
                          textAlign: judul == 'DESKRIPSI'
                              ? pw.TextAlign.left
                              : pw.TextAlign.center,
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                  ],
                ),

                // BARIS PAKET WISATA
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(9),
                      child: pw.Text(
                        jumlahOrang.toString(),
                        textAlign: pw.TextAlign.center,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),

                    pw.Padding(
                      padding: const pw.EdgeInsets.all(9),
                      child: pw.Text(
                        paket,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),

                    pw.Padding(
                      padding: const pw.EdgeInsets.all(9),
                      child: pw.Text(
                        formatRupiah(hargaPaketTotal),
                        textAlign: pw.TextAlign.right,
                        style: const pw.TextStyle(fontSize: 9),
                      ),
                    ),
                  ],
                ),

                // BARIS ADD-ON
                ...rincianAddon.map((item) {
                  return pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(9),
                        child: pw.Text(
                          item['jumlah'].toString(),
                          textAlign: pw.TextAlign.center,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),

                      pw.Padding(
                        padding: const pw.EdgeInsets.all(9),
                        child: pw.Text(
                          '${item['nama']} (Add-on)',
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),

                      pw.Padding(
                        padding: const pw.EdgeInsets.all(9),
                        child: pw.Text(
                          formatRupiah(item['subtotal']),
                          textAlign: pw.TextAlign.right,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),

            // =================================================
            // CATATAN
            // =================================================

            if (catatan.isNotEmpty) ...[
              pw.SizedBox(height: 12),

              pw.Text(
                'CATATAN',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: warnaBiruGelap,
                ),
              ),

              pw.SizedBox(height: 4),

              pw.Text(
                catatan,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],

            // =================================================
            // SUBTOTAL, PAJAK, DAN TOTAL
            // =================================================

            pw.SizedBox(height: 18),

            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 250,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: warnaBiruMuda,
                  borderRadius: pw.BorderRadius.circular(5),
                ),
                child: pw.Column(
                  children: [
                    barisTotal(
                      'Subtotal',
                      formatRupiah(subtotalTagihan),
                    ),

                    barisTotal(
                      'Pajak (${persentasePajak > 0 ? persentasePajak.toStringAsFixed(0) : '0'}%)',
                      formatRupiah(pajak),
                    ),

                    pw.Divider(
                      color: warnaBiru,
                      thickness: 1,
                    ),

                    barisTotal(
                      'TOTAL KESELURUHAN',
                      formatRupiah(total),
                      tebal: true,
                      ukuran: 12,
                      warna: warnaBiruGelap,
                    ),
                  ],
                ),
              ),
            ),

            // =================================================
            // RINCIAN PEMBAYARAN
            // =================================================

            judulBagian('RINCIAN PEMBAYARAN'),

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: PdfColors.grey300,
                ),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                children: [
                  if (belumBayar) ...[
                    barisTotal(
                      'Total Tagihan',
                      formatRupiah(total),
                    ),

                    pw.Divider(color: PdfColors.grey400),

                    barisTotal(
                      'Total yang Harus Dibayar',
                      formatRupiah(total),
                      tebal: true,
                    ),

                    pw.SizedBox(height: 8),

                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: warnaBiruMuda,
                        borderRadius: pw.BorderRadius.circular(5),
                      ),
                      child: pw.Text(
                        'Pembayaran dapat dilakukan dengan DP 50% dan dilunaskan pada hari pelaksanaan wisata.',
                        style: pw.TextStyle(
                          fontSize: 9,
                          color: warnaBiruGelap,
                        ),
                      ),
                    ),
                  ] else if (!sudahLunas) ...[
                    barisTotal(
                      'Total Tagihan',
                      formatRupiah(total),
                    ),

                    barisTotal(
                      'Jumlah Sudah Dibayar',
                      formatRupiah(dibayar),
                    ),

                    pw.Divider(color: PdfColors.grey400),

                    barisTotal(
                      'Sisa Pembayaran',
                      formatRupiah(sisa),
                      tebal: true,
                      warna: warnaBiruGelap,
                    ),

                    pw.SizedBox(height: 8),

                    barisTotal(
                      'Status Pembayaran',
                      statusBayar,
                      tebal: true,
                    ),
                  ] else ...[
                    barisTotal(
                      'Total Tagihan',
                      formatRupiah(total),
                    ),

                    barisTotal(
                      'Total Sudah Dibayar',
                      formatRupiah(dibayar),
                      tebal: true,
                    ),

                    pw.SizedBox(height: 10),

                    pw.Container(
                      width: double.infinity,
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.green50,
                        borderRadius: pw.BorderRadius.circular(5),
                        border: pw.Border.all(
                          color: PdfColors.green300,
                        ),
                      ),
                      child: pw.Center(
                        child: pw.Text(
                          'PEMBAYARAN LUNAS',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.green800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // =================================================
            // FOOTER
            // =================================================

            pw.SizedBox(height: 30),

            pw.Divider(
              color: PdfColors.grey300,
            ),

            pw.SizedBox(height: 8),

            pw.Center(
              child: pw.Text(
                'Terima kasih telah memilih layanan wisata kami.',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 9,
                  color: warnaAbu,
                ),
              ),
            ),

            pw.SizedBox(height: 4),

            pw.Center(
              child: pw.Text(
                'POKDARWIS MANAGER',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: warnaBiruGelap,
                ),
              ),
            ),
          ],
        ),
      );

      // =====================================================
      // SIMPAN DAN BAGIKAN PDF
      // =====================================================

      final bytes = await pdf.save();

      await Printing.sharePdf(
        bytes: bytes,
        filename: 'Invoice_$nomor.pdf',
      );
    } catch (e) {
      if (!mounted) return;

      UiHelper.showSnackBar(
        context,
        'Gagal membuat invoice PDF: $e',
        backgroundColor: Colors.red,
      );
    }
  }

  // =====================================================
  // CATAT PEMBAYARAN DP 50%
  // =====================================================

  
  Future<void> _catatDP(
    Map<String, dynamic> data,
  ) async {
    final total = _angka(data['totalTagihan']);
    final dibayar = _angka(data['totalDibayar']);

    if (total <= 0 || dibayar > 0) return;

    final pembayaran = (total * 0.5).round();

    final setuju = await _konfirmasi(
      judul: 'Catat Pembayaran DP 50%',
      pesan: 'Catat pembayaran DP sebesar ${_rupiah(pembayaran)}?',
      tombol: 'Konfirmasi DP',
    );

    if (!setuju || !mounted) return;

    await _jalankanUpdate(() async {
      // Siapkan dokumen transaksi dengan ID baru.
      final transaksiRef = FirebaseFirestore.instance
          .collection('transaksi_keuangan')
          .doc();

      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(_pesananRef);

          if (!snapshot.exists) {
            throw Exception('Pesanan tidak ditemukan.');
          }

          final current = snapshot.data()!;

          if (current['ownerId'] != _uid) {
            throw Exception(
              'Anda tidak memiliki akses ke pesanan ini.',
            );
          }

          if (current['status'] == 'dibatalkan') {
            throw Exception('Pesanan sudah dibatalkan.');
          }

          if (current['status'] == 'selesai') {
            throw Exception('Pesanan sudah selesai.');
          }

          final totalSaatIni = _angka(
            current['totalTagihan'],
          );

          final dibayarSaatIni = _angka(
            current['totalDibayar'],
          );

          if (totalSaatIni <= 0) {
            throw Exception('Total tagihan tidak valid.');
          }

          if (dibayarSaatIni > 0) {
            throw Exception('DP sudah dibayarkan sebelumnya.');
          }

          final jumlahDP = (totalSaatIni * 0.5).round();
          final sisaBaru = totalSaatIni - jumlahDP;

          // Perbarui pesanan.
          transaction.update(_pesananRef, {
            'dpPersen': 50,
            'totalDibayar': jumlahDP,
            'sisaPembayaran': sisaBaru,
            'statusPembayaran': 'dp_dibayar',
            'tanggalBayarTerakhir': FieldValue.serverTimestamp(),
            'status': 'diproses',
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Catat pemasukan DP.
          transaction.set(transaksiRef, {
            'ownerId': _uid,
            'pesananId': widget.docId,
            'nomorPesanan': current['nomorPesanan'] ?? '-',
            'namaTamu': current['namaTamu'] ?? '-',
            'jenisTransaksi': 'dp',
            'nominal': jumlahDP,
            'tanggalTransaksi': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          });
        },
      );
    });
  }

  // =====================================================
  // SELESAIKAN PESANAN DAN CATAT PELUNASAN
  // =====================================================

  Future<void> _selesaikanPesanan(
    Map<String, dynamic> data,
  ) async {
    final total = _angka(data['totalTagihan']);
    final dibayar = _angka(data['totalDibayar']);
    final sisa = (total - dibayar).clamp(0, total);

    final pesan = sisa > 0
        ? 'Pesanan akan diselesaikan dengan mencatat sisa pembayaran sebesar ${_rupiah(sisa)}. Setelah itu, total pembayaran menjadi ${_rupiah(total)} dan status pembayaran menjadi Lunas.'
        : 'Pembayaran sudah lunas. Apakah Anda ingin menyelesaikan pesanan ini?';

    final setuju = await _konfirmasi(
      judul: 'Selesaikan Pesanan',
      pesan: pesan,
      tombol: 'Selesaikan Pesanan',
    );

    if (!setuju || !mounted) return;

    await _jalankanUpdate(() async {
      // Siapkan dokumen transaksi baru.
      final transaksiRef = FirebaseFirestore.instance
          .collection('transaksi_keuangan')
          .doc();

      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(_pesananRef);

          if (!snapshot.exists) {
            throw Exception('Pesanan tidak ditemukan.');
          }

          final current = snapshot.data()!;

          if (current['ownerId'] != _uid) {
            throw Exception(
              'Anda tidak memiliki akses ke pesanan ini.',
            );
          }

          if (current['status'] == 'dibatalkan') {
            throw Exception('Pesanan sudah dibatalkan.');
          }

          if (current['status'] == 'selesai') {
            throw Exception('Pesanan sudah selesai.');
          }

          final totalSaatIni = _angka(
            current['totalTagihan'],
          );

          final dibayarSaatIni = _angka(
            current['totalDibayar'],
          );

          if (totalSaatIni <= 0) {
            throw Exception('Total tagihan tidak valid.');
          }

          final sisaSaatIni = (
            totalSaatIni - dibayarSaatIni
          ).clamp(0, totalSaatIni);

          final totalDibayarBaru =
              dibayarSaatIni + sisaSaatIni;

          // Perbarui status pesanan.
          transaction.update(_pesananRef, {
            'totalDibayar': totalDibayarBaru,
            'sisaPembayaran': 0,
            'statusPembayaran': 'lunas',
            'tanggalBayarTerakhir': FieldValue.serverTimestamp(),
            'status': 'selesai',
            'tanggalSelesai': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // Catat transaksi jika masih ada uang yang diterima.
          if (sisaSaatIni > 0) {
            transaction.set(transaksiRef, {
              'ownerId': _uid,
              'pesananId': widget.docId,
              'nomorPesanan': current['nomorPesanan'] ?? '-',
              'namaTamu': current['namaTamu'] ?? '-',
              'jenisTransaksi': dibayarSaatIni > 0
                  ? 'pelunasan'
                  : 'pembayaran_lunas',
              'nominal': sisaSaatIni,
              'tanggalTransaksi': FieldValue.serverTimestamp(),
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
        },
      );
    });
  }

  // =====================================================
  // BATALKAN PESANAN
  // =====================================================

  Future<void> _batalkanPesanan() async {
    final setuju = await _konfirmasi(
      judul: 'Batalkan Pesanan',
      pesan: 'Apakah Anda yakin ingin membatalkan pesanan ini?',
      tombol: 'Batalkan Pesanan',
    );

    if (!setuju || !mounted) return;

    await _jalankanUpdate(() async {
      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(_pesananRef);

          if (!snapshot.exists) {
            throw Exception('Pesanan tidak ditemukan.');
          }

          final current = snapshot.data()!;

          if (current['ownerId'] != _uid) {
            throw Exception(
              'Anda tidak memiliki akses ke pesanan ini.',
            );
          }

          if (current['status'] == 'selesai') {
            throw Exception(
              'Pesanan yang sudah selesai tidak dapat dibatalkan.',
            );
          }

          if (current['status'] == 'dibatalkan') {
            throw Exception('Pesanan sudah dibatalkan.');
          }

          transaction.update(_pesananRef, {
            'status': 'dibatalkan',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        },
      );
    });
  }

  // =====================================================
  // DIALOG KONFIRMASI
  // =====================================================

  Future<bool> _konfirmasi({
    required String judul,
    required String pesan,
    required String tombol,
  }) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(judul),
            content: Text(pesan),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Kembali'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _ocean,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: Text(tombol),
              ),
            ],
          ),
        ) ??
        false;
  }

  // =====================================================
  // JALANKAN UPDATE
  // =====================================================

  Future<void> _jalankanUpdate(
    Future<void> Function() aksi,
  ) async {
    if (_loading) return;

    setState(() => _loading = true);

    try {
      await aksi();

      if (!mounted) return;

      UiHelper.showSnackBar(
        context,
        'Data pesanan berhasil diperbarui.',
        backgroundColor: Colors.green,
      );
    } catch (e) {
      if (!mounted) return;

      UiHelper.showSnackBar(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        backgroundColor: Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // =====================================================
  // BARIS INFORMASI
  // =====================================================

  Widget _baris(
    String label,
    String value, {
    bool tebal = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              style: const TextStyle(
                fontSize: 13,
                color: _sub,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 13,
                color: _navy,
                fontWeight: tebal
                    ? FontWeight.bold
                    : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // KARTU INFORMASI
  // =====================================================

  Widget _kartu({
    required String judul,
    required IconData icon,
    required Widget isi,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE7EFF5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: _ocean,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                judul,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _navy,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          isi,
        ],
      ),
    );
  }

  // =====================================================
  // TOMBOL
  // =====================================================

  Widget _tombol({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    Color warna = _ocean,
    bool outline = false,
  }) {
    return SizedBox(
      width: double.infinity,
      child: outline
          ? OutlinedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
              style: OutlinedButton.styleFrom(
                foregroundColor: warna,
                side: BorderSide(color: warna),
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
              ),
            )
          : ElevatedButton.icon(
              onPressed: onPressed,
              icon: Icon(icon),
              label: Text(label),
              style: ElevatedButton.styleFrom(
                backgroundColor: warna,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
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
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      appBar: AppBar(
        title: const Text(
          'Detail Pesanan',
          style: TextStyle(
            color: _navy,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _navy,
        elevation: 0,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _pesananRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: _ocean,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Gagal memuat data: ${snapshot.error}',
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text('Pesanan tidak ditemukan.'),
            );
          }

          final data = snapshot.data!.data()!;

          if (_uid.isEmpty || data['ownerId'] != _uid) {
            return const Center(
              child: Text(
                'Anda tidak memiliki akses ke pesanan ini.',
              ),
            );
          }

          // DATA PESANAN
          final nomor =
              (data['nomorPesanan'] ?? '-').toString();

          final namaTamu =
              (data['namaTamu'] ?? '-').toString();

          final telepon =
              (data['teleponTamu'] ?? '-').toString();

          final namaPaket =
              (data['namaPaket'] ?? '-').toString();

          final jumlahOrang =
              _angka(data['jumlahOrang']);

          final total =
              _angka(data['totalTagihan']);

          final dp = _angka(
            data['jumlahDP'] ?? (total * 0.5).round(),
          );

          final dibayar =
              _angka(data['totalDibayar']);

          final sisa = (total - dibayar).clamp(0, total);

          final status =
              (data['status'] ?? 'baru').toString();

          final sudahDibatalkan =
              status == 'dibatalkan';

          final sudahSelesai =
              status == 'selesai';

          final sudahLunas =
              total > 0 && dibayar >= total;

          final statusBayarTampil = sudahLunas
              ? 'lunas'
              : dibayar > 0
                  ? 'dp_dibayar'
                  : 'belum_bayar';

          final addonList = data['addonList'] is List
              ? data['addonList'] as List
              : [];

          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // INFORMASI PESANAN
                  _kartu(
                    judul: 'Informasi Pesanan',
                    icon: Icons.receipt_long_outlined,
                    isi: Column(
                      children: [
                        _baris(
                          'Nomor Pesanan',
                          nomor,
                          tebal: true,
                        ),
                        _baris(
                          'Tanggal Wisata',
                          _tanggal(data['tanggal']),
                        ),
                        _baris(
                          'Status Pesanan',
                          _labelStatus(status),
                        ),
                        _baris(
                          'Status Pembayaran',
                          _labelPembayaran(statusBayarTampil),
                        ),
                      ],
                    ),
                  ),

                  // DATA PELANGGAN
                  _kartu(
                    judul: 'Data Pelanggan',
                    icon: Icons.person_outline_rounded,
                    isi: Column(
                      children: [
                        _baris('Nama Tamu', namaTamu),
                        _baris('Nomor Telepon', telepon),
                      ],
                    ),
                  ),

                  // DETAIL WISATA
                  _kartu(
                    judul: 'Detail Wisata',
                    icon: Icons.sailing_outlined,
                    isi: Column(
                      children: [
                        _baris('Paket Wisata', namaPaket),
                        _baris(
                          'Jumlah Peserta',
                          '$jumlahOrang orang',
                        ),

                        const SizedBox(height: 8),

                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Add-on',
                            style: TextStyle(
                              color: _sub,
                              fontSize: 13,
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        if (addonList.isEmpty)
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Tidak ada add-on',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          ...addonList.map((item) {
                            if (item is Map) {
                              final nama =
                                  item['nama'] ??
                                      item['namaAddon'] ??
                                      'Add-on';

                              final jumlah =
                                  item['jumlah'] ?? 1;

                              final harga = _angka(
                                item['subtotal'] ??
                                    item['totalHarga'] ??
                                    item['harga'],
                              );

                              return _baris(
                                '$nama ($jumlah)',
                                _rupiah(harga),
                              );
                            }

                            return _baris(
                              'Add-on',
                              item.toString(),
                            );
                          }),

                        if ((data['catatan'] ?? '')
                            .toString()
                            .isNotEmpty)
                          _baris(
                            'Catatan',
                            data['catatan'].toString(),
                          ),
                      ],
                    ),
                  ),

                  // RINCIAN PEMBAYARAN
                  _kartu(
                    judul: 'Rincian Pembayaran',
                    icon: Icons.account_balance_wallet_outlined,
                    isi: Column(
                      children: [
                        _baris(
                          'Total Tagihan',
                          _rupiah(total),
                        ),
                        _baris(
                          'DP 50%',
                          _rupiah(dp),
                        ),
                        _baris(
                          'Total Dibayar',
                          _rupiah(dibayar),
                        ),

                        const Divider(height: 20),

                        _baris(
                          'Sisa Pembayaran',
                          _rupiah(sisa),
                          tebal: true,
                        ),

                        const SizedBox(height: 10),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: total <= 0
                                ? 0
                                : (dibayar / total).clamp(0.0, 1.0),
                            minHeight: 9,
                            backgroundColor: _pale,
                            color: sudahLunas
                                ? Colors.green
                                : _ocean,
                          ),
                        ),

                        const SizedBox(height: 7),

                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            total <= 0
                                ? '0%'
                                : '${((dibayar / total) * 100).clamp(0, 100).toStringAsFixed(0)}% terbayar',
                            style: const TextStyle(
                              fontSize: 11,
                              color: _sub,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // BAGIKAN INVOICE PDF
                  _tombol(
                    label: 'Bagikan Invoice PDF',
                    icon: Icons.picture_as_pdf_outlined,
                    onPressed: _loading
                        ? null
                        : () => _bagikanInvoice(data),
                    outline: true,
                  ),

                  const SizedBox(height: 14),

                  // DP DAN SELESAIKAN PESANAN
                  if (!sudahDibatalkan && !sudahSelesai)
                    Row(
                      children: [
                        if (dibayar <= 0) ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _loading
                                  ? null
                                  : () => _catatDP(data),
                              icon: const Icon(
                                Icons.payments_outlined,
                                size: 18,
                              ),
                              label: const Text(
                                'DP 50%',
                                textAlign: TextAlign.center,
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _ocean,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(30),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],

                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _loading
                                ? null
                                : () => _selesaikanPesanan(data),
                            icon: const Icon(
                              Icons.check_circle_outline,
                              size: 18,
                            ),
                            label: const Text(
                              'Selesaikan',
                              textAlign: TextAlign.center,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                  // BATALKAN PESANAN
                  if (!sudahDibatalkan && !sudahSelesai) ...[
                    const SizedBox(height: 12),

                    _tombol(
                      label: 'Batalkan Pesanan',
                      icon: Icons.cancel_outlined,
                      onPressed: _loading ? null : _batalkanPesanan,
                      warna: Colors.red,
                      outline: true,
                    ),
                  ],

                  // STATUS AKHIR PESANAN
                  if (sudahSelesai || sudahDibatalkan)
                    Container(
                      margin: const EdgeInsets.only(
                        top: 12,
                        bottom: 24,
                      ),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: sudahSelesai
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            sudahSelesai
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: sudahSelesai
                                ? Colors.green
                                : Colors.red,
                          ),

                          const SizedBox(width: 9),

                          Expanded(
                            child: Text(
                              sudahSelesai
                                  ? 'Pesanan telah selesai.'
                                  : 'Pesanan telah dibatalkan.',
                              style: TextStyle(
                                color: sudahSelesai
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 30),
                ],
              ),

              // LOADING OVERLAY
              if (_loading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.12),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: _ocean,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
