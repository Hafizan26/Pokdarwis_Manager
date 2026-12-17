
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfilPokdarwisService {
  final FirebaseFirestore? _injectedFirestore;

  ProfilPokdarwisService({FirebaseFirestore? firestore})
      : _injectedFirestore = firestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  // Membuat Pokdarwis baru atau mengambil ID yang sudah ada.
  Future<String> buatAtauAmbilPokdarwis(User user) async {
    final penggunaRef =
        _firestore.collection('pengguna').doc(user.uid);

    final pokdarwisRef =
        _firestore.collection('pokdarwis').doc();

    return await _firestore.runTransaction<String>(
      (transaction) async {
        final penggunaSnapshot =
            await transaction.get(penggunaRef);

        if (penggunaSnapshot.exists) {
          final data = penggunaSnapshot.data();
          final idLama = data?['pokdarwisId'];

          if (idLama is String && idLama.isNotEmpty) {
            return idLama;
          }
        }

        transaction.set(pokdarwisRef, {
          'nama': user.displayName ?? '',
          'deskripsi': '',
          'alamat': '',
          'kelurahan': '',
          'kecamatan': '',
          'kota': '',
          'provinsi': '',
          'kodePos': '',
          'nomorTelepon': '',
          'email': user.email ?? '',
          'tahunBerdiri': 0,
          'nomorSK': '',
          'fotoUrl': '',
          'fotoNamaFile': '',
          'statusLegalitas': 'belum_dilengkapi',
          'ownerId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(
          penggunaRef,
          {
            'pokdarwisId': pokdarwisRef.id,
            'nama': user.displayName ?? '',
            'email': user.email ?? '',
            'role': 'pemilik',
            'status': 'aktif',
            'createdAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        return pokdarwisRef.id;
      },
    );
  }

  // Mengambil data profil Pokdarwis.
  Future<Map<String, dynamic>?> ambilDataPokdarwis(
    String pokdarwisId,
  ) async {
    final snapshot = await _firestore
        .collection('pokdarwis')
        .doc(pokdarwisId)
        .get();

    if (!snapshot.exists) {
      return null;
    }

    return snapshot.data();
  }

  // Memperbarui nama Pokdarwis dan nama pengguna.
  Future<void> perbaruiNamaPokdarwis({
    required String pokdarwisId,
    required String uid,
    required String nama,
  }) async {
    final batch = _firestore.batch();

    final pokdarwisRef =
        _firestore.collection('pokdarwis').doc(pokdarwisId);

    final penggunaRef =
        _firestore.collection('pengguna').doc(uid);

    batch.update(pokdarwisRef, {
      'nama': nama,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(penggunaRef, {
      'nama': nama,
    });

    await batch.commit();
  }
}
