
import 'package:flutter/material.dart';
import 'paket_screen.dart';
import 'pesanan_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'detail_pesanan_screen.dart';
import 'keuangan_screen.dart';
import 'profil_screen.dart';
import '../services/profil_pokdarwis_service.dart';
import '../utils/kalkulator_helper.dart';
import '../widgets/bahari_logo.dart';
import '../widgets/foto_avatar_xampp.dart';

const Color oceanBlue = Color(0xFF087EAB);
const Color deepBlue = Color(0xFF006591);
const Color paleBlue = Color(0xFFE8F4FF);
const Color pageBackground = Color(0xFFF4F9FF);
const Color navyText = Color(0xFF163B50);
const Color secondaryText = Color(0xFF66808D);


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProfilPokdarwisService _profilService = ProfilPokdarwisService();

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _pesananStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _profilStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _paketStream;

  @override
  void initState() {
    super.initState();
    _pesananStream = FirebaseFirestore.instance
        .collection('pesanan')
        .where('ownerId', isEqualTo: _uid)
        .orderBy('createdAt', descending: true)
        .snapshots();
    _profilStream = FirebaseFirestore.instance
        .collection('pokdarwis')
        .where('ownerId', isEqualTo: _uid)
        .limit(1)
        .snapshots();
    _paketStream = FirebaseFirestore.instance
        .collection('paket_wisata')
        .where('ownerId', isEqualTo: _uid)
        .snapshots();
    _pastikanProfilAda();
  }

  Future<void> _pastikanProfilAda() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await _profilService.buatAtauAmbilPokdarwis(user);
    } catch (_) {
      // Abaikan jika gagal inisialisasi di latar belakang.
    }
  }

  Future<void> _bukaProfil() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilScreen()),
    );

    if (mounted) {
      setState(() {});
    }
  }

  int _angka(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _rupiah(int value) => KalkulatorHelper.formatRupiah(value);

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Silakan login terlebih dahulu.')),
      );
    }

    return Scaffold(
      backgroundColor: pageBackground,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _pesananStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text('Gagal memuat pesanan: ${snapshot.error}'),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: oceanBlue),
              );
            }

            final semuaPesanan = snapshot.data!.docs;

            // Pesanan yang tidak dibatalkan.
            final pesananAktif = semuaPesanan.where((doc) {
              return doc.data()['status'] != 'dibatalkan';
            }).toList();

            // Pendapatan hanya dari uang yang benar-benar diterima.
            final pendapatan = pesananAktif.fold<int>(
              0,
              (total, doc) {
                return total + _angka(doc.data()['totalDibayar']);
              },
            );

            // Jumlah seluruh pesanan, termasuk yang dibatalkan.
            final jumlahPesanan = semuaPesanan.length;

            // Transaksi dihitung jika pesanan sudah selesai
            // atau sudah memiliki pembayaran (termasuk DP).
            final jumlahTransaksi = semuaPesanan.where((doc) {
              final data = doc.data();

              final totalDibayar = _angka(data['totalDibayar']);
              final status = data['status'] ?? '';

              return totalDibayar > 0 || status == 'selesai';
            }).length;

            // Riwayat berisi pesanan DP, lunas, dan selesai.
            final riwayat = pesananAktif.where((doc) {
              final data = doc.data();

              return _angka(data['totalDibayar']) > 0 ||
                  data['status'] == 'selesai';
            }).take(5).toList();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _profilStream,
              builder: (context, profilSnapshot) {
                final profilDocs = profilSnapshot.data?.docs ?? [];
                final dataProfil = profilDocs.isNotEmpty
                    ? profilDocs.first.data()
                    : <String, dynamic>{};

                final namaDariProfil =
                    dataProfil['nama']?.toString().trim() ?? '';
                final namaDariAuth = FirebaseAuth
                        .instance.currentUser?.displayName
                        ?.trim() ??
                    '';
                final namaProfil = namaDariProfil.isNotEmpty
                    ? namaDariProfil
                    : namaDariAuth;
                final fotoUrl =
                    dataProfil['fotoUrl']?.toString().trim() ?? '';

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _header(
                        namaProfil: namaProfil,
                        fotoUrl: fotoUrl,
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _welcomeCard(
                            pendapatan,
                            namaProfil: namaProfil,
                            fotoUrl: fotoUrl,
                          ),
                          const SizedBox(height: 22),

                      const Text(
                        'Ringkasan Usaha',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: navyText,
                        ),
                      ),
                      const SizedBox(height: 12),

                      StreamBuilder<
                          QuerySnapshot<Map<String, dynamic>>>(
                        stream: _paketStream,
                        builder: (context, paketSnapshot) {
                          final jumlahPaket =
                              paketSnapshot.data?.docs.length ?? 0;

                          return GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.90,
                            children: [
                              _SummaryCard(
                                title: 'Pendapatan',
                                value: _rupiah(pendapatan),
                                note: 'Uang sudah diterima',
                                icon: Icons.payments_outlined,
                              ),
                              _SummaryCard(
                                title: 'Transaksi',
                                value: '$jumlahTransaksi',
                                note: 'Sudah ada pembayaran',
                                icon: Icons.receipt_long_outlined,
                              ),
                              _SummaryCard(
                                title: 'Paket Aktif',
                                value: '$jumlahPaket',
                                note: 'Total paket terdaftar',
                                icon: Icons.inventory_2_outlined,
                              ),
                              _SummaryCard(
                                title: 'Pesanan',
                                value: '$jumlahPesanan',
                                note: 'Semua status pesanan',
                                icon: Icons.shopping_cart_outlined,
                              ),
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            color: oceanBlue,
                            size: 25,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Riwayat Pesanan',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                                color: navyText,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const PesananScreen(),
                                ),
                              );
                            },
                            child: const Text('Lihat Semua'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      if (riwayat.isEmpty)
                        _emptyTransactions()
                      else
                        ...riwayat.map(
                          (doc) => _HistoryCard(
                            docId: doc.id,
                            data: doc.data(),
                            rupiah: _rupiah,
                            angka: _angka,
                          ),
                        ),

                      const SizedBox(height: 24),
                    ]),
                  ),
                ),
                  ],
                );
              },
            );
          },
        ),
      ),
      bottomNavigationBar: _BottomNavigation(onProfilTap: _bukaProfil),
    );
  }

  Widget _header({
    required String namaProfil,
    required String fotoUrl,
  }) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 12,
      ),
      child: Row(
        children: [
          Container(
            height: 46,
            width: 46,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: oceanBlue.withValues(alpha: 0.25),
                width: 1.2,
              ),
            ),
            child: const BahariLogo(size: 42),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Beranda',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: navyText,
                    height: 1.15,
                  ),
                ),
                if (namaProfil.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    namaProfil,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: oceanBlue,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Tooltip(
            message: 'Buka Profil Pokdarwis',
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: _bukaProfil,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: oceanBlue.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: FotoAvatarXampp(
                  fotoUrl: fotoUrl,
                  radius: 19,
                  backgroundColor: paleBlue,
                  iconColor: oceanBlue,
                  defaultIcon: Icons.person_outline_rounded,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _welcomeCard(
    int pendapatan, {
    required String namaProfil,
    required String fotoUrl,
  }) {
    final sapaan = namaProfil.isNotEmpty
        ? 'Halo, $namaProfil!'
        : 'Halo, Pengelola!';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF087EAB),
            Color(0xFF36A9E1),
            Color(0xFF208F9C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: oceanBlue.withValues(alpha: 0.18),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _bukaProfil,
                child: FotoAvatarXampp(
                  fotoUrl: fotoUrl,
                  radius: 28,
                  backgroundColor: Colors.white,
                  iconColor: oceanBlue,
                  defaultIcon: Icons.groups_rounded,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sapaan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Kelola usaha wisata bahari',
                      style: TextStyle(
                        color: Color(0xFFDDF5FF),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Container(height: 1, color: Colors.white24),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Total Uang Diterima',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _rupiah(pendapatan),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 28,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE7EFF5)),
      ),
      child: const Column(
        children: [
          CircleAvatar(
            radius: 31,
            backgroundColor: paleBlue,
            child: Icon(
              Icons.receipt_long_outlined,
              color: oceanBlue,
              size: 34,
            ),
          ),
          SizedBox(height: 13),
          Text(
            'Belum Ada Riwayat Pesanan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: navyText,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Pesanan yang sudah membayar DP atau selesai akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final String docId;
  final Map<String, dynamic> data;
  final String Function(int) rupiah;
  final int Function(dynamic) angka;

  const _HistoryCard({
    required this.docId,
    required this.data,
    required this.rupiah,
    required this.angka,
  });

  String _tanggal(dynamic value) {
    if (value is! Timestamp) return '-';

    final date = value.toDate();

    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];

    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] ?? 'baru').toString();
    final statusBayar =
        (data['statusPembayaran'] ?? 'belum_bayar').toString();

    final dibayar = angka(data['totalDibayar']);
    final total = angka(data['totalTagihan']);

    final selesai = status == 'selesai';
    final label = selesai
        ? 'Selesai'
        : statusBayar == 'lunas'
            ? 'Lunas'
            : 'DP Dibayar';

    final warna = selesai || statusBayar == 'lunas'
        ? Colors.green
        : oceanBlue;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7EFF5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetailPesananScreen(docId: docId),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: paleBlue,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.sailing_outlined,
                  color: oceanBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (data['nomorPesanan'] ?? '-').toString(),
                            style: const TextStyle(
                              color: oceanBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: warna.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: warna,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      (data['namaPaket'] ?? 'Paket Wisata').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: navyText,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${data['namaTamu'] ?? '-'} • ${_tanggal(data['tanggal'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: secondaryText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Diterima: ${rupiah(dibayar)}',
                            style: const TextStyle(
                              color: deepBlue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'Tagihan ${rupiah(total)}',
                          style: const TextStyle(
                            color: secondaryText,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEAF0F5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFD8EEFF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: oceanBlue, size: 25),
          ),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF46545E),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: deepBlue,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  final VoidCallback onProfilTap;

  const _BottomNavigation({required this.onProfilTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.grid_view_rounded, 'Beranda'),
      (Icons.inventory_2_outlined, 'Paket'),
      (Icons.assignment_outlined, 'Pesanan'),
      (Icons.account_balance_wallet_outlined, 'Keuangan'),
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
            children: List.generate(items.length, (index) {
              final selected = index == 0;

              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  if (index == 1) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PaketScreen()),
                    );
                  } else if (index == 2) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PesananScreen(),
                      ),
                    );
                  } else if (index == 3) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const KeuanganScreen(),
                      ),
                    );
                  } else if (index == 4) {
                    onProfilTap();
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
                        color: selected ? oceanBlue : secondaryText,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items[index].$2,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: selected ? oceanBlue : secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
