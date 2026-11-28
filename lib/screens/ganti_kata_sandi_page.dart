import 'package:flutter/material.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/session_service.dart';
import '../widgets/inventa_widgets.dart';
import 'forgot_password.dart';
import 'kata_sandi_berhasil_page.dart';

/// Halaman Pengaturan & Ganti Kata Sandi Akun Mahasiswa INVENTA.
/// Memvalidasi kata sandi lama, memeriksa kompleksitas kata sandi baru
/// (minimal 8 karakter kombinasi huruf & angka), serta konfirmasi kecocokan.
class GantiKataSandiPage extends StatefulWidget {
  const GantiKataSandiPage({
    super.key,
    this.user,
    this.onUbahPassword,
  });

  final Map<String, dynamic>? user;
  final Future<void> Function(String newPassword)? onUbahPassword;

  @override
  State<GantiKataSandiPage> createState() => _GantiKataSandiPageState();
}

class _GantiKataSandiPageState extends State<GantiKataSandiPage> {
  final _formKey = GlobalKey<FormState>();
  final _confirmFieldKey = GlobalKey<FormFieldState<String>>();

  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  bool _currentPassVisible = false;
  bool _newPassVisible = false;
  bool _confirmPassVisible = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _submitUbahPassword() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (widget.onUbahPassword != null) {
        await widget.onUbahPassword!(_newPassController.text);
      } else {
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl;
        if (token == null || token.isEmpty || baseUrl == null || baseUrl.isEmpty) {
          throw const AuthException('Sesi login tidak ditemukan. Silakan login ulang.');
        }
        final authService = AuthService(baseUrl: baseUrl);
        try {
          await authService.updatePassword(
            accessToken: token,
            currentPassword: _currentPassController.text,
            newPassword: _newPassController.text,
          );
        } finally {
          authService.close();
        }
      }

