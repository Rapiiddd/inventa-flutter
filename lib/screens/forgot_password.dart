import 'package:flutter/material.dart';

import '../widgets/inventa_widgets.dart';

Future<void> showForgotPasswordSuccessDialog(
  BuildContext context,
  String email,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogCtx) => Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: InventaColors.tint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.mark_email_read_rounded,
                color: InventaColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Password Baru Terkirim',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: InventaColors.textDark,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: const TextStyle(
                  color: InventaColors.textMuted,
                  fontSize: 13.5,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'Password baru telah dikirim ke '),
                  TextSpan(
                    text: email,
                    style: const TextStyle(
                      color: InventaColors.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(
                    text:
                        '. Silakan cek kotak masuk atau folder spam jika email tidak muncul.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(dialogCtx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: InventaColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Mengerti',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    required this.onCodeSent,
    required this.onBackToLogin,
    this.onSubmit,
    this.initialEmail,
  });

  /// Dipanggil setelah [onSubmit] sukses; membawa email untuk halaman OTP.
  final ValueChanged<String> onCodeSent;
  final VoidCallback onBackToLogin;

  /// Return null jika sukses, atau pesan error. Biarkan null saat UI saja.
  final Future<String?> Function(String email)? onSubmit;
  final String? initialEmail;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailC = TextEditingController();
  bool _isLoading = false;

  bool get _emailOk => isMhsPolinesEmail(_emailC.text);

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailC.text = widget.initialEmail!;
    }
    _emailC.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _emailC.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      _showMessage('Tampilan lupa kata sandi siap. Koneksi API belum diaktifkan.');
      return;
    }

    final email = _emailC.text.trim().toLowerCase();
    setState(() => _isLoading = true);
    String? error;
    try {
      error = await onSubmit(email);
    } catch (_) {
      error = 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      _showMessage(error);
      return;
    }
    widget.onCodeSent(email);
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = _emailOk
        ? 'Password baru akan dikirim ke email ${maskEmail(_emailC.text.trim().toLowerCase())}'
        : 'Password baru akan dikirim ke email mahasiswa Anda.';

    return Scaffold(
      backgroundColor: InventaColors.background,
      appBar: inventaAppBar(
        context,
        title: 'Lupa Kata Sandi',
        centerTitle: false,
      ),
      body: InventaPageBody(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EEFF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 80,
                      height: 72,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFCFE0FF),
                            ),
                            child: const Icon(
                              Icons.lock_reset_rounded,
                              color: InventaColors.primary,
                              size: 32,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 2,
                            child: Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: InventaColors.success,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.verified_user,
                                color: Colors.white,
                                size: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Pulihkan Akun Anda',
                      style: TextStyle(
                        color: InventaColors.textDark,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Masukkan email mahasiswa @mhs.polines.ac.id yang terdaftar untuk reset password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: InventaColors.textMuted,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const FieldLabel('Email Mahasiswa', isRequired: true),
              const SizedBox(height: 9),
              TextFormField(
                controller: _emailC,
                readOnly: widget.initialEmail != null &&
                    widget.initialEmail!.isNotEmpty,
                style: (widget.initialEmail != null &&
                        widget.initialEmail!.isNotEmpty)
                    ? const TextStyle(color: Color(0xFF64748B))
                    : null,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onFieldSubmitted: (_) => _submit(),
                decoration: inventaInputDecoration(
                  hintText: 'nama@mhs.polines.ac.id',
                  prefixIcon: Icons.badge_outlined,
                  fillColor: (widget.initialEmail != null &&
                          widget.initialEmail!.isNotEmpty)
                      ? const Color(0xFFE2E8F0)
                      : Colors.white,
                  borderColor: const Color(0xFFE3E6F2),
                  suffixIcon: _emailOk
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: InventaColors.success,
                        )
                      : null,
                ),
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return 'Email wajib diisi.';
                  if (!isValidEmail(s)) {
                    return 'Masukkan alamat email yang valid.';
                  }
                  if (!isMhsPolinesEmail(s)) {
                    return 'Gunakan email mahasiswa @mhs.polines.ac.id.';
                  }
                  return null;
                },
              ),
              if (_emailOk)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.how_to_reg_outlined,
                        size: 16,
                        color: InventaColors.success,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Format email mahasiswa valid',
                        style: TextStyle(
                          color: InventaColors.success,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              const Text(
                'Pilih Metode Pengiriman Kode',
                style: TextStyle(
                  color: InventaColors.textDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: InventaColors.tint,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.message_outlined,
                        color: InventaColors.success,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  'Kirim via Email Polines',
                                  style: TextStyle(
                                    color: InventaColors.textDark,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.check_circle_rounded,
                                color: InventaColors.primary,
                                size: 22,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: InventaColors.textMuted,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              GradientButton(
                label: 'Kirim Password Baru',
                trailingIcon: Icons.arrow_forward_rounded,
                isLoading: _isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              TintedButton(
                label: 'Kembali ke Halaman Masuk',
                onPressed: widget.onBackToLogin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}