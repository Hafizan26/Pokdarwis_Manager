
import 'package:cloud_firestore/cloud_firestore.dart';

class PengurusService {
  final FirebaseFirestore? _injectedFirestore;

  PengurusService({FirebaseFirestore? firestore})
      : _injectedFirestore = firestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('pengurus');

  // ============================================================
  // 1. TAMBAH PENGURUS
  // ============================================================

  Future<String> tambahPengurus({
    required String pokdarwisId,
    required String ownerId,
    required String nama,
    required String jabatan,
    required String jenisKelamin,
    required String nomorTelepon,
    required String alamat,
    String fotoUrl = '',
    String fotoNamaFile = '',
  }) async {
    if (nama.trim().isEmpty) {
      throw Exception('Nama pengurus tidak boleh kosong.');
    }

    if (jabatan.trim().isEmpty) {
      throw Exception('Jabatan pengurus tidak boleh kosong.');
    }

    final docRef = _collection.doc();

    await docRef.set({
      'pokdarwisId': pokdarwisId,
      'ownerId': ownerId,
      'nama': nama.trim(),
      'jabatan': jabatan.trim(),
      'jenisKelamin': jenisKelamin,
      'nomorTelepon': nomorTelepon.trim(),
      'alamat': alamat.trim(),
      'fotoUrl': fotoUrl,
      'fotoNamaFile': fotoNamaFile,
      'status': 'aktif',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // ============================================================
  // 2. AMBIL DAFTAR PENGURUS
  // ============================================================

  Future<List<Map<String, dynamic>>> ambilDaftarPengurus({
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection
        .where('pokdarwisId', isEqualTo: pokdarwisId)
        .where('ownerId', isEqualTo: ownerId)
        .get();

    final daftarPengurus = snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();

    // Urutkan berdasarkan nama
    daftarPengurus.sort((a, b) {
      final namaA = (a['nama'] ?? '').toString().toLowerCase();
      final namaB = (b['nama'] ?? '').toString().toLowerCase();

      return namaA.compareTo(namaB);
    });

    return daftarPengurus;
  }

  // ============================================================
  // 3. AMBIL DETAIL PENGURUS BERDASARKAN ID
  // ============================================================

  Future<Map<String, dynamic>?> ambilPengurusById({
    required String pengurusId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection.doc(pengurusId).get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null) {
      return null;
    }

    // Memastikan pengurus milik organisasi yang benar
    if (data['pokdarwisId'] != pokdarwisId ||
        data['ownerId'] != ownerId) {
      return null;
    }

    return {
      'id': snapshot.id,
      ...data,
    };
  }

  // ============================================================
  // 4. PERBARUI DATA PENGURUS
  // ============================================================

  Future<void> perbaruiPengurus({
    required String pengurusId,
    required String pokdarwisId,
    required String ownerId,
    required String nama,
    required String jabatan,
    required String jenisKelamin,
    required String nomorTelepon,
    required String alamat,
    String? fotoUrl,
    String? fotoNamaFile,
  }) async {
    if (nama.trim().isEmpty) {
      throw Exception('Nama pengurus tidak boleh kosong.');
    }

    if (jabatan.trim().isEmpty) {
      throw Exception('Jabatan pengurus tidak boleh kosong.');
    }

    final docRef = _collection.doc(pengurusId);

    // Periksa kepemilikan dokumen terlebih dahulu
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data pengurus tidak ditemukan.');
    }

    final dataLama = snapshot.data();

    if (dataLama == null ||
        dataLama['pokdarwisId'] != pokdarwisId ||
        dataLama['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke data ini.');
    }

    final dataUpdate = <String, dynamic>{
      'nama': nama.trim(),
      'jabatan': jabatan.trim(),
      'jenisKelamin': jenisKelamin,
      'nomorTelepon': nomorTelepon.trim(),
      'alamat': alamat.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Foto diperbarui hanya jika nilai diberikan
    if (fotoUrl != null) {
      dataUpdate['fotoUrl'] = fotoUrl;
    }

    if (fotoNamaFile != null) {
      dataUpdate['fotoNamaFile'] = fotoNamaFile;
    }

    await docRef.update(dataUpdate);
  }

  // ============================================================
  // 5. HAPUS PENGURUS
  // ============================================================

  Future<void> hapusPengurus({
    required String pengurusId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final docRef = _collection.doc(pengurusId);

    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data pengurus tidak ditemukan.');
    }

    final data = snapshot.data();

    if (data == null ||
        data['pokdarwisId'] != pokdarwisId ||
        data['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke data ini.');
    }

    await docRef.delete();
  }

  // ============================================================
  // 6. UBAH STATUS PENGURUS
  // ============================================================

  Future<void> ubahStatusPengurus({
    required String pengurusId,
    required String pokdarwisId,
    required String ownerId,
    required String status,
  }) async {
    if (status != 'aktif' && status != 'nonaktif') {
      throw Exception('Status pengurus tidak valid.');
    }

    final docRef = _collection.doc(pengurusId);

    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data pengurus tidak ditemukan.');
    }

    final data = snapshot.data();

    if (data == null ||
        data['pokdarwisId'] != pokdarwisId ||
        data['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke data ini.');
    }

    await docRef.update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