      try {
        final prefs = EncryptedSharedPreferences();
        final userId = widget.user?['id']?.toString() ?? 'default';
        await prefs.setString(
          'password_updated_at_$userId',
          DateTime.now().toIso8601String(),
        );
      } catch (_) {}

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => KataSandiBerhasilPage(user: widget.user),
        ),
      );
    } on AuthException catch (e) {
      if (mounted) {
        final msg = e.message.toLowerCase().contains('tidak sesuai')
            ? 'Kata sandi lama salah'
            : e.message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: InventaColors.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui kata sandi. Coba lagi.'),
            backgroundColor: InventaColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Color(0xFF111C2D),
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Pengaturan Kata Sandi',
          style: TextStyle(
            color: Color(0xFF111C2D),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFEDF2F7),
            height: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Banner Gradien Biru
                _buildTopBanner(),
                const SizedBox(height: 16),

                // Kartu Form Kata Sandi
                _buildFormCard(),
                const SizedBox(height: 20),

                // Tombol Ubah Password
                _buildSubmitButton(),
                const SizedBox(height: 10),

                // Tombol Batal
                _buildBatalButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F56B3), Color(0xFF003882)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22003882),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'KEAMANAN INVENTA',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    /*
                    Text(
                      'Polines',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    */
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Perbarui Kata Sandi Anda',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Pastikan membuat kata sandi baru yang kuat dan terdiri dari kombinasi huruf, angka, dan simbol.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.85),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2852),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Kata Sandi Saat Ini
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111C2D),
                  ),
                  children: [
                    TextSpan(text: 'Kata Sandi Saat Ini '),
                    TextSpan(
                      text: '*',
                      style: TextStyle(color: InventaColors.error),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (ctx) => ForgotPasswordPage(
                        initialEmail: widget.user?['email']?.toString(),
                        onBackToLogin: () => Navigator.pop(ctx),
                        onSubmit: (email) async {
                          final baseUrl = AuthService.lastBaseUrl;
                          if (baseUrl == null || baseUrl.isEmpty) {
                            return 'Alamat API belum tersedia. Silakan login ulang.';
                          }
                          final authService = AuthService(baseUrl: baseUrl);
                          try {
                            await authService.forgotPassword(email: email);
                            try {
                              final prefs = EncryptedSharedPreferences();
                              final userId =
                                  widget.user?['id']?.toString() ?? 'default';
                              await prefs.setString(
                                'password_updated_at_$userId',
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
                child: const Text(
                  'Lupa Kata Sandi?',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0D5BB5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _currentPassController,
            obscureText: !_currentPassVisible,
            style: const TextStyle(fontSize: 13),
            decoration: _inputDecoration(
              hintText: '••••••••••••',
              prefixIcon: Icons.lock_outline_rounded,
              suffixIcon: IconButton(
                icon: Icon(
                  _currentPassVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: const Color(0xFF64748B),
                ),
                onPressed: () =>
                    setState(() => _currentPassVisible = !_currentPassVisible),
              ),
            ),
            validator: (val) {
              if ((val ?? '').isEmpty) return 'Kata sandi saat ini wajib diisi.';
              return null;
            },
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFEDF2F7)),
          const SizedBox(height: 14),

          // 2. Kata Sandi Baru
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111C2D),
              ),
              children: [
                TextSpan(text: 'Kata Sandi Baru '),
                TextSpan(
                  text: '*',
                  style: TextStyle(color: InventaColors.error),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _newPassController,
            obscureText: !_newPassVisible,
            style: const TextStyle(fontSize: 13),
            onChanged: (_) {
              if (_confirmPassController.text.isNotEmpty) {
                _confirmFieldKey.currentState?.validate();
              }
            },
            decoration: _inputDecoration(
              hintText: 'Masukkan kata sandi baru',
              prefixIcon: Icons.vpn_key_outlined,
              suffixIcon: IconButton(
                icon: Icon(
                  _newPassVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: const Color(0xFF64748B),
                ),
                onPressed: () =>
                    setState(() => _newPassVisible = !_newPassVisible),
              ),
            ),
            validator: (val) {
              final text = val ?? '';
              if (text.isEmpty) return 'Kata sandi baru wajib diisi.';
              if (text.length < 8) {
                return 'Kata sandi minimal 8 karakter.';
              }
              if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)').hasMatch(text)) {
                return 'Kata sandi harus mengandung kombinasi huruf dan angka.';
              }
              if (text == _currentPassController.text) {
                return 'Kata sandi baru tidak boleh sama dengan kata sandi lama.';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // 3. Konfirmasi Kata Sandi Baru
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111C2D),
              ),
              children: [
                TextSpan(text: 'Konfirmasi Kata Sandi Baru '),
                TextSpan(
                  text: '*',
                  style: TextStyle(color: InventaColors.error),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            key: _confirmFieldKey,
            controller: _confirmPassController,
            obscureText: !_confirmPassVisible,
            style: const TextStyle(fontSize: 13),
            onChanged: (_) => _confirmFieldKey.currentState?.validate(),
            decoration: _inputDecoration(
              hintText: 'Ulangi kata sandi baru',
              prefixIcon: Icons.shield_outlined,
              suffixIcon: IconButton(
                icon: Icon(
                  _confirmPassVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: const Color(0xFF64748B),
                ),
                onPressed: () => setState(
                  () => _confirmPassVisible = !_confirmPassVisible,
                ),
              ),
            ),
            validator: (val) {
              final text = val ?? '';
              if (text.isEmpty) {
                return 'Konfirmasi kata sandi baru wajib diisi.';
              }
              if (text != _newPassController.text) {
                return 'tidak sama dengan kata sandi baru.';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFEFF4FE),
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
      prefixIcon: Icon(prefixIcon, size: 19, color: const Color(0xFF64748B)),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color.fromARGB(255, 136, 160, 207)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF07549F), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: InventaColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: InventaColors.error, width: 1.4),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFFE58A00), Color(0xFFEF520A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33EF520A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: _isLoading ? null : _submitUbahPassword,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: _isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.check_circle_outline_rounded,
                size: 18,
                color: Colors.white,
              ),
        label: Text(
          _isLoading ? 'Memperbarui...' : 'Ubah Password',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildBatalButton() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E4FF)),
      ),
      child: TextButton.icon(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(
          Icons.close_rounded,
          size: 17,
          color: Color(0xFF1E293B),
        ),
        label: const Text(
          'Batal',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}
