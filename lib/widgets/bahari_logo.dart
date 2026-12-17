
import 'package:flutter/material.dart';

class BahariLogo extends StatelessWidget {
  final double size;
  final bool circular;
  final double borderRadius;

  const BahariLogo({
    super.key,
    this.size = 80,
    this.circular = true,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : BorderRadius.circular(borderRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/logo_pokdarwis.png',
        fit: BoxFit.contain,
        cacheWidth: (size * 3).round(),
        semanticLabel: 'Logo Pokdarwis Manager',
      ),
    );
  }
}
