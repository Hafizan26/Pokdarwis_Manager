
import 'dart:async';
import 'package:flutter/material.dart';
import 'login_screen.dart';
import '../widgets/bahari_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF4F9FF),
              Color(0xFFE5F4FF),
              Color(0xFFD8FBF8),
              Color(0xFFF5FAFF),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 180,
                right: -70,
                child: _circle(
                  260,
                  const Color(0xFFB8F5F2).withValues(alpha: 0.35),
                ),
              ),
              Positioned(
                top: 195,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 128,
                    height: 128,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF087EAB)
                              .withValues(alpha: 0.12),
                          blurRadius: 22,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const BahariLogo(size: 116),
                  ),
                ),
              ),
              Positioned(
                top: 330,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Pokdarwis ',
                            style: TextStyle(
                              color: Color(0xFF006591),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextSpan(
                            text: 'Manager',
                            style: TextStyle(
                              color: Color(0xFF006A65),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Bersama Mengelola Potensi Wisata\n'
                      'Bahari & Kepulauan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.7,
                        color: Color(0xFF46515C),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD2EAFF),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        '♟  Sistem Komunitas Wisata Bahari RI',
                        style: TextStyle(
                          fontSize: 9,
                          color: Color(0xFF005778),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
