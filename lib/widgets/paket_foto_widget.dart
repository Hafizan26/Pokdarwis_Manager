import 'dart:io';

import 'package:flutter/material.dart';

import '../services/xampp_file_service.dart';

class PaketFotoBawaan {
  final String assetPath;
  final String label;

  const PaketFotoBawaan({
    required this.assetPath,
    required this.label,
  });
}

class PaketFotoHelper {
  static const String assetPantai = 'assets/images/paket_pantai.png';
  static const String assetPulau = 'assets/images/paket_pulau.png';
  static const String assetSnorkeling = 'assets/images/paket_snorkeling.png';
  static const String assetMangrove = 'assets/images/paket_mangrove.png';
  static const String assetBudaya = 'assets/images/paket_budaya.png';

  static const List<PaketFotoBawaan> daftarFotoBawaan = [
    PaketFotoBawaan(
      assetPath: assetPantai,
      label: 'Wisata Pantai & Memancing',
    ),
    PaketFotoBawaan(
      assetPath: assetPulau,
      label: 'Wisata Pulau & Sunset',
    ),
    PaketFotoBawaan(
      assetPath: assetSnorkeling,
      label: 'Snorkeling & Diving',
    ),
    PaketFotoBawaan(
      assetPath: assetMangrove,
      label: 'Ekowisata Mangrove & Camping',
    ),
    PaketFotoBawaan(
      assetPath: assetBudaya,
      label: 'Budaya, Kuliner & Edukasi',
    ),
  ];

  static bool adalahAssetValid(String path) {
    return daftarFotoBawaan.any((item) => item.assetPath == path);
  }

  static List<String> ambilListKategori(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return [raw.trim()];
    }
    return [];
  }

  static String tentukanAssetDariKategori(dynamic kategoriRaw) {
    final daftar = ambilListKategori(kategoriRaw)
        .map((e) => e.toLowerCase())
        .toList();

    for (final k in daftar) {
      if (k.contains('snorkeling') || k.contains('diving')) {
        return assetSnorkeling;
      }
    }

    for (final k in daftar) {
      if (k.contains('mangrove') || k.contains('camping')) {
        return assetMangrove;
      }
    }

    for (final k in daftar) {
      if (k.contains('budaya') ||
          k.contains('kuliner') ||
          k.contains('edukasi')) {
        return assetBudaya;
      }
    }

    for (final k in daftar) {
      if (k.contains('pulau') || k.contains('sunset')) {
        return assetPulau;
      }
    }

    return assetPantai;
  }

  static String tentukanAssetDariData(Map<String, dynamic> data) {
    final assetTersimpan = (data['fotoAsset'] ?? data['fotoPaketAsset'] ?? '')
        .toString()
        .trim();
    if (adalahAssetValid(assetTersimpan)) {
      return assetTersimpan;
    }

    final kategori = data['kategori'] ?? data['kategoriPaket'];
    return tentukanAssetDariKategori(kategori);
  }
}

class PaketFotoView extends StatelessWidget {
  final String fotoUrl;
  final String fotoAsset;
  final dynamic kategori;
  final File? fileLokal;
  final double? width;
  final double? height;
  final BoxFit fit;

  const PaketFotoView({
    super.key,
    this.fotoUrl = '',
    this.fotoAsset = '',
    this.kategori,
    this.fileLokal,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final assetFallback = PaketFotoHelper.adalahAssetValid(fotoAsset.trim())
        ? fotoAsset.trim()
        : PaketFotoHelper.tentukanAssetDariKategori(kategori);

    if (fileLokal != null) {
      return Image.file(
        fileLokal!,
        width: width,
        height: height,
        fit: fit,
      );
    }

    final resolvedUrl = XamppFileService.instance.resolveUrl(fotoUrl);
    if (resolvedUrl.isNotEmpty) {
      return Image.network(
        resolvedUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => Image.asset(
          assetFallback,
          width: width,
          height: height,
          fit: fit,
        ),
      );
    }

    return Image.asset(
      assetFallback,
      width: width,
      height: height,
      fit: fit,
    );
  }
}
