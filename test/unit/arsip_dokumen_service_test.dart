import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokdarwis_manager/services/arsip_dokumen_service.dart';

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// ignore: subtype_of_sealed_class
class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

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
  late ArsipDokumenService service;

  setUp(() {
    mockFirestore = MockFirebaseFirestore();
    mockCollection = MockCollectionReference();

    when(() => mockFirestore.collection('arsip_dokumen'))
        .thenReturn(mockCollection);
    service = ArsipDokumenService(firestore: mockFirestore);
  });

  group('ArsipDokumenService.tambahArsip (Validasi)', () {
    test('melempar Exception jika judul dokumen kosong', () async {
      await expectLater(
        () => service.tambahArsip(
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
          judul: ' ',
          kategori: 'AD / ART',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockCollection.doc());
    });

    test('melempar Exception jika kategori SK Pembentukan tanpa nomorDokumen',
        () async {
      await expectLater(
        () => service.tambahArsip(
          pokdarwisId: 'pkd-1',
          ownerId: 'owner-1',
          judul: 'SK Pokdarwis Bahari',
          kategori: ArsipDokumenService.kategoriSkPembentukan,
          nomorDokumen: '',
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => mockCollection.doc());
    });
  });

  group('ArsipDokumenService.ambilDaftarArsip', () {
    test('memprioritaskan SK Pembentukan di urutan paling atas', () async {
      // Arrange
      final queryPokdarwis = MockQuery();
      final queryOwner = MockQuery();
      final snapshot = MockQuerySnapshot();
      final docLain = MockQueryDocumentSnapshot();
      final docSk = MockQueryDocumentSnapshot();

      when(
        () => mockCollection.where('pokdarwisId', isEqualTo: 'pkd-1'),
      ).thenReturn(queryPokdarwis);
      when(
        () => queryPokdarwis.where('ownerId', isEqualTo: 'owner-1'),
      ).thenReturn(queryOwner);
      when(() => queryOwner.get()).thenAnswer((_) async => snapshot);

      when(() => docLain.id).thenReturn('d1');
      when(() => docLain.data()).thenReturn({
        'judul': 'Sertifikat Kebersihan',
        'kategori': 'Sertifikat',
      });
      when(() => docSk.id).thenReturn('d2');
      when(() => docSk.data()).thenReturn({
        'judul': 'SK Resmi',
        'kategori': ArsipDokumenService.kategoriSkPembentukan,
      });
      when(() => snapshot.docs).thenReturn([docLain, docSk]);

      // Act
      final daftar = await service.ambilDaftarArsip(
        pokdarwisId: 'pkd-1',
        ownerId: 'owner-1',
      );

      // Assert
      expect(
        daftar.first['kategori'],
        equals(ArsipDokumenService.kategoriSkPembentukan),
      );
      expect(daftar.last['kategori'], equals('Sertifikat'));
    });
  });
}
