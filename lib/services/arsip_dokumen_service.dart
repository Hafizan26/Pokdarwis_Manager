import 'package:cloud_firestore/cloud_firestore.dart';

class ArsipDokumenService {
  final FirebaseFirestore? _injectedFirestore;

  ArsipDokumenService({FirebaseFirestore? firestore})
      : _injectedFirestore = firestore;

  FirebaseFirestore get _firestore =>
      _injectedFirestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('arsip_dokumen');

  static const String kategoriSkPembentukan = 'SK Pembentukan';

  static const List<String> daftarKategori = [
    kategoriSkPembentukan,
    'AD / ART',
    'Sertifikat',
    'Surat Resmi',
    'Arsip Lainnya',
  ];

  // ============================================================
  // 1. TAMBAH DOKUMEN ARSIP / SK PEMBENTUKAN
  // ============================================================

  Future<String> tambahArsip({
    required String pokdarwisId,
    required String ownerId,
    required String judul,
    required String kategori,
    String nomorDokumen = '',
    int tahunDokumen = 0,
    String keterangan = '',
    String fileUrl = '',
    String fileNama = '',
    String fileTipe = '',
  }) async {
    if (judul.trim().isEmpty) {
      throw Exception('Judul dokumen tidak boleh kosong.');
    }

    if (kategori.trim().isEmpty) {
      throw Exception('Kategori dokumen wajib dipilih.');
    }

    if (kategori == kategoriSkPembentukan &&
        nomorDokumen.trim().isEmpty) {
      throw Exception('Nomor SK Pembentukan wajib diisi.');
    }

    final docRef = _collection.doc();

    await docRef.set({
      'pokdarwisId': pokdarwisId,
      'ownerId': ownerId,
      'judul': judul.trim(),
      'kategori': kategori.trim(),
      'nomorDokumen': nomorDokumen.trim(),
      'tahunDokumen': tahunDokumen,
      'keterangan': keterangan.trim(),
      'fileUrl': fileUrl,
      'fileNama': fileNama,
      'fileTipe': fileTipe,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _sinkronkanSkKeProfil(
      pokdarwisId: pokdarwisId,
      ownerId: ownerId,
    );

    return docRef.id;
  }

  // ============================================================
  // 2. AMBIL DAFTAR DOKUMEN ARSIP & LEGALITAS
  // ============================================================

  Future<List<Map<String, dynamic>>> ambilDaftarArsip({
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection
        .where('pokdarwisId', isEqualTo: pokdarwisId)
        .where('ownerId', isEqualTo: ownerId)
        .get();

    final daftar = snapshot.docs.map((doc) {
      return {
        'id': doc.id,
        ...doc.data(),
      };
    }).toList();

    // Urutkan SK Pembentukan di paling atas, lalu terbaru di atas
    daftar.sort((a, b) {
      final katA = (a['kategori'] ?? '').toString();
      final katB = (b['kategori'] ?? '').toString();

      final isSkA = katA == kategoriSkPembentukan;
      final isSkB = katB == kategoriSkPembentukan;

      if (isSkA && !isSkB) return -1;
      if (!isSkA && isSkB) return 1;

      final waktuA = a['updatedAt'] ?? a['createdAt'];
      final waktuB = b['updatedAt'] ?? b['createdAt'];

      if (waktuA is Timestamp && waktuB is Timestamp) {
        return waktuB.compareTo(waktuA);
      }

      final judulA = (a['judul'] ?? '').toString().toLowerCase();
      final judulB = (b['judul'] ?? '').toString().toLowerCase();
      return judulA.compareTo(judulB);
    });

    return daftar;
  }

  // ============================================================
  // 3. AMBIL DETAIL DOKUMEN BERDASARKAN ID
  // ============================================================

  Future<Map<String, dynamic>?> ambilArsipById({
    required String arsipId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final snapshot = await _collection.doc(arsipId).get();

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
  // 4. PERBARUI DOKUMEN ARSIP / SK PEMBENTUKAN
  // ============================================================

  Future<void> perbaruiArsip({
    required String arsipId,
    required String pokdarwisId,
    required String ownerId,
    required String judul,
    required String kategori,
    required String nomorDokumen,
    required int tahunDokumen,
    required String keterangan,
    String? fileUrl,
    String? fileNama,
    String? fileTipe,
  }) async {
    if (judul.trim().isEmpty) {
      throw Exception('Judul dokumen tidak boleh kosong.');
    }

    if (kategori.trim().isEmpty) {
      throw Exception('Kategori dokumen wajib dipilih.');
    }

    if (kategori == kategoriSkPembentukan &&
        nomorDokumen.trim().isEmpty) {
      throw Exception('Nomor SK Pembentukan wajib diisi.');
    }

    final docRef = _collection.doc(arsipId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Dokumen arsip tidak ditemukan.');
    }

    final dataLama = snapshot.data();

    if (dataLama == null ||
        dataLama['pokdarwisId'] != pokdarwisId ||
        dataLama['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke dokumen ini.');
    }

    final dataUpdate = <String, dynamic>{
      'judul': judul.trim(),
      'kategori': kategori.trim(),
      'nomorDokumen': nomorDokumen.trim(),
      'tahunDokumen': tahunDokumen,
      'keterangan': keterangan.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (fileUrl != null) {
      dataUpdate['fileUrl'] = fileUrl;
    }

    if (fileNama != null) {
      dataUpdate['fileNama'] = fileNama;
    }

    if (fileTipe != null) {
      dataUpdate['fileTipe'] = fileTipe;
    }

    await docRef.update(dataUpdate);

    await _sinkronkanSkKeProfil(
      pokdarwisId: pokdarwisId,
      ownerId: ownerId,
    );
  }

  // ============================================================
  // 5. HAPUS DOKUMEN ARSIP
  // ============================================================

  Future<void> hapusArsip({
    required String arsipId,
    required String pokdarwisId,
    required String ownerId,
  }) async {
    final docRef = _collection.doc(arsipId);
    final snapshot = await docRef.get();

    if (!snapshot.exists) {
      throw Exception('Dokumen arsip tidak ditemukan.');
    }

    final data = snapshot.data();

    if (data == null ||
        data['pokdarwisId'] != pokdarwisId ||
        data['ownerId'] != ownerId) {
      throw Exception('Anda tidak memiliki akses ke dokumen ini.');
    }

    await docRef.delete();

    await _sinkronkanSkKeProfil(
      pokdarwisId: pokdarwisId,
      ownerId: ownerId,
    );
  }

  // ============================================================
  // 6. SINKRONKAN NOMOR SK & STATUS LEGALITAS KE PROFIL POKDARWIS
  // ============================================================

  Future<void> _sinkronkanSkKeProfil({
    required String pokdarwisId,
    required String ownerId,
  }) async {
    try {
      final daftar = await ambilDaftarArsip(
        pokdarwisId: pokdarwisId,
        ownerId: ownerId,
      );

      final daftarSk = daftar
          .where(
            (item) =>
                (item['kategori'] ?? '') == kategoriSkPembentukan,
          )
          .toList();

      final pokdarwisRef =
          _firestore.collection('pokdarwis').doc(pokdarwisId);

      if (daftarSk.isNotEmpty) {
        final skUtama = daftarSk.first;
        final nomorSk =
            (skUtama['nomorDokumen'] ?? '').toString().trim();

        await pokdarwisRef.update({
          'nomorSK': nomorSk,
          'statusLegalitas':
              nomorSk.isNotEmpty ? 'terverifikasi' : 'belum_dilengkapi',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await pokdarwisRef.update({
          'nomorSK': '',
          'statusLegalitas': 'belum_dilengkapi',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Abaikan kegagalan sinkronisasi sekunder agar proses simpan arsip utama tetap berhasil.
    }
  }
}
