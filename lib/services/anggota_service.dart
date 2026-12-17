import 'package:cloud_firestore/cloud_firestore.dart';

class AnggotaService {
  final FirebaseFirestore? _injectedFirestore;

  AnggotaService({FirebaseFirestore? firestore})
      : _injectedFirestore = firestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('anggota');

  // ============================================================
  // 1. TAMBAH ANGGOTA
  // ============================================================

  Future<String> tambahAnggota({
    required String pokdarwisId,
    required String ownerId,
    required String nama,
    required String peran,
    required String jenisKelamin,
    required String nomorTelepon,
    required String alamat,
    int tahunBergabung = 0,
    String fotoUrl = '',
    String fotoNamaFile = '',
  }) async {
    if (nama.trim().isEmpty) {
      throw Exception('Nama anggota tidak boleh kosong.');
    }

    if (peran.trim().isEmpty) {
      throw Exception('Peran/bidang anggota tidak boleh kosong.');
    }

    final docRef = _collection.doc();

    await docRef.set({
      'pokdarwisId': pokdarwisId,
      'ownerId': ownerId,
      'nama': nama.trim(),
      'peran': peran.trim(),
      'jenisKelamin': jenisKelamin,
      'nomorTelepon': nomorTelepon.trim(),
      'alamat': alamat.trim(),
      'tahunBergabung': tahunBergabung,
      'fotoUrl': fotoUrl,
      'fotoNamaFile': fotoNamaFile,
      'status': 'aktif',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // ============================================================
  // 2. AMBIL DAFTAR ANGGOTA
  // ============================================================

  Future<List<Map<String, dynamic>>> ambilDaftarAnggota({
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection
        .where('pokdarwisId', isEqualTo: pokdarwisId)
        .where('ownerId', isEqualTo: ownerId)
        .get();

    final daftarAnggota = snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();

    // Urutkan berdasarkan nama A-Z
    daftarAnggota.sort((a, b) {
      final namaA = (a['nama'] ?? '').toString().toLowerCase();
      final namaB = (b['nama'] ?? '').toString().toLowerCase();

      return namaA.compareTo(namaB);
    });

    return daftarAnggota;
  }

  // ============================================================
  // 3. AMBIL DETAIL ANGGOTA BERDASARKAN ID
  // ============================================================

  Future<Map<String, dynamic>?> ambilAnggotaById({
    required String anggotaId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection.doc(anggotaId).get();

    if (!snapshot.exists) {
      return null;
    }

    final data = snapshot.data();

    if (data == null) {
      return null;
    }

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
  // 4. PERBARUI DATA ANGGOTA
  // ============================================================

  Future<void> perbaruiAnggota({
    required String anggotaId,
    required String pokdarwisId,
    required String ownerId,
    required String nama,
    required String peran,
    required String jenisKelamin,
    required String nomorTelepon,
    required String alamat,
    int? tahunBergabung,
    String? fotoUrl,
    String? fotoNamaFile,
  }) async {
    if (nama.trim().isEmpty) {
      throw Exception('Nama anggota tidak boleh kosong.');
    }

    if (peran.trim().isEmpty) {
      throw Exception('Peran/bidang anggota tidak boleh kosong.');
    }

    final docRef = _collection.doc(anggotaId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data anggota tidak ditemukan.');
    }

    final dataLama = snapshot.data();

    if (dataLama == null ||
        dataLama['pokdarwisId'] != pokdarwisId ||
        dataLama['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke data ini.');
    }

    final dataUpdate = <String, dynamic>{
      'nama': nama.trim(),
      'peran': peran.trim(),
      'jenisKelamin': jenisKelamin,
      'nomorTelepon': nomorTelepon.trim(),
      'alamat': alamat.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (tahunBergabung != null) {
      dataUpdate['tahunBergabung'] = tahunBergabung;
    }

    if (fotoUrl != null) {
      dataUpdate['fotoUrl'] = fotoUrl;
    }

    if (fotoNamaFile != null) {
      dataUpdate['fotoNamaFile'] = fotoNamaFile;
    }

    await docRef.update(dataUpdate);
  }

  // ============================================================
  // 5. HAPUS ANGGOTA
  // ============================================================

  Future<void> hapusAnggota({
    required String anggotaId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final docRef = _collection.doc(anggotaId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data anggota tidak ditemukan.');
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
  // 6. UBAH STATUS ANGGOTA
  // ============================================================

  Future<void> ubahStatusAnggota({
    required String anggotaId,
    required String pokdarwisId,
    required String ownerId,
    required String status,
  }) async {
    if (status != 'aktif' && status != 'nonaktif') {
      throw Exception('Status anggota tidak valid.');
    }

    final docRef = _collection.doc(anggotaId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Data anggota tidak ditemukan.');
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
