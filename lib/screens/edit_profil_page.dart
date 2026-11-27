import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../services/session_service.dart';
import '../widgets/inventa_widgets.dart';

/// Halaman Edit Profil Mahasiswa INVENTA.
/// Menampilkan data akademik terkunci (NIM, prodi, jurusan, email) yang
/// tersinkronisasi dengan SIAKAD, serta form edit data kontak (nama, WA, ID Line).
class EditProfilPage extends StatefulWidget {
  const EditProfilPage({
    super.key,
    this.user,
    this.onSaveProfil,
  });

  final Map<String, dynamic>? user;
  final Future<void> Function(Map<String, dynamic> updatedData)? onSaveProfil;

  @override
  State<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends State<EditProfilPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _namaController;
  late final TextEditingController _waController;
  late final TextEditingController _prodiJurusanController;
  late final TextEditingController _lineController;

  bool _isLoading = false;

  String get _userId =>
      widget.user?['id']?.toString() ??
      widget.user?['userId']?.toString() ??
      widget.user?['nim']?.toString() ??
      widget.user?['email']?.toString() ??
      'guest';

  String get _nim {
    final raw = widget.user?['nim']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-') ? raw.trim() : '-';
  }

  String get _email {
    final raw = widget.user?['email']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-') ? raw.trim() : '-';
  }

  String get _jurusan {
    final raw = widget.user?['jurusan']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-') ? raw.trim() : '-';
  }

  String get _programStudi {
    final raw = widget.user?['program_studi']?.toString() ?? widget.user?['prodi']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-') ? raw.trim() : '-';
  }

