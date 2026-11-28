import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../widgets/inventa_widgets.dart';

class RegisterData {
  const RegisterData({
    required this.fullName,
    required this.nim,
    required this.studyProgram,
    this.prodiId,
    required this.email,
    required this.whatsapp,
    required this.password,
    this.ktmBytes,
    this.ktmFileName,
    this.ktmFileSize,
  });

  final String fullName;
  final String nim;
  final String studyProgram;
  final int? prodiId;
  final String email;

  /// Format internasional, mis. +6281234567890.
  final String whatsapp;
  final String password;

  final Uint8List? ktmBytes;
  final String? ktmFileName;
  final int? ktmFileSize;

  Map<String, dynamic> toMap() => {
        'fullName': fullName,
        'nim': nim,
        'studyProgram': studyProgram,
        'prodiId': prodiId,
        'email': email,
        'whatsapp': whatsapp,
        'password': password,
        'ktmBytes': ktmBytes,
        'ktmFileName': ktmFileName,
        'ktmFileSize': ktmFileSize,
      };
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.onOtpSent,
    required this.onTermsTap,
    this.authService,
    this.onSubmit,
    this.initialProdiList,
  });

  /// Dipanggil setelah pendaftaran sukses; membawa email untuk halaman OTP.
  final ValueChanged<String> onOtpSent;
  final VoidCallback onTermsTap;
  final AuthService? authService;

  /// Daftar prodi awal/opsional (untuk testing/preview).
  final List<ProdiItem>? initialProdiList;

  /// Return null jika sukses, atau pesan error. Biarkan null saat UI saja.
  final Future<String?> Function(RegisterData data)? onSubmit;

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

  bool _passVisible = false;
  bool _confirmVisible = false;
  bool _agreed = false;
  bool _showTermsError = false;
  bool _isLoading = false;

  Uint8List? _ktmBytes;
  String? _ktmFileName;
  int? _ktmFileSize;
  String? _ktmError;

  List<ProdiItem> _prodiList = [];
  bool _isLoadingProdi = false;
  String? _prodiLoadError;
  ProdiItem? _selectedProdi;

  @override
  void initState() {
    super.initState();
    if (widget.initialProdiList != null) {
      _prodiList = List.from(widget.initialProdiList!);
    } else {
      _fetchProdiList();
    }
  }

  Future<void> _fetchProdiList() async {
    if (widget.authService == null) return;
    setState(() {
      _isLoadingProdi = true;
      _prodiLoadError = null;
    });
    try {
      final list = await widget.authService!.getProdiList();
      if (!mounted) return;
      setState(() {
        _prodiList = list;
        _isLoadingProdi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingProdi = false;
        _prodiLoadError = 'Gagal memuat prodi. Ketuk untuk mencoba lagi.';
      });
    }
  }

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

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  Future<void> _pickKtm(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 90,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final name = picked.name;
      final lowerName = name.toLowerCase();

      final hasValidExt = lowerName.endsWith('.jpg') ||
          lowerName.endsWith('.jpeg') ||
          lowerName.endsWith('.png');

      bool isValidFormat = hasValidExt;
      if (!isValidFormat && bytes.length >= 4) {
        final isJpg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
        final isPng = bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
        isValidFormat = isJpg || isPng;
      }

      if (!isValidFormat) {
        setState(() {
          _ktmError = 'Foto maksimal 2 MB (JPG/PNG).';
        });
        return;
      }

      const maxBytes = 2 * 1024 * 1024;
      if (bytes.lengthInBytes > maxBytes) {
        setState(() {
          _ktmError = 'Foto maksimal 2 MB (JPG/PNG).';
        });
        return;
      }

      setState(() {
        _ktmBytes = bytes;
        _ktmFileName = name.isNotEmpty ? name : 'KTM_Mahasiswa.jpg';
        _ktmFileSize = bytes.lengthInBytes;
        _ktmError = null;
      });
    } catch (e) {
      setState(() {
        _ktmError = 'Gagal memilih gambar: $e';
      });
    }
  }

  void _showKtmSourcePicker() {
    if (kIsWeb) {
      _pickKtm(ImageSource.gallery);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Unggah Foto KTM',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: InventaColors.textDark,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.photo_library_outlined,
                    color: InventaColors.primary,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Format JPG/PNG, maks. 2 MB',
                  style: TextStyle(fontSize: 11, color: InventaColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickKtm(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.camera_alt_outlined,
                    color: InventaColors.primary,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Ambil Foto',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                subtitle: const Text(
                  'Gunakan kamera perangkat',
                  style: TextStyle(fontSize: 11, color: InventaColors.textMuted),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickKtm(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    final formValid = _formKey.currentState!.validate();
    final ktmValid = _ktmBytes != null;

    setState(() {
      _showTermsError = !_agreed;
      if (!ktmValid) {
        _ktmError = 'KTM wajib diunggah.';
      }
    });

    if (!formValid || !_agreed || !ktmValid) return;

    if (widget.authService == null && widget.onSubmit == null) {
      _showMessage('Tampilan daftar siap. Koneksi API belum diaktifkan.');
      return;
    }

    final data = RegisterData(
      fullName: _nameC.text.trim(),
      nim: _nimC.text.trim(),
      studyProgram: _selectedProdi?.nama ?? '',
      prodiId: _selectedProdi?.id,
      email: _emailC.text.trim().toLowerCase(),
      whatsapp: '+62${_waC.text.trim()}',
      password: _passC.text,
      ktmBytes: _ktmBytes,
      ktmFileName: _ktmFileName,
      ktmFileSize: _ktmFileSize,
    );

    setState(() => _isLoading = true);
    String? error;
    try {
      if (widget.authService != null) {
        if (data.prodiId == null) {
          throw const AuthException('Pilih program studi terlebih dahulu.');
        }
        await widget.authService!.register(
          nama: data.fullName,
          nim: data.nim,
          email: data.email,
          noHp: data.whatsapp,
          password: data.password,
          prodiId: data.prodiId!,
          ktmBytes: data.ktmBytes,
          ktmFileName: data.ktmFileName,
        );
      } else if (widget.onSubmit != null) {
        error = await widget.onSubmit!(data);
      }

      if (error == null) {
        try {
          final prefs = EncryptedSharedPreferences();
          await prefs.setString('prodi_${data.email}', data.studyProgram);
          await prefs.setString('prodi_${data.nim}', data.studyProgram);
          await prefs.setString('jurusan_${data.email}', data.studyProgram);
          await prefs.setString('jurusan_${data.nim}', data.studyProgram);
          if (_ktmBytes != null) {
            await FotoProfilService.instance.save(data.email, _ktmBytes!);
            await FotoProfilService.instance.save(data.nim, _ktmBytes!);
          }
        } catch (e) {
          debugPrint('Gagal menyimpan prodi/KTM ke EncryptedSharedPreferences: $e');
        }
      }
    } on AuthException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Tidak dapat terhubung ke server.';
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      _showMessage(error);
      return;
    }
    widget.onOtpSent(data.email);
  }

  Future<void> _openProdiPicker() async {
    FocusScope.of(context).unfocus();
    final selected = await showModalBottomSheet<ProdiItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProdiPickerModal(
        prodiList: _prodiList,
        selectedProdi: _selectedProdi,
        isLoading: _isLoadingProdi,
        errorMessage: _prodiLoadError,
        onRetry: _fetchProdiList,
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedProdi = selected;
      });
      // Jangan panggil validate() di sini — itu akan memicu error
      // pada semua field sebelum user menekan tombol submit.
    }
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
            autovalidateMode: AutovalidateMode.onUserInteraction,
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
                FormField<ProdiItem>(
                  key: ValueKey(_selectedProdi?.id),
                  initialValue: _selectedProdi,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (_) {
                    if (_selectedProdi == null) {
                      return 'Program studi wajib dipilih.';
                    }
                    return null;
                  },
                  builder: (state) {
                    final hasValue = _selectedProdi != null;
                    final hasError = state.hasError;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkWell(
                          onTap: _openProdiPicker,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: InventaColors.field,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: hasError
                                    ? InventaColors.error
                                    : InventaColors.border,
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.account_tree_outlined,
                                  color: InventaColors.icon,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    hasValue
                                        ? _selectedProdi!.nama
                                        : 'Pilih Program Studi',
                                    style: TextStyle(
                                      color: hasValue
                                          ? InventaColors.textDark
                                          : InventaColors.hint,
                                      fontSize: 14,
                                      fontWeight: hasValue
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: InventaColors.icon,
                                  size: 24,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (hasError)
                          Padding(
                            padding: const EdgeInsets.only(left: 14, top: 6),
                            child: Text(
                              state.errorText ?? '',
                              style: const TextStyle(
                                color: InventaColors.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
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
                    hintText: 'nama@mhs.polines.ac.id',
                    prefixIcon: Icons.mail_outline_rounded,
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (s.isEmpty) return 'Email wajib diisi.';
                    if (!RegExp(r'^[^@\s]+@mhs\.polines\.ac\.id$',
                            caseSensitive: false)
                        .hasMatch(s)) {
                      return 'Gunakan email mahasiswa @mhs.polines.ac.id.';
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
                          'Wajib menggunakan email resmi @mhs.polines.ac.id',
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
                const SizedBox(height: 16),
                _buildKtmUploadField(),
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

  Widget _buildKtmUploadField() {
    final hasFile = _ktmBytes != null;
    final isError = _ktmError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel(
          'Unggah KTM',
          isRequired: true,
          asteriskAtEnd: true,
        ),
        const SizedBox(height: 9),
        if (!hasFile)
          InkWell(
            onTap: _showKtmSourcePicker,
            borderRadius: BorderRadius.circular(12),
            child: CustomPaint(
              painter: _DashedBorderPainter(
                color: isError ? InventaColors.error : const Color(0xFFBAC5D5),
                strokeWidth: 1.5,
                radius: 12,
                dashLength: 6,
                gapLength: 4,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: isError
                      ? InventaColors.error.withValues(alpha: 0.04)
                      : InventaColors.field,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: isError
                            ? InventaColors.error.withValues(alpha: 0.1)
                            : InventaColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.badge_outlined,
                        size: 24,
                        color: isError ? InventaColors.error : InventaColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Ketuk untuk memilih foto KTM',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: InventaColors.textDark,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Format JPG/PNG, maks. 2 MB. Pastikan NIM dan foto terlihat jelas.',
                      style: TextStyle(
                        fontSize: 11,
                        color: InventaColors.textMuted,
                        height: 1.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isError ? InventaColors.error : const Color(0xFFD6DBE5),
                width: 1.2,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    _ktmBytes!,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _ktmFileName ?? 'KTM_Mahasiswa.jpg',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: InventaColors.textDark,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _formatFileSize(_ktmFileSize ?? 0),
                            style: const TextStyle(
                              fontSize: 11,
                              color: InventaColors.textMuted,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 5),
                            child: Text(
                              '•',
                              style: TextStyle(
                                fontSize: 11,
                                color: InventaColors.textMuted,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: Color(0xFF12B76A),
                          ),
                          const SizedBox(width: 3),
                          const Text(
                            'Terunggah',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF08745A),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.sync_rounded, size: 20),
                  color: InventaColors.primary,
                  tooltip: 'Ganti',
                  onPressed: _showKtmSourcePicker,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  color: InventaColors.error,
                  tooltip: 'Hapus',
                  onPressed: () {
                    setState(() {
                      _ktmBytes = null;
                      _ktmFileName = null;
                      _ktmFileSize = null;
                      _ktmError = null;
                    });
                  },
                ),
              ],
            ),
          ),
        if (isError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              _ktmError!,
              style: const TextStyle(
                color: InventaColors.error,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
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

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;
  final double radius;

  _DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1.5,
    this.dashLength = 6.0,
    this.gapLength = 4.0,
    this.radius = 12.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        strokeWidth / 2,
        strokeWidth / 2,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double distance = 0.0;
      while (distance < metric.length) {
        final length = (distance + dashLength < metric.length)
            ? dashLength
            : metric.length - distance;
        final extractPath = metric.extractPath(distance, distance + length);
        canvas.drawPath(extractPath, paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius ||
        oldDelegate.dashLength != dashLength ||
        oldDelegate.gapLength != gapLength;
  }
}

class _ProdiPickerModal extends StatefulWidget {
  const _ProdiPickerModal({
    required this.prodiList,
    required this.selectedProdi,
    required this.isLoading,
    this.errorMessage,
    required this.onRetry,
  });

  final List<ProdiItem> prodiList;
  final ProdiItem? selectedProdi;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  State<_ProdiPickerModal> createState() => _ProdiPickerModalState();
}

class _ProdiPickerModalState extends State<_ProdiPickerModal> {
  final TextEditingController _searchC = TextEditingController();
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    _searchC.addListener(() {
      setState(() {
        _keyword = _searchC.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.prodiList.where((p) {
      if (_keyword.isEmpty) return true;
      return p.nama.toLowerCase().contains(_keyword);
    }).toList();

    final mq = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: mq.size.height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9DDE5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),

                // Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Pilih Program Studi',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: InventaColors.textDark,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 22),
                        color: InventaColors.icon,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Search Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    controller: _searchC,
                    autofocus: false,
                    decoration: inventaInputDecoration(
                      hintText: 'Cari program studi...',
                      prefixIcon: Icons.search_rounded,
                      suffixIcon: _keyword.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 20),
                              color: InventaColors.icon,
                              onPressed: () => _searchC.clear(),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: InventaColors.border),

                // Content List
                Flexible(
                  child: Builder(
                    builder: (context) {
                      if (widget.isLoading) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (widget.errorMessage != null && widget.prodiList.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.error_outline_rounded,
                                  size: 40,
                                  color: InventaColors.error,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  widget.errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: InventaColors.textBody,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  onPressed: widget.onRetry,
                                  icon: const Icon(Icons.refresh_rounded, size: 18),
                                  label: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (filtered.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.search_off_rounded,
                                  size: 44,
                                  color: InventaColors.icon,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  _keyword.isEmpty
                                      ? 'Belum ada data program studi.'
                                      : 'Tidak ada prodi yang cocok dengan "$_keyword".',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: InventaColors.textMuted,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: EdgeInsets.only(bottom: mq.padding.bottom + 8),
                        itemCount: filtered.length,
                        separatorBuilder: (context, index) => const Divider(
                          height: 1,
                          indent: 20,
                          endIndent: 20,
                          color: InventaColors.border,
                        ),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isSelected = widget.selectedProdi?.id == item.id;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 4,
                            ),
                            title: Text(
                              item.nama,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? InventaColors.primary
                                    : InventaColors.textDark,
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    color: InventaColors.primary,
                                    size: 22,
                                  )
                                : null,
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}