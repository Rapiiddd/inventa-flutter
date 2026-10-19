import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/inventa_widgets.dart';

class RegisterData {
  const RegisterData({
    required this.fullName,
    required this.nim,
    required this.studyProgram,
    required this.email,
    required this.whatsapp,
    required this.password,
  });

  final String fullName;
  final String nim;
  final String studyProgram;
  final String email;

  /// Format internasional, mis. +6281234567890.
  final String whatsapp;
  final String password;
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.onOtpSent,
    required this.onTermsTap,
    this.onSubmit,
    this.studyPrograms = defaultStudyPrograms,
  });

  /// Daftar sementara. Lengkapi atau ambil dari API nanti.
  static const defaultStudyPrograms = [
    'D3 Teknik Telekomunikasi - Teknik Elektro',
    'D3 Teknik Informatika - Teknik Elektro',
  ];

  /// Dipanggil setelah [onSubmit] sukses; membawa email untuk halaman OTP.
  final ValueChanged<String> onOtpSent;
  final VoidCallback onTermsTap;

  /// Return null jika sukses, atau pesan error. Biarkan null saat UI saja.
  final Future<String?> Function(RegisterData data)? onSubmit;

  final List<String> studyPrograms;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _nimC = TextEditingController();
  final _emailC = TextEditingController();
  final _waC = TextEditingController();
  final _passC = TextEditingController();
  final _confirmC = TextEditingController();

  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => widget.onTermsTap();

  String? _studyProgram;
  bool _passVisible = false;
  bool _confirmVisible = false;
  bool _agreed = false;
  bool _showTermsError = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameC.dispose();
    _nimC.dispose();
    _emailC.dispose();
    _waC.dispose();
    _passC.dispose();
    _confirmC.dispose();
    _termsTap.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_agreed);
    if (!formValid || !_agreed) return;

    final onSubmit = widget.onSubmit;
    if (onSubmit == null) {
      _showMessage('Tampilan daftar siap. Koneksi API belum diaktifkan.');
      return;
    }

    final data = RegisterData(
      fullName: _nameC.text.trim(),
      nim: _nimC.text.trim(),
      studyProgram: _studyProgram!,
      email: _emailC.text.trim().toLowerCase(),
      whatsapp: '+62${_waC.text.trim()}',
      password: _passC.text,
    );

    setState(() => _isLoading = true);
    String? error;
    try {
      error = await onSubmit(data);
    } catch (_) {
      error = 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      _showMessage(error);
      return;
    }
    widget.onOtpSent(data.email);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InventaColors.background,
      appBar: inventaAppBar(context, title: 'Daftar Akun'),
      body: InventaPageBody(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: InventaColors.border),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const FieldLabel(
                  'Nama Lengkap Mahasiswa',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _nameC,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: inventaInputDecoration(
                    hintText: 'Masukkan nama lengkap',
                    prefixIcon: Icons.badge_outlined,
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return 'Nama lengkap wajib diisi.';
                    if (s.length < 3) return 'Nama terlalu pendek.';
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                const _HelperText(
                  icon: Icons.info_outline_rounded,
                  text: 'Sesuai nama tertera pada Kartu Tanda Mahasiswa (KTM).',
                ),
                const SizedBox(height: 20),
                const FieldLabel(
                  'NIM (Nomor Induk Mahasiswa)',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _nimC,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: inventaInputDecoration(
                    hintText: 'Masukkan NIM',
                    prefixIcon: Icons.numbers_rounded,
                  ),
                  validator: (v) {
                    if ((v ?? '').trim().isEmpty) return 'NIM wajib diisi.';
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                const FieldLabel(
                  'Program Studi & Jurusan',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  initialValue: _studyProgram,
                  isExpanded: true,
                  borderRadius: BorderRadius.circular(15),
                  dropdownColor: Colors.white,
                  icon: const Icon(
                    Icons.unfold_more_rounded,
                    color: InventaColors.icon,
                  ),
                  style: const TextStyle(
                    color: InventaColors.textDark,
                    fontSize: 14,
                  ),
                  decoration: inventaInputDecoration(
                    hintText: 'Pilih program studi',
                    prefixIcon: Icons.account_tree_outlined,
                  ),
                  items: [
                    for (final p in widget.studyPrograms)
                      DropdownMenuItem(
                        value: p,
                        child: Text(p, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _studyProgram = v),
                  validator: (v) => v == null ? 'Pilih program studi.' : null,
                ),
                const SizedBox(height: 20),
                const FieldLabel(
                  'Email Mahasiswa Polines',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _emailC,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  decoration: inventaInputDecoration(
                    hintText: 'nama@polines.ac.id',
                    prefixIcon: Icons.mail_outline_rounded,
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return 'Email wajib diisi.';
                    if (!isValidEmail(s)) {
                      return 'Masukkan alamat email yang valid.';
                    }
                    if (!isPolinesEmail(s)) {
                      return 'Gunakan email resmi @polines.ac.id.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE3EEFF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.alternate_email_rounded,
                        size: 16,
                        color: InventaColors.primary,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wajib menggunakan email resmi @polines.ac.id',
                          style: TextStyle(
                            color: InventaColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const FieldLabel(
                  'Nomor WhatsApp Aktif',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _waC,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(12),
                  ],
                  decoration: inventaInputDecoration(
                    hintText: '81234567890',
                    prefix: const Padding(
                      padding: EdgeInsets.only(left: 16, right: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_outlined,
                            color: InventaColors.icon,
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            '+62',
                            style: TextStyle(
                              color: InventaColors.textDark,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return 'Nomor WhatsApp wajib diisi.';
                    if (s.startsWith('0')) {
                      return 'Tulis tanpa angka 0 di depan.';
                    }
                    if (!s.startsWith('8') || s.length < 9) {
                      return 'Nomor WhatsApp tidak valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                const FieldLabel(
                  'Kata Sandi',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _passC,
                  obscureText: !_passVisible,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: inventaInputDecoration(
                    hintText: 'Minimal 8 karakter',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: _VisibilityButton(
                      visible: _passVisible,
                      onPressed: () =>
                          setState(() => _passVisible = !_passVisible),
                    ),
                  ),
                  validator: (v) {
                    final s = v ?? '';
                    if (s.isEmpty) return 'Kata sandi wajib diisi.';
                    if (s.length < 8) return 'Minimal 8 karakter.';
                    if (!RegExp(r'[A-Za-z]').hasMatch(s) ||
                        !RegExp(r'\d').hasMatch(s)) {
                      return 'Gunakan kombinasi huruf dan angka.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const FieldLabel(
                  'Konfirmasi Kata Sandi',
                  isRequired: true,
                  asteriskAtEnd: true,
                ),
                const SizedBox(height: 9),
                TextFormField(
                  controller: _confirmC,
                  obscureText: !_confirmVisible,
                  textInputAction: TextInputAction.done,
                  decoration: inventaInputDecoration(
                    hintText: 'Ulangi kata sandi',
                    prefixIcon: Icons.lock_reset_rounded,
                    suffixIcon: _VisibilityButton(
                      visible: _confirmVisible,
                      onPressed: () =>
                          setState(() => _confirmVisible = !_confirmVisible),
                    ),
                  ),
                  validator: (v) {
                    if ((v ?? '').isEmpty) return 'Konfirmasi kata sandi.';
                    if (v != _passC.text) return 'Kata sandi tidak sama.';
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _agreed,
                        onChanged: (v) => setState(() {
                          _agreed = v ?? false;
                          if (_agreed) _showTermsError = false;
                        }),
                        activeColor: InventaColors.primary,
                        side: const BorderSide(color: Color(0xFFB9C3D3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: const TextStyle(
                            color: InventaColors.textBody,
                            fontSize: 13,
                            height: 1.5,
                          ),
                          children: [
                            const TextSpan(text: 'Saya menyetujui '),
                            TextSpan(
                              text: 'Ketentuan Peminjaman Inventaris UKM Polines',
                              recognizer: _termsTap,
                              style: const TextStyle(
                                color: InventaColors.primary,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(
                              text:
                                  ' dan bersedia bertanggung jawab penuh atas keutuhan sarana serta sanksi denda keterlambatan yang berlaku.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (_showTermsError)
                  const Padding(
                    padding: EdgeInsets.only(top: 8, left: 36),
                    child: Text(
                      'Anda harus menyetujui ketentuan untuk melanjutkan.',
                      style: TextStyle(
                        color: InventaColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                GradientButton(
                  label: 'Kirim Kode OTP',
                  trailingIcon: Icons.arrow_forward_rounded,
                  isLoading: _isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HelperText extends StatelessWidget {
  const _HelperText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: InventaColors.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: InventaColors.textMuted,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _VisibilityButton extends StatelessWidget {
  const _VisibilityButton({required this.visible, required this.onPressed});

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: visible ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi',
      onPressed: onPressed,
      icon: Icon(
        visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: InventaColors.icon,
        size: 22,
      ),
    );
  }
}