import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import 'screens/forgot_password.dart';
import 'screens/katalog_page.dart';
import 'screens/login_page.dart';
import 'screens/otp_page.dart';
import 'screens/register_page.dart';
import 'services/auth_service.dart';
import 'services/fcm_client_service.dart';
import 'services/session_service.dart';

/// Menentukan baseUrl API secara otomatis sesuai platform:
/// - Override manual (HP fisik via Wi-Fi): `--dart-define=API_BASE_URL=http://<IP_LAPTOP>:8000/api`
/// - Web / Windows / Desktop: `http://127.0.0.1:8000/api`
/// - Android Emulator: `http://10.0.2.2:8000/api`
String _resolveBaseUrl() {
  const envUrl = String.fromEnvironment('API_BASE_URL');
  if (envUrl.isNotEmpty) return envUrl;
  if (kIsWeb) return 'http://127.0.0.1:8000/api';
  if (defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api';
  }
  return 'http://127.0.0.1:8000/api';
}

final _authService = AuthService(baseUrl: _resolveBaseUrl());
final GlobalKey<ScaffoldMessengerState> _rootMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SessionService.instance.init();
  await FcmClientService.instance.init(messengerKey: _rootMessengerKey);
  runApp(const InventaApp());
}

class InventaApp extends StatelessWidget {
  const InventaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INVENTA',
      scaffoldMessengerKey: _rootMessengerKey,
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
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: SessionService.instance.sessionNotifier,
      builder: (context, session, _) {
        if (session != null) {
          return KatalogPage(
            user: session.user,
            authService: _authService,
            onLogout: () async {
              await SessionService.instance.clear();
            },
          );
        }

        return LoginPage(
          authService: _authService,
          onAuthenticated: (session) {
            debugPrint(
              'Login berhasil! Persistensi sesi: ${SessionService.instance.isPersistentSession}',
            );
          },
          onLoginSuccess: () {
            if (!SessionService.instance.hasSession) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => KatalogPage(
                    user: SessionService.instance.currentUser,
                    authService: _authService,
                    onLogout: () async {
                      await SessionService.instance.clear();
                    },
                  ),
                ),
              );
            }
          },
          onRegisterTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => RegisterPage(
                  authService: _authService,
                  onTermsTap: () => _showTermsDialog(context),
                  onOtpSent: (email) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OtpPage(
                          email: email,
                          authService: _authService,
                          isRegisterFlow: true,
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
                builder: (ctx) => ForgotPasswordPage(
                  onBackToLogin: () => Navigator.pop(ctx),
                  onSubmit: (email) async {
                    try {
                      await _authService.forgotPassword(email: email);
                      try {
                        final prefs = EncryptedSharedPreferences();
                        await prefs.setString(
                          'password_updated_at_email_${email.trim().toLowerCase()}',
                          DateTime.now().toIso8601String(),
                        );
                      } catch (_) {}
                      return null;
                    } on AuthException catch (e) {
                      return e.message;
                    }
                  },
                  onCodeSent: (email) {
                    Navigator.pop(ctx);
                    showForgotPasswordSuccessDialog(context, email);
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}
