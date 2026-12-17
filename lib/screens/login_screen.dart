import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../utils/ui_helper.dart';
import '../widgets/bahari_logo.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  Future<void>? _googleSignInInitFuture;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) =>
      UiHelper.showSnackBar(context, message);

  // Login menggunakan Firebase Authentication
  Future<void> _login() async {
    final email = _usernameController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showMessage('Email dan kata sandi harus diisi.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;

        case 'user-not-found':
        case 'invalid-credential':
        case 'wrong-password':
          message = 'Email atau kata sandi salah.';
          break;

        case 'user-disabled':
          message = 'Akun ini telah dinonaktifkan.';
          break;

        case 'too-many-requests':
          message =
              'Terlalu banyak percobaan. Coba lagi nanti.';
          break;

        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;

        case 'operation-not-allowed':
          message =
              'Login Email/Password belum diaktifkan di Firebase.';
          break;

        default:
          message =
              'Login gagal. Silakan coba kembali.';
      }

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Terjadi kesalahan. Silakan coba kembali.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _googleLogin() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Inisialisasi Google Sign-In satu kali.
      _googleSignInInitFuture ??=
          GoogleSignIn.instance.initialize();

      await _googleSignInInitFuture!;

      // Memunculkan pilihan akun Google.
      final GoogleSignInAccount googleUser =
          await GoogleSignIn.instance.authenticate();

      // Mengambil ID Token Google.
      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      // Membuat credential Firebase.
      final OAuthCredential credential =
          GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      // Login menggunakan Firebase Authentication.
      await FirebaseAuth.instance.signInWithCredential(
        credential,
      );

      if (!mounted) return;

      // Masuk ke halaman utama.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const HomeScreen(),
        ),
      );
    } on GoogleSignInException catch (e) {
      // Jika pengguna membatalkan pemilihan akun.
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return;
      }

      if (!mounted) return;

      _showMessage(
        'Login Google gagal: ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'account-exists-with-different-credential':
          message =
              'Email sudah terdaftar menggunakan metode login lain.';
          break;

        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;

        case 'operation-not-allowed':
          message =
              'Google Sign-In belum diaktifkan di Firebase.';
          break;

        default:
          message =
              'Autentikasi Google gagal. Silakan coba kembali.';
      }

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Terjadi kesalahan saat menghubungkan akun Google.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Pemulihan kata sandi melalui email
  Future<void> _forgotPassword() async {
    final email = _usernameController.text.trim();

    if (email.isEmpty) {
      _showMessage('Masukkan email terlebih dahulu.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      if (!mounted) return;

      _showMessage(
        'Jika akun terdaftar, instruksi reset kata sandi akan dikirim ke email.',
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'invalid-email':
          message = 'Format email tidak valid.';
          break;

        case 'user-not-found':
        case 'invalid-credential':
          message =
              'Jika akun terdaftar, instruksi reset kata sandi akan dikirim ke email.';
          break;

        case 'network-request-failed':
          message = 'Periksa koneksi internet kamu.';
          break;

        default:
          message =
              'Permintaan reset gagal. Silakan coba kembali.';
      }

      _showMessage(message);
    } catch (e) {
      if (!mounted) return;

      _showMessage('Terjadi kesalahan. Silakan coba kembali.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F9FF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Stack(
                  children: [
                    // Ornamen latar belakang kiri atas
                    Positioned(
                      top: -100,
                      left: -85,
                      child: Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFD8EDFF)
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ),

                    // Ornamen kanan atas
                    Positioned(
                      top: 40,
                      right: 20,
                      child: Icon(
                        Icons.spa_outlined,
                        size: 24,
                        color: const Color(0xFFB8DDF4)
                            .withValues(alpha: 0.65),
                      ),
                    ),

                    // Ornamen kiri atas
                    Positioned(
                      top: 42,
                      left: 22,
                      child: Icon(
                        Icons.waves_rounded,
                        size: 23,
                        color: const Color(0xFFB8DDF4)
                            .withValues(alpha: 0.65),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        12,
                        22,
                        20,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 12),

                          // Logo Pokdarwis
                          Center(
                            child: Container(
                              width: 80,
                              height: 80,
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF087EAB)
                                        .withValues(alpha: 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const BahariLogo(size: 72),
                            ),
                          ),

                          const SizedBox(height: 10),

                          // Nama aplikasi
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
                              fontSize: 14,
                              letterSpacing: -0.2,
                            ),
                          ),

                          const SizedBox(height: 3),

                          const Text(
                            'KELOLA USAHA WISATA BAHARI',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 8,
                              letterSpacing: 1,
                              color: Color(0xFF006A65),
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Judul Masuk
                          Container(
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'Masuk',
                              style: TextStyle(
                                color: Color(0xFF006591),
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),

                          const SizedBox(height: 2),

                          // Email
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontSize: 9,
                              color: Color(0xFF163B50),
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 5),

                          _inputField(
                            controller: _usernameController,
                            hint: 'Masukkan email terdaftar',
                            icon: Icons.person_outline,
                            keyboardType:
                                TextInputType.emailAddress,
                          ),

                          const SizedBox(height: 12),

                          // Kata sandi
                          const Text(
                            'Kata Sandi',
                            style: TextStyle(
                              fontSize: 9,
                              color: Color(0xFF163B50),
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 5),

                          _inputField(
                            controller: _passwordController,
                            hint: 'Masukkan kata sandi',
                            icon: Icons.lock_outline,
                            obscure: _obscurePassword,
                            suffix: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              onPressed: () {
                                setState(() {
                                  _obscurePassword =
                                      !_obscurePassword;
                                });
                              },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                color:
                                    const Color(0xFF718491),
                                size: 17,
                              ),
                            ),
                          ),

                          const SizedBox(height: 5),

                          // Ingat saya dan lupa password
                          Row(
                            children: [
                              Semantics(
                                label: 'Ingat Saya',
                                child: Checkbox(
                                  value: _rememberMe,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  activeColor:
                                      const Color(0xFF00749B),
                                  side: const BorderSide(
                                    color: Color(0xFF00749B),
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _rememberMe =
                                          value ?? false;
                                    });
                                  },
                                ),
                              ),

                              const SizedBox(width: 2),

                              const Text(
                                'Ingat Saya',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF52616C),
                                ),
                              ),

                              const Spacer(),

                              TextButton(
                                onPressed: _forgotPassword,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  tapTargetSize:
                                      MaterialTapTargetSize.padded,
                                ),
                                child: const Text(
                                  'Lupa password?',
                                  style: TextStyle(
                                    color: Color(0xFF0076B5),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          // Tombol Masuk
                          SizedBox(
                            height: 48,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient:
                                    const LinearGradient(
                                  colors: [
                                    Color(0xFF006B94),
                                    Color(0xFF36A8E4),
                                  ],
                                ),
                                borderRadius:
                                    BorderRadius.circular(6),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        const Color(0xFF006591)
                                            .withValues(
                                                alpha: 0.15),
                                    blurRadius: 5,
                                    offset:
                                        const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed:
                                    _isLoading ? null : _login,
                                style:
                                    ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Colors.transparent,
                                  disabledBackgroundColor:
                                      Colors.transparent,
                                  shadowColor:
                                      Colors.transparent,
                                  foregroundColor: Colors.white,
                                  disabledForegroundColor:
                                      Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(6),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child:
                                            CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment
                                                .center,
                                        children: [
                                          Text(
                                            'Masuk',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight:
                                                  FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(width: 7),
                                          Icon(
                                            Icons.arrow_forward,
                                            size: 15,
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 15),

                          // Pemisah ATAU
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color:
                                      const Color(0xFFDDEBF7),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(
                                  'ATAU',
                                  style: TextStyle(
                                    color: Color(0xFF7A8791),
                                    fontSize: 8,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 1,
                                  color:
                                      const Color(0xFFDDEBF7),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 9),

                          // Tombol Google
                          SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _googleLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF087EAB),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(5),
                                ),
                                padding: EdgeInsets.zero,
                              ),
                              child: const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  Image(
                                    image: AssetImage(
                                      'assets/images/google_logo.png',
                                    ),
                                    width: 16,
                                    height: 16,
                                    fit: BoxFit.contain,
                                  ),
                                  SizedBox(width: 7),
                                  Text(
                                    'Google',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Belum punya akun?',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF52616C),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const RegisterScreen(),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Daftar sekarang',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0076B5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Komponen input yang digunakan ulang
  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFE8F4FF),
        borderRadius: BorderRadius.circular(7),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboardType,
        autocorrect: false,
        enableSuggestions: !obscure,
        style: const TextStyle(
          fontSize: 12,
          color: Color(0xFF163B50),
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontSize: 11,
            color: Color(0xFF8A9EAC),
          ),
          prefixIcon: Icon(
            icon,
            size: 18,
            color: const Color(0xFF0076A8),
          ),
          suffixIcon: suffix,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
