import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokdarwis_manager/services/anggota_service.dart';

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockQuery extends Mock implements Query<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late MockFirebaseFirestore mockFirestore;
  late MockCollectionReference mockCollection;
  late MockDocumentReference mockDocRef;
  late AnggotaService service;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockCollection = MockCollectionReference();
    mockDocRef = MockDocumentReference();

    when(() => mockFirestore.collection('anggota')).thenReturn(mockCollection);
    service = AnggotaService(firestore: mockFirestore);
  });

  group('AnggotaService.tambahAnggota', () {
    test('melempar Exception jika nama anggota kosong', () async {
      // Act & Assert
      await expectLater(
        () => service.tambahAnggota(
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
          nama: '   ',
          peran: 'Pemandu Wisata',
          jenisKelamin: 'Laki-laki',
          nomorTelepon: '08123456789',
          alamat: 'Desa Wisata',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockCollection.doc());
    });

    test('melempar Exception jika peran anggota kosong', () async {
      // Act & Assert
      await expectLater(
        () => service.tambahAnggota(
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
          nama: 'Budi Santoso',
          peran: '',
          jenisKelamin: 'Laki-laki',
          nomorTelepon: '08123456789',
          alamat: 'Desa Wisata',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockCollection.doc());
    });

    test('menyimpan dokumen baru dan mengembalikan ID saat input valid',
        () async {
      // Arrange
      when(() => mockCollection.doc()).thenReturn(mockDocRef);
      when(() => mockDocRef.id).thenReturn('anggota-123');
      when(() => mockDocRef.set(any())).thenAnswer((_) async {});

      // Act
      final id = await service.tambahAnggota(
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
        nama: '  Budi Santoso  ',
        peran: 'Pemandu Wisata',
        jenisKelamin: 'Laki-laki',
        nomorTelepon: '08123456789',
        alamat: 'Tanjungpinang',
      );

      // Assert
      expect(id, equals('anggota-123'));
      verify(() => mockDocRef.set(any())).called(1);
    });
  });

  group('AnggotaService.ambilDaftarAnggota', () {
    test('mengurutkan daftar anggota berdasarkan nama A-Z', () async {
      // Arrange
      final queryPokdarwis = MockQuery();
      final queryOwner = MockQuery();
      final querySnapshot = MockQuerySnapshot();
      final doc1 = MockQueryDocumentSnapshot();
      final doc2 = MockQueryDocumentSnapshot();

      when(
        () => mockCollection.where('pokdarwisId', isEqualTo: 'pkd-1'),
      ).thenReturn(queryPokdarwis);
      when(
        () => queryPokdarwis.where('ownerId', isEqualTo: 'owner-1'),
      ).thenReturn(queryOwner);
      when(() => queryOwner.get()).thenAnswer((_) async => querySnapshot);

      when(() => doc1.id).thenReturn('2');
      when(() => doc1.data()).thenReturn({'nama': 'Zaki'});
      when(() => doc2.id).thenReturn('1');
      when(() => doc2.data()).thenReturn({'nama': 'Andi'});
      when(() => querySnapshot.docs).thenReturn([doc1, doc2]);

      // Act
      final daftar = await service.ambilDaftarAnggota(
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
      );

      // Assert
      expect(daftar.length, equals(2));
      expect(daftar.first['nama'], equals('Andi'));
      expect(daftar.last['nama'], equals('Zaki'));
    });
  });

  group('AnggotaService.ambilAnggotaById & ubahStatusAnggota', () {
    test('mengembalikan null jika ownerId tidak cocok (isolasi tenant)',
        () async {
      // Arrange
      final snapshot = MockDocumentSnapshot();
      when(() => mockCollection.doc('a1')).thenReturn(mockDocRef);
      when(() => mockDocRef.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn({
        'pokdarwisId': 'pkd-1',
        'ownerId': 'owner-lain',
        'nama': 'Rina',
      });

      // Act
      final hasil = await service.ambilAnggotaById(
        anggotaId: 'a1',
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
      );

      // Assert
      expect(hasil, isNull);
    });

    test('ubahStatusAnggota melempar Exception jika status tidak valid',
        () async {
      // Act & Assert
      await expectLater(
        () => service.ubahStatusAnggota(
          anggotaId: 'a1',
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
          status: 'dihapus',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockCollection.doc(any()));
    });

    test('ubahStatusAnggota memperbarui status saat valid dan pemilik cocok',
        () async {
      // Arrange
      final snapshot = MockDocumentSnapshot();
      when(() => mockCollection.doc('a1')).thenReturn(mockDocRef);
      when(() => mockDocRef.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn({
        'pokdarwisId': 'pkd-1',
        'ownerId': 'owner-1',
      });
      when(() => mockDocRef.update(any())).thenAnswer((_) async {});

      // Act
      await service.ubahStatusAnggota(
        anggotaId: 'a1',
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
        status: 'nonaktif',
      );

      // Assert
      verify(() => mockDocRef.update(any())).called(1);
    });
  });

  group('AnggotaService.perbaruiAnggota & hapusAnggota', () {
    test('perbaruiAnggota memperbarui data saat valid dan pemilik cocok',
        () async {
      // Arrange
      final snapshot = MockDocumentSnapshot();
      when(() => mockCollection.doc('a1')).thenReturn(mockDocRef);
      when(() => mockDocRef.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn({
        'pokdarwisId': 'pkd-1',
        'ownerId': 'owner-1',
      });
      when(() => mockDocRef.update(any())).thenAnswer((_) async {});

      // Act
      await service.perbaruiAnggota(
        anggotaId: 'a1',
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
        nama: 'Budi Update',
        peran: 'Nakhoda Kapal',
        jenisKelamin: 'Laki-laki',
        nomorTelepon: '08123456789',
        alamat: 'Bintan',
        tahunBergabung: 2022,
      );

      // Assert
      verify(() => mockDocRef.update(any())).called(1);
    });

    test('hapusAnggota melempar Exception jika data tidak ditemukan',
        () async {
      // Arrange
      final snapshot = MockDocumentSnapshot();
      when(() => mockCollection.doc('a999')).thenReturn(mockDocRef);
      when(() => mockDocRef.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(false);

      // Act & Assert
      await expectLater(
        () => service.hapusAnggota(
          anggotaId: 'a999',
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockDocRef.delete());
    });

    test('hapusAnggota menghapus dokumen jika pemilik cocok', () async {
      // Arrange
      final snapshot = MockDocumentSnapshot();
      when(() => mockCollection.doc('a1')).thenReturn(mockDocRef);
      when(() => mockDocRef.get()).thenAnswer((_) async => snapshot);
      when(() => snapshot.exists).thenReturn(true);
      when(() => snapshot.data()).thenReturn({
        'pokdarwisId': 'pkd-1',
        'ownerId': 'owner-1',
      });
      when(() => mockDocRef.delete()).thenAnswer((_) async {});

      // Act
      await service.hapusAnggota(
        anggotaId: 'a1',
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
      );

      // Assert
      verify(() => mockDocRef.delete()).called(1);
    });
  });
}
