/// Helper murni untuk perhitungan harga paket wisata, add-on, dan tagihan.
class KalkulatorHelper {
  const KalkulatorHelper._();

  /// Mengonversi nilai dinamis menjadi bilangan bulat, default 0 jika tidak valid.
  static int parseNumber(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  /// Memformat angka menjadi string mata uang Rupiah (contoh: `Rp 150.000`).
  static String formatRupiah(num value) {
    final rounded = value.round();
    final isNegative = rounded < 0;
    final s = rounded.abs().toString();
    final result = StringBuffer(isNegative ? '-Rp ' : 'Rp ');
    final start = s.length % 3;

    if (start > 0) {
      result.write(s.substring(0, start));
    }

    for (int i = start; i < s.length; i += 3) {
      if (i > 0) result.write('.');
      result.write(s.substring(i, i + 3));
    }

    return result.toString();
  }

  /// Mengecek apakah satuan add-on dihitung per orang (pax).
  static bool isPax(String satuan) {
    return satuan == 'Per Orang (Pax)';
  }

  /// Mengecek apakah tipe harga paket dihitung per grup rombongan.
  static bool isGroup(String tipHarga) {
    return tipHarga == 'Per Paket Grup Rombongan';
  }

  /// Menghitung rincian modal, laba, dan harga rekomendasi paket wisata.
  static Map<String, int> hitungKalkulasiPaket({
    required Map<String, dynamic> paket,
    required List<Map<String, dynamic>> addons,
    required Map<String, bool> addonSelected,
    required Map<String, int> addonQty,
    required int jumlahPeserta,
    required int marginPersen,
  }) {
    final hargaPokokDasar = parseNumber(paket['harga']);
    final biayaOperasional = parseNumber(paket['hargaOperasional']);
    final totalBiayaDasarPerPax = hargaPokokDasar + biayaOperasional;
    final modalPaket = totalBiayaDasarPerPax * jumlahPeserta;

    int modalAddon = 0;

    for (final addon in addons) {
      final id = (addon['id'] ?? '').toString();
      final selected = addonSelected[id] ?? false;
      if (!selected) continue;

      final harga = parseNumber(addon['harga']);
      final satuan = (addon['satuan'] ?? 'Per Orang (Pax)').toString();
      final qty = isPax(satuan) ? jumlahPeserta : (addonQty[id] ?? 1);

      modalAddon += harga * qty;
    }

    final totalModal = modalPaket + modalAddon;
    final labaPaket = (modalPaket * marginPersen / 100).round();
    final hargaRekomendasiTotal = modalPaket + labaPaket;
    final hargaRekomendasiPerPax =
        jumlahPeserta > 0 ? (hargaRekomendasiTotal / jumlahPeserta).round() : 0;

    return {
      'hargaPokokDasar': hargaPokokDasar,
      'biayaOperasional': biayaOperasional,
      'totalBiayaDasarPerPax': totalBiayaDasarPerPax,
      'modalPaket': modalPaket,
      'modalAddon': modalAddon,
      'totalModal': totalModal,
      'labaPaket': labaPaket,
      'hargaRekomendasiTotal': hargaRekomendasiTotal,
      'hargaRekomendasiPerPax': hargaRekomendasiPerPax,
      'omzet': hargaRekomendasiTotal,
    };
  }

  /// Menghitung subtotal, pajak, total tagihan, DP 50%, dan pelunasan pesanan.
  static Map<String, int> hitungRingkasanTagihan({
    required int hargaRekomendasiTotal,
    required int modalAddon,
    int persentasePajak = 11,
  }) {
    final subtotalTagihan = hargaRekomendasiTotal + modalAddon;
    final pajak = (subtotalTagihan * persentasePajak / 100).round();
    final totalTagihan = subtotalTagihan + pajak;
    final jumlahDp = (totalTagihan * 0.5).round();

    return {
      'subtotalTagihan': subtotalTagihan,
      'persentasePajak': persentasePajak,
      'pajak': pajak,
      'totalTagihan': totalTagihan,
      'jumlahDp': jumlahDp,
      'jumlahPelunasan': totalTagihan - jumlahDp,
    };
  }
}
