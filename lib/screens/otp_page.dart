import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/auth_service.dart';
import '../widgets/inventa_widgets.dart';

class OtpPage extends StatefulWidget {
  const OtpPage({
    super.key,
    required this.email,
    required this.onVerified,
    this.authService,
    this.isRegisterFlow = false,
    this.onVerify,
    this.onResend,
  });

  final String email;

  /// Dipanggil setelah [onVerify] mengembalikan true atau verifikasi API berhasil.
  final VoidCallback onVerified;

  final AuthService? authService;
  final bool isRegisterFlow;

  /// true = kode valid, false = salah/kedaluwarsa. Lempar exception untuk
  /// masalah jaringan (tampil sebagai snackbar, bukan status "Kode Tidak Valid").
  /// Biarkan null saat UI saja.
  final Future<bool> Function(String code)? onVerify;

  /// Return null jika sukses, atau pesan error.
  final Future<String?> Function()? onResend;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  static const _length = 6;
  static const _resendSeconds = 60;

  final _codeC = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _remaining = _resendSeconds;
  bool _hasError = false;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _codeC.addListener(() => setState(() => _hasError = false));
    _focus.addListener(() => setState(() {}));
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeC.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _remaining = _resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _remaining = math.max(0, _remaining - 1));
      if (_remaining == 0) t.cancel();
    });
  }

  String get _timerText => '00:${_remaining.toString().padLeft(2, '0')}';

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _deleteLast() {
    final t = _codeC.text;
    if (t.isEmpty) return;
    final next = t.substring(0, t.length - 1);
    _codeC.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
    _focus.requestFocus();
  }

  Future<void> _verify() async {
    if (_isVerifying) return;
    FocusScope.of(context).unfocus();
    final code = _codeC.text;
    if (code.length < _length) {
      _showMessage('Masukkan $_length digit kode OTP.');
      return;
    }

    setState(() => _isVerifying = true);

    if (widget.isRegisterFlow && widget.authService != null) {
      String? errorMsg;
      bool success = false;
      try {
        await widget.authService!.verifyOtp(
          email: widget.email,
          otp: code,
        );
        success = true;
      } on AuthException catch (e) {
        errorMsg = e.message;
      } catch (_) {
        errorMsg = 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
      }
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _hasError = !success;
      });
      if (errorMsg != null) {
        _showMessage(errorMsg);
      }
      if (success) {
        widget.onVerified();
      }
      return;
    }

    final onVerify = widget.onVerify;
    if (onVerify == null) {
      setState(() => _isVerifying = false);
      _showMessage('Tampilan OTP siap. Verifikasi API belum diaktifkan.');
      return;
    }

    bool? valid;
    String? errorMsg;
    try {
      valid = await onVerify(code);
    } on AuthException catch (e) {
      errorMsg = e.message;
    } catch (e) {
      errorMsg = e is String ? e : 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    }
    if (mounted && errorMsg != null) {
      _showMessage(errorMsg);
    }
    if (!mounted) return;
    setState(() {
      _isVerifying = false;
      _hasError = valid == false;
    });
    if (valid == true) widget.onVerified();
  }

  Future<void> _resend() async {
    if (widget.isRegisterFlow && widget.authService != null) {
      String? error;
      try {
        await widget.authService!.resendOtp(email: widget.email);
      } on AuthException catch (e) {
        error = e.message;
      } catch (_) {
        error = 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
      }
      if (!mounted) return;
      if (error != null) {
        _showMessage(error);
        return;
      }
      _codeC.clear();
      setState(() {
        _hasError = false;
        _startCountdown();
      });
      _showMessage('Kode baru telah dikirim.');
      return;
    }

    final onResend = widget.onResend;
    if (onResend == null) {
      _showMessage('Tampilan OTP siap. Kirim ulang API belum diaktifkan.');
      return;
    }
    String? error;
    try {
      error = await onResend();
    } on AuthException catch (e) {
      error = e.message;
    } catch (e) {
      error = e is String ? e : 'Terjadi kesalahan. Periksa koneksi dan coba lagi.';
    }
    if (!mounted) return;
    if (error != null) {
      _showMessage(error);
      return;
    }
    _codeC.clear();
    setState(() {
      _hasError = false;
      _startCountdown();
    });
    _showMessage('Kode baru telah dikirim.');
  }

  @override
  Widget build(BuildContext context) {
    final showResend = _hasError || _remaining == 0;

    return Scaffold(
      backgroundColor: InventaColors.background,
      appBar: inventaAppBar(context, title: 'Verifikasi Kode OTP'),
      body: InventaPageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(child: _HeaderIcon(isError: _hasError)),
            const SizedBox(height: 20),
            const Text(
              'Verifikasi Kode OTP',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: InventaColors.textDark,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan 6 digit kode keamanan yang kami kirimkan via Email:',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: InventaColors.textMuted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAEEFB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.email,
                  style: const TextStyle(
                    color: InventaColors.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (_hasError)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: InventaColors.errorDark,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Kode Tidak Valid',
                      style: TextStyle(
                        color: InventaColors.errorDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: InventaColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCodeInput(),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: _deleteLast,
                    style: TextButton.styleFrom(
                      foregroundColor: InventaColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.backspace_outlined, size: 14),
                    label: const Text(
                      'Hapus',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_hasError) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: InventaColors.errorBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: InventaColors.errorDark,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kode OTP salah atau telah kedaluwarsa.',
                        style: TextStyle(
                          color: InventaColors.errorDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: InventaColors.field,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 18,
                        color: InventaColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _remaining > 0
                            ? 'Kirim ulang kode dalam'
                            : 'Kode dapat dikirim ulang',
                        style: const TextStyle(
                          color: InventaColors.textDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (_remaining > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: InventaColors.tint,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _timerText,
                            style: const TextStyle(
                              color: InventaColors.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum menerima kode OTP? Coba cari di bagian spam dan pastikan koneksi internet aktif.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: InventaColors.textMuted,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: _hasError ? 'Verifikasi Ulang' : 'Verifikasi & Lanjutkan',
              leadingIcon: _hasError
                  ? Icons.refresh_rounded
                  : Icons.check_circle_outline_rounded,
              isLoading: _isVerifying,
              onPressed: _verify,
            ),
            if (showResend) ...[
              const SizedBox(height: 12),
              TintedButton(label: 'Kirim Ulang Kode', onPressed: _resend),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCodeInput() {
    final code = _codeC.text;
    final activeIndex = math.min(code.length, _length - 1);

    return Stack(
      children: [
        Row(
          children: [
            for (var i = 0; i < _length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _OtpBox(
                    char: i < code.length ? code[i] : null,
                    isActive: _focus.hasFocus && !_hasError && i == activeIndex,
                    isError: _hasError,
                  ),
                ),
              ),
          ],
        ),
        // Field tak terlihat yang menangkap input; kotak di atas hanya tampilan.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _codeC,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              showCursor: false,
              enableInteractiveSelection: false,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(_length),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.char,
    required this.isActive,
    required this.isError,
  });

  final String? char;
  final bool isActive;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final Color bg = isError
        ? InventaColors.errorBg
        : isActive
            ? InventaColors.tint
            : InventaColors.field;
    final Color borderColor =
        isActive ? const Color(0xFF8DB4E8) : Colors.transparent;
    final Color textColor =
        isError ? InventaColors.errorDark : InventaColors.primary;

    return Container(
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 1.3),
      ),
      child: char != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  char!,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (!isError)
                  Container(width: 16, height: 2, color: textColor),
              ],
            )
          : Text(
              isActive ? '|' : '-',
              style: TextStyle(
                color: isActive ? textColor : InventaColors.hint,
                fontSize: 22,
                fontWeight: FontWeight.w300,
              ),
            ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.isError});

  final bool isError;

  @override
  Widget build(BuildContext context) {
    final main = isError ? InventaColors.errorDark : InventaColors.primary;
    final badge = isError ? InventaColors.errorDark : InventaColors.success;

    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: main.withValues(alpha: 0.10),
            ),
          ),
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: main.withValues(alpha: 0.16),
            ),
          ),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(shape: BoxShape.circle, color: main),
            child: Icon(
              isError
                  ? Icons.gpp_bad_outlined
                  : Icons.mark_email_read_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
          Positioned(
            right: 8,
            bottom: 6,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: badge,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(
                isError ? Icons.priority_high_rounded : Icons.verified_user,
                color: Colors.white,
                size: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}