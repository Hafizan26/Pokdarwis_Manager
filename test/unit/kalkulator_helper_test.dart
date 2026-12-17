import 'package:flutter_test/flutter_test.dart';
import 'package:pokdarwis_manager/utils/kalkulator_helper.dart';

void main() {
  group('KalkulatorHelper.parseNumber', () {
    test('mengembalikan nilai int langsung saat input bertipe num', () {
      // Arrange
      const input = 150000.7;

      // Act
      final hasil = KalkulatorHelper.parseNumber(input);

      // Assert
      expect(hasil, equals(150000));
    });

    test('mengonversi string angka yang valid menjadi int', () {
      // Arrange
      const input = '25000';

      // Act
      final hasil = KalkulatorHelper.parseNumber(input);

      // Assert
      expect(hasil, equals(25000));
    });

    test('mengembalikan 0 saat input null atau bukan angka', () {
      // Arrange
      const inputInvalid = 'abc';

      // Act
      final hasilNull = KalkulatorHelper.parseNumber(null);
      final hasilInvalid = KalkulatorHelper.parseNumber(inputInvalid);

      // Assert
      expect(hasilNull, equals(0));
      expect(hasilInvalid, equals(0));
    });
  });

  group('KalkulatorHelper.formatRupiah', () {
    test('memformat angka 0 menjadi Rp 0', () {
      // Arrange
      const nilai = 0;

      // Act
      final hasil = KalkulatorHelper.formatRupiah(nilai);

      // Assert
      expect(hasil, equals('Rp 0'));
    });

    test('memformat ribuan dan ratusan ribu dengan pemisah titik', () {
      // Arrange
      const nilai = 150000;

      // Act
      final hasil = KalkulatorHelper.formatRupiah(nilai);

      // Assert
      expect(hasil, equals('Rp 150.000'));
    });

    test('memformat angka jutaan dengan benar', () {
      // Arrange
      const nilai = 1250000;

      // Act
      final hasil = KalkulatorHelper.formatRupiah(nilai);

      // Assert
      expect(hasil, equals('Rp 1.250.000'));
    });
  });

  group('KalkulatorHelper.isPax dan isGroup', () {
    test('isPax bernilai true hanya untuk Per Orang (Pax)', () {
      expect(KalkulatorHelper.isPax('Per Orang (Pax)'), isTrue);
      expect(KalkulatorHelper.isPax('Per Unit'), isFalse);
    });

    test('isGroup bernilai true hanya untuk Per Paket Grup Rombongan', () {
      expect(KalkulatorHelper.isGroup('Per Paket Grup Rombongan'), isTrue);
      expect(KalkulatorHelper.isGroup('Per Orang (Pax)'), isFalse);
    });
  });

  group('KalkulatorHelper.hitungKalkulasiPaket', () {
    test('menghitung modal, laba, dan harga rekomendasi tanpa add-on', () {
      // Arrange
      final paket = {
        'harga': 100000,
        'hargaOperasional': 20000,
      };

      // Act
      final hasil = KalkulatorHelper.hitungKalkulasiPaket(
        paket: paket,
        addons: const [],
        addonSelected: const {},
        addonQty: const {},
        jumlahPeserta: 5,
        marginPersen: 20,
      );

      // Assert
      expect(hasil['totalBiayaDasarPerPax'], equals(120000));
      expect(hasil['modalPaket'], equals(600000));
      expect(hasil['modalAddon'], equals(0));
      expect(hasil['labaPaket'], equals(120000));
      expect(hasil['hargaRekomendasiTotal'], equals(720000));
      expect(hasil['hargaRekomendasiPerPax'], equals(144000));
    });

    test('menghitung modal add-on pax dan non-pax hanya untuk yang dipilih', () {
      // Arrange
      final paket = {'harga': 50000, 'hargaOperasional': 0};
      final addons = [
        {
          'id': 'a1',
          'harga': 10000,
          'satuan': 'Per Orang (Pax)',
        },
        {
          'id': 'a2',
          'harga': 50000,
          'satuan': 'Per Unit',
        },
        {
          'id': 'a3',
          'harga': 99000,
          'satuan': 'Per Unit',
        },
      ];
      final addonSelected = {'a1': true, 'a2': true, 'a3': false};
      final addonQty = {'a2': 2};

      // Act
      final hasil = KalkulatorHelper.hitungKalkulasiPaket(
        paket: paket,
        addons: addons,
        addonSelected: addonSelected,
        addonQty: addonQty,
        jumlahPeserta: 4,
        marginPersen: 10,
      );

      // Assert
      // a1: 10.000 * 4 = 40.000; a2: 50.000 * 2 = 100.000; a3 tidak dipilih
      expect(hasil['modalAddon'], equals(140000));
      expect(hasil['modalPaket'], equals(200000));
      expect(hasil['totalModal'], equals(340000));
      expect(hasil['labaPaket'], equals(20000));
    });

    test('mengembalikan hargaRekomendasiPerPax 0 saat jumlahPeserta 0', () {
      // Arrange
      final paket = {'harga': 100000, 'hargaOperasional': 25000};

      // Act
      final hasil = KalkulatorHelper.hitungKalkulasiPaket(
        paket: paket,
        addons: const [],
        addonSelected: const {},
        addonQty: const {},
        jumlahPeserta: 0,
        marginPersen: 0,
      );

      // Assert
      expect(hasil['modalPaket'], equals(0));
      expect(hasil['hargaRekomendasiPerPax'], equals(0));
    });
  });

  group('KalkulatorHelper.hitungRingkasanTagihan', () {
    test('menghitung subtotal, pajak 11%, total tagihan, DP 50%, dan pelunasan',
        () {
      // Arrange
      const hargaRekomendasiTotal = 800000;
      const modalAddon = 200000;

      // Act
      final ringkasan = KalkulatorHelper.hitungRingkasanTagihan(
        hargaRekomendasiTotal: hargaRekomendasiTotal,
        modalAddon: modalAddon,
      );

      // Assert
      expect(ringkasan['subtotalTagihan'], equals(1000000));
      expect(ringkasan['pajak'], equals(110000));
      expect(ringkasan['totalTagihan'], equals(1110000));
      expect(ringkasan['jumlahDp'], equals(555000));
      expect(ringkasan['jumlahPelunasan'], equals(555000));
    });
  });
}
