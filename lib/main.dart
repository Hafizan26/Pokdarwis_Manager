import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'services/xampp_file_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await XamppFileService.instance.inisialisasi();

  runApp(const PokdarwisApp());
}

class PokdarwisApp extends StatelessWidget {
  const PokdarwisApp({super.key});

  @override
  Widget build(BuildContext context) {
    const oceanBlue = Color(0xFF006591);

    return MaterialApp(
      title: 'Pokdarwis',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6FAFF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: oceanBlue,
          primary: oceanBlue,
        ),
        fontFamily: 'Inter',
      ),
      home: const SplashScreen(),
    );
  }
}
