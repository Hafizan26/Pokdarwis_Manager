import 'dart:io';

import 'package:flutter/material.dart';

import '../services/xampp_file_service.dart';

const Color _defaultPaleBlue = Color(0xFFE8F4FF);
const Color _defaultOceanBlue = Color(0xFF087EAB);

class FotoAvatarXampp extends StatelessWidget {
  final String fotoUrl;
  final File? fileLokal;
  final double radius;
  final Color backgroundColor;
  final Color iconColor;
  final double? iconSize;
  final IconData defaultIcon;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const FotoAvatarXampp({
    super.key,
    required this.fotoUrl,
    this.fileLokal,
    this.radius = 30,
    this.backgroundColor = _defaultPaleBlue,
    this.iconColor = _defaultOceanBlue,
    this.iconSize,
    this.defaultIcon = Icons.person_outline_rounded,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final double diameter = radius * 2;
    final int cachePx = (diameter * 3).round();
    final double ukuranIkon = iconSize ?? (radius * 1.05);
    final String resolvedUrl =
        XamppFileService.instance.resolveUrl(fotoUrl);

    Widget konten;

    if (fileLokal != null) {
      konten = Image.file(
        fileLokal!,
        width: diameter,
        height: diameter,
        cacheWidth: cachePx,
        fit: BoxFit.cover,
      );
    } else if (resolvedUrl.isNotEmpty) {
      konten = Image.network(
        resolvedUrl,
        width: diameter,
        height: diameter,
        cacheWidth: cachePx,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          defaultIcon,
          color: iconColor,
          size: ukuranIkon,
        ),
      );
    } else {
      konten = Icon(
        defaultIcon,
        color: iconColor,
        size: ukuranIkon,
      );
    }

    final avatar = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: konten,
    );

    if (onTap == null) return avatar;

    return Semantics(
      button: true,
      label: semanticLabel ?? 'Pilih atau lihat foto',
      child: GestureDetector(
        onTap: onTap,
        child: avatar,
      ),
    );
  }
}

void bukaFotoPenuhXampp(
  BuildContext context, {
  required String fotoUrl,
  required String judul,
}) {
  final resolved = XamppFileService.instance.resolveUrl(fotoUrl);
  if (resolved.isEmpty) return;

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(
            judul,
            style: const TextStyle(fontSize: 15),
          ),
        ),
        body: Center(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Image.network(
              resolved,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat foto dari server XAMPP.\nPastikan Apache aktif dan IP server sesuai.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
