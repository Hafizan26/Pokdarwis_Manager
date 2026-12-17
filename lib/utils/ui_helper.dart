import 'package:flutter/material.dart';

/// Helper bersama untuk komponen umpan balik antarmuka (SnackBar).
class UiHelper {
  const UiHelper._();

  /// Menampilkan [SnackBar] mengambang dan membersihkan antrean sebelumnya
  /// agar pesan baru langsung terlihat tanpa tertumpuk.
  static void showSnackBar(
    BuildContext context,
    String message, {
    Color? backgroundColor,
  }) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }
}