  String get _initials {
    final text = _namaController.text.trim();
    if (text.isEmpty || text == '-') return '?';
    final parts = text.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    FotoProfilService.instance.load(_userId);

    final rawNama = widget.user?['nama']?.toString() ?? widget.user?['name']?.toString() ?? '';
    final initialNama = (rawNama != '-' && rawNama.isNotEmpty) ? rawNama : '';

    final rawHp = widget.user?['no_hp']?.toString() ?? widget.user?['phone']?.toString() ?? '';
    var cleanWa = (rawHp != '-' && rawHp.isNotEmpty) ? rawHp.replaceAll(RegExp(r'\D'), '') : '';
    if (cleanWa.startsWith('62')) {
      cleanWa = cleanWa.substring(2);
    } else if (cleanWa.startsWith('0')) {
      cleanWa = cleanWa.substring(1);
    }

    final p = _programStudi;
    final j = _jurusan;
    String prodiJurusanText = '';
    if (p != '-' && j != '-') {
      prodiJurusanText = p == j ? p : '$p - $j';
    } else if (p != '-') {
      prodiJurusanText = p;
    } else if (j != '-') {
      prodiJurusanText = j;
    }

    _namaController = TextEditingController(text: initialNama);
    _waController = TextEditingController(text: cleanWa);
    _prodiJurusanController = TextEditingController(text: prodiJurusanText);
    _lineController = TextEditingController(
      text: widget.user?['id_line']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _waController.dispose();
    _prodiJurusanController.dispose();
    _lineController.dispose();
    super.dispose();
  }

  Future<void> _handlePickPhoto(bool hasExistingPhoto) async {
    await FotoProfilService.showPhotoPickerBottomSheet(
      context: context,
      hasExistingPhoto: hasExistingPhoto,
      onPhotoSelected: (bytes, fileName) async {
        await FotoProfilService.instance.save(_userId, bytes);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil diperbarui'),
              backgroundColor: InventaColors.success,
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
      onPhotoRemoved: () async {
        await FotoProfilService.instance.clear(_userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil dihapus'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }

  Future<void> _submitSave() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final prodiJurusan = _prodiJurusanController.text.trim();
    String newProdi = _programStudi;
    String newJurusan = _jurusan;
    if (prodiJurusan.isNotEmpty && prodiJurusan != '-') {
      if (prodiJurusan.contains(' - ')) {
        final parts = prodiJurusan.split(' - ');
        newProdi = parts[0].trim();
        newJurusan = parts[1].trim();
      } else if (prodiJurusan.contains(' • ')) {
        final parts = prodiJurusan.split(' • ');
        newProdi = parts[0].trim();
        newJurusan = parts[1].trim();
      } else {
        newProdi = prodiJurusan;
        newJurusan = prodiJurusan;
      }
    }

    final waNumber = _waController.text.trim();
    final updated = {
      'nama': _namaController.text.trim().isNotEmpty ? _namaController.text.trim() : '-',
      'nim': _nim,
      'jurusan': newJurusan,
      'program_studi': newProdi,
      'email': _email,
      'no_hp': waNumber.isNotEmpty ? '+62 $waNumber' : '-',
      'id_line': _lineController.text.trim(),
      'foto_profil': FotoProfilService.instance.fotoNotifier.value != null ? 'custom_avatar' : null,
    };

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nama_$_userId', updated['nama']!);
      await prefs.setString('no_hp_$_userId', updated['no_hp']!);
      await SessionService.instance.saveAcademicData(
        userId: _userId,
        email: _email != '-' ? _email : null,
        nim: _nim != '-' ? _nim : null,
        prodi: newProdi,
        jurusan: newJurusan,
      );
      await SessionService.instance.updateUserData(updated);

      if (widget.onSaveProfil != null) {
        await widget.onSaveProfil!(updated);
      } else {
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl;
        if (token != null && token.isNotEmpty && baseUrl != null && baseUrl.isNotEmpty) {
          final authService = AuthService(baseUrl: baseUrl);
          try {
            await authService.updateProfil(
              accessToken: token,
              nama: updated['nama'],
              noHp: updated['no_hp'],
            );
          } finally {
            authService.close();
          }
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan profil berhasil disimpan'),
          backgroundColor: InventaColors.success,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.pop(context, updated);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menyimpan perubahan profil.'),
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
          'Edit Profil',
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
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Bagian Foto Profil
                _buildAvatarSection(),
                const SizedBox(height: 20),

                // Bagian Data Akademik Terverifikasi
                _buildDataAkademikSection(),
                const SizedBox(height: 20),

                // Bagian Informasi Kontak & Diri
                _buildInformasiKontakSection(),
                const SizedBox(height: 24),

                // Tombol Simpan Perubahan
                _buildSaveButton(),
                const SizedBox(height: 10),

                // Tombol Batal
                _buildCancelButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    return ValueListenableBuilder<Uint8List?>(
      valueListenable: FotoProfilService.instance.fotoNotifier,
      builder: (context, fotoBytes, _) {
        final hasPhoto = fotoBytes != null;

        return Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A0D2852),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: hasPhoto
                        ? Image.memory(
                            fotoBytes,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            color: const Color(0xFF0D5BB5),
                            child: Center(
                              child: Text(
                                _initials,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: InkWell(
                    onTap: () => _handlePickPhoto(hasPhoto),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D5BB5),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x220D5BB5),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => _handlePickPhoto(hasPhoto),
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ubah Foto Profil',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0D5BB5),
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.edit_outlined,
                      size: 14,
                      color: Color(0xFF0D5BB5),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Format JPG/PNG maks. 2MB. Gunakan pas\nfoto resmi dan wajah terlihat jelas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
                height: 1.35,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDataAkademikSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.school_outlined,
                  size: 18,
                  color: Color(0xFF0D5BB5),
                ),
                SizedBox(width: 6),
                Text(
                  'Data Akademik\nTerverifikasi',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111C2D),
                    height: 1.2,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4FE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD6E4FF)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.lock_rounded,
                    size: 12,
                    color: Color(0xFF1D4ED8),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Tersinkronisasi',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Kartu Data Terkunci (Read-Only)
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080D2852),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. NIM
              _buildLockedField(
                label: 'Nomor Induk Mahasiswa (NIM)',
                value: _nim,
                trailingIcon: Icons.lock_outline_rounded,
              ),
              const SizedBox(height: 14),

              // 2. Jurusan & Prodi
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Jurusan & Program Studi',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF4FE),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFD6E4FF)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prodiJurusanController,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111C2D),
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: 'Contoh: D3 Teknik Telekomunikasi - Teknik Elektro',
                              hintStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: Color(0xFF94A3B8),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. Email Institusi
              _buildLockedField(
                label: 'Email Institusi Polines',
                value: _email,
                badgeText: 'Aktif',
                badgeColor: const Color(0xFFD1FADF),
                badgeTextColor: const Color(0xFF08745A),
                trailingIcon: Icons.check_circle_rounded,
                trailingIconColor: const Color(0xFF08745A),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLockedField({
    required String label,
    required String value,
    String? badgeText,
    Color? badgeColor,
    Color? badgeTextColor,
    required IconData trailingIcon,
    Color? trailingIconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            Icon(
              trailingIcon,
              size: 14,
              color: trailingIconColor ?? const Color(0xFF94A3B8),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF4FE),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFD6E4FF)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111C2D),
                  ),
                ),
              ),
              if (badgeText != null) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInformasiKontakSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(
              Icons.badge_outlined,
              size: 18,
              color: Color(0xFF0D5BB5),
            ),
            SizedBox(width: 6),
            Text(
              'Informasi Kontak & Diri',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111C2D),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080D2852),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Nama Lengkap (Sesuai KTM)
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                  children: [
                    TextSpan(text: 'Nama Lengkap (Sesuai KTM) '),
                    TextSpan(
                      text: '*',
                      style: TextStyle(color: InventaColors.error),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _namaController,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111C2D),
                ),
                decoration: _fieldDecoration(
                  hintText: 'Nama Lengkap Mahasiswa',
                ),
                validator: (val) {
                  if ((val ?? '').trim().isEmpty) {
                    return 'Nama lengkap wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 2. Nomor WhatsApp Aktif
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Nomor WhatsApp Aktif',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  Text(
                    '*Wajib',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: InventaColors.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFD6E4FF)),
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '+62',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111C2D),
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 24,
                      color: const Color(0xFFCBD5E1),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _waController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111C2D),
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          border: InputBorder.none,
                          hintText: '81234567890',
                          hintStyle: TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 13,
                          ),
                        ),
                        validator: (val) {
                          final text = (val ?? '').trim();
                          if (text.isEmpty) {
                            return 'Nomor WhatsApp wajib diisi.';
                          }
                          if (text.startsWith('0')) {
                            return 'Tanpa awalan 0 (masukkan nomor setelah +62).';
                          }
                          final digits = text.replaceAll(RegExp(r'\D'), '');
                          if (digits.length < 9 || digits.length > 13) {
                            return 'Nomor WhatsApp harus 9 - 13 digit angka.';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: Color(0xFF15558E),
                  ),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Digunakan untuk notifikasi jatuh tempo, konfirmasi verifikasi, dan serah terima alat UKM.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. ID Line / Kontak Alternatif
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'ID Line / Kontak Alternatif',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                  Text(
                    'Opsional',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _lineController,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111C2D),
                ),
                decoration: _fieldDecoration(
                  hintText: '@username',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration({required String hintText}) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFEFF4FE),
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6E4FF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF07549F), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: InventaColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: InventaColors.error, width: 1.4),
      ),
    );
  }

  Widget _buildSaveButton() {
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
        onPressed: _isLoading ? null : _submitSave,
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
                Icons.assignment_turned_in_outlined,
                size: 18,
                color: Colors.white,
              ),
        label: Text(
          _isLoading ? 'Menyimpan...' : 'Simpan Perubahan',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildCancelButton() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6E4FF)),
      ),
      child: TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(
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
