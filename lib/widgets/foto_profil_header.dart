import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../screens/profil_screen.dart';
import 'foto_avatar_xampp.dart';

const Color _oceanBlue = Color(0xFF087EAB);
const Color _paleBlue = Color(0xFFE8F4FF);

class FotoProfilHeader extends StatefulWidget {
  final double radius;
  final VoidCallback? onAfterReturn;

  const FotoProfilHeader({
    super.key,
    this.radius = 19,
    this.onAfterReturn,
  });

  @override
  State<FotoProfilHeader> createState() => _FotoProfilHeaderState();
}

class _FotoProfilHeaderState extends State<FotoProfilHeader> {
  Future<void> _bukaProfil() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfilScreen()),
    );

    if (mounted) {
      setState(() {});
      widget.onAfterReturn?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    if (uid.isEmpty) {
      return Tooltip(
        message: 'Buka Profil Pokdarwis',
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: _bukaProfil,
          child: _avatar(''),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('pokdarwis')
          .where('ownerId', isEqualTo: uid)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final fotoUrl = docs.isNotEmpty
            ? (docs.first.data()['fotoUrl']?.toString().trim() ?? '')
            : '';

        return Tooltip(
          message: 'Buka Profil Pokdarwis',
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: _bukaProfil,
            child: _avatar(fotoUrl),
          ),
        );
      },
    );
  }

  Widget _avatar(String fotoUrl) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: _oceanBlue.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      child: FotoAvatarXampp(
        fotoUrl: fotoUrl,
        radius: widget.radius,
        backgroundColor: _paleBlue,
        iconColor: _oceanBlue,
        defaultIcon: Icons.person_outline_rounded,
      ),
    );
  }
}
