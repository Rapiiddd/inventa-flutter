import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/forgot_password.dart';
import 'screens/katalog_page.dart';
import 'screens/login_page.dart';
import 'screens/otp_page.dart';
import 'screens/register_page.dart';
import 'services/auth_service.dart';

final _authService = AuthService(baseUrl: 'http://127.0.0.1:8000/api');

void main() {
  runApp(const InventaApp());
}

class InventaApp extends StatelessWidget {
  const InventaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INVENTA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF004AA0),
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      ),
      home: const _InventaHome(),
    );
  }
}

class _InventaHome extends StatelessWidget {
  const _InventaHome();

  void _showTermsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Syarat & Ketentuan'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Akun hanya dapat digunakan oleh civitas akademika Polines.\n'
            '2. Gunakan email resmi @polines.ac.id untuk mendaftar.\n'
            '3. Jaga kerahasiaan kata sandi dan kode keamanan OTP Anda.\n'
            '4. Penggunaan sistem inventaris harus mematuhi kebijakan kampus.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LoginPage(
      authService: _authService,
      onAuthenticated: (session) {
        debugPrint('Login berhasil! Token autentikasi: ${session.accessToken}');
      },
      onLoginSuccess: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const KatalogPage(),
          ),
        );
      },
      onRegisterTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RegisterPage(
              onTermsTap: () => _showTermsDialog(context),
              onSubmit: (data) async {
                // Simulasi proses registrasi sebelum API backend terhubung
                await Future.delayed(const Duration(milliseconds: 500));
                return null;
              },
              onOtpSent: (email) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OtpPage(
                      email: email,
                      onVerify: (code) async {
                        await Future.delayed(const Duration(milliseconds: 500));
                        return true;
                      },
                      onResend: () async {
                        await Future.delayed(const Duration(milliseconds: 500));
                        return null;
                      },
                      onVerified: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Pendaftaran berhasil! Silakan masuk dengan akun Anda.',
                            ),
                          ),
                        );
                        Navigator.popUntil(context, (route) => route.isFirst);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
      onForgotPasswordTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ForgotPasswordPage(
              onBackToLogin: () => Navigator.pop(context),
              onSubmit: (email) async {
                // Simulasi pengiriman kode OTP reset kata sandi
                await Future.delayed(const Duration(milliseconds: 500));
                return null;
              },
              onCodeSent: (email) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OtpPage(
                      email: email,
                      onVerify: (code) async {
                        await Future.delayed(const Duration(milliseconds: 500));
                        return true;
                      },
                      onResend: () async {
                        await Future.delayed(const Duration(milliseconds: 500));
                        return null;
                      },
                      onVerified: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Verifikasi berhasil! Kata sandi baru telah diproses.',
                            ),
                          ),
                        );
                        Navigator.popUntil(context, (route) => route.isFirst);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
