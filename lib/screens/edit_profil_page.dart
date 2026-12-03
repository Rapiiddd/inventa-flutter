import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../services/session_service.dart';
import '../widgets/inventa_widgets.dart';

/// Halaman Edit Profil Mahasiswa INVENTA.
/// Menampilkan data akademik (NIM, prodi pilih-dropdown, email),
/// serta form edit data kontak (nama, WA, ID Line).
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
  // ── Keys ──────────────────────────────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();

  // ── Controllers ───────────────────────────────────────────────────────────
  late final TextEditingController _namaController;
  late final TextEditingController _waController;
  late final TextEditingController _lineController;

  // ── State ─────────────────────────────────────────────────────────────────
  bool _isLoading = false;

  // Prodi dropdown
  List<ProdiItem> _prodiList = [];
  ProdiItem? _selectedProdi;
  int? _initialProdiId;
  String? _initialProdiNama;
  bool _prodiLoading = true;
  String? _prodiError;

  // ── Helpers ───────────────────────────────────────────────────────────────
  String get _userId =>
      widget.user?['id']?.toString() ??
      widget.user?['userId']?.toString() ??
      widget.user?['nim']?.toString() ??
      widget.user?['email']?.toString() ??
      'guest';

  String get _nim {
    final raw = widget.user?['nim']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-')
        ? raw.trim()
        : '-';
  }

  String get _email {
    final raw = widget.user?['email']?.toString();
    return (raw != null && raw.trim().isNotEmpty && raw != '-')
        ? raw.trim()
        : '-';
  }

  int? get _currentProdiId {
    final raw = _initialProdiId ??
        widget.user?['prodi_id'] ??
        SessionService.instance.currentUser?['prodi_id'];
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  String? get _currentProdiNama {
    final raw = _initialProdiNama ??
        widget.user?['program_studi']?.toString() ??
        widget.user?['prodi']?.toString() ??
        SessionService.instance.currentUser?['program_studi']?.toString();
    if (raw == null) return null;
    final trimmed = raw.trim();
    return (trimmed.isNotEmpty && trimmed != '-') ? trimmed : null;
  }

  String get _initials {
    final text = _namaController.text.trim();
    if (text.isEmpty || text == '-') return '?';
    final parts =
        text.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _initFotoProfil();

    final rawNama =
        widget.user?['nama']?.toString() ??
        widget.user?['name']?.toString() ??
        '';
    final initialNama = (rawNama != '-' && rawNama.isNotEmpty) ? rawNama : '';

    final rawHp =
        widget.user?['no_hp']?.toString() ??
        widget.user?['phone']?.toString() ??
        '';
    var cleanWa =
        (rawHp != '-' && rawHp.isNotEmpty)
            ? rawHp.replaceAll(RegExp(r'\D'), '')
            : '';
    if (cleanWa.startsWith('62')) {
      cleanWa = cleanWa.substring(2);
    } else if (cleanWa.startsWith('0')) {
      cleanWa = cleanWa.substring(1);
    }

    _namaController = TextEditingController(text: initialNama);
    _waController = TextEditingController(text: cleanWa);
    _lineController = TextEditingController(
      text: widget.user?['id_line']?.toString() ?? '',
    );

    final rawProdiId = widget.user?['prodi_id'] ??
        SessionService.instance.currentUser?['prodi_id'];
    _initialProdiId =
        rawProdiId != null ? int.tryParse(rawProdiId.toString()) : null;
    final rawProdiNama = widget.user?['program_studi']?.toString() ??
        widget.user?['prodi']?.toString() ??
        SessionService.instance.currentUser?['program_studi']?.toString();
    if (rawProdiNama != null &&
        rawProdiNama.trim().isNotEmpty &&
        rawProdiNama.trim() != '-') {
      _initialProdiNama = rawProdiNama.trim();
    }

    _loadProdiList();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _waController.dispose();
    _lineController.dispose();
    super.dispose();
  }

  // ── Load Prodi ────────────────────────────────────────────────────────────
  Future<void> _loadProdiList() async {
    setState(() {
      _prodiLoading = true;
      _prodiError = null;
    });
    try {
      final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
      final authService = AuthService(baseUrl: baseUrl);
      try {
        final token = SessionService.instance.accessToken;
        final prodiFuture = authService.getProdiList();
        final meFuture = (token != null && token.isNotEmpty)
            ? authService.getMe(accessToken: token).catchError((_) => <String, dynamic>{})
            : Future.value(<String, dynamic>{});

        final list = await prodiFuture;
        final remoteUser = await meFuture;

        if (remoteUser.isNotEmpty) {
          final remoteProdiId = remoteUser['prodi_id'] != null
              ? int.tryParse(remoteUser['prodi_id'].toString())
              : null;
          final remoteProdiNama = remoteUser['program_studi']?.toString().trim();
          if (remoteProdiId != null) {
            _initialProdiId = remoteProdiId;
          }
          if (remoteProdiNama != null &&
              remoteProdiNama.isNotEmpty &&
              remoteProdiNama != '-') {
            _initialProdiNama = remoteProdiNama;
          }
          await SessionService.instance.updateUserData(remoteUser);
        }

        if (!mounted) return;
        setState(() {
          _prodiList = list;
          _prodiLoading = false;

          // Jika user belum sempat memilih secara manual, pre-select dari DB
          if (_selectedProdi == null) {
            final targetId = _currentProdiId;
            final targetNama = _currentProdiNama?.toLowerCase();

            ProdiItem? matched;
            if (targetId != null) {
              for (final p in list) {
                if (p.id == targetId) {
                  matched = p;
                  break;
                }
              }
            }
            if (matched == null && targetNama != null) {
              for (final p in list) {
                if (p.nama.trim().toLowerCase() == targetNama) {
                  matched = p;
                  break;
                }
              }
            }
            if (matched != null) {
              _selectedProdi = matched;
              _initialProdiId ??= matched.id;
              _initialProdiNama ??= matched.nama;
            }
          }
        });
      } finally {
        authService.close();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _prodiLoading = false;
        _prodiError = 'Gagal memuat daftar prodi.';
      });
    }
  }

  // ── Open Prodi Picker ─────────────────────────────────────────────────────
  Future<void> _openProdiPicker() async {
    if (_prodiLoading) return;
    FocusScope.of(context).unfocus();
    final selected = await showModalBottomSheet<ProdiItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _EditProdiPickerModal(
        prodiList: _prodiList,
        selectedProdi: _selectedProdi,
        isLoading: _prodiLoading,
        errorMessage: _prodiError,
        onRetry: _loadProdiList,
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedProdi = selected;
      });
    }
  }

  // ── Foto Profil ───────────────────────────────────────────────────────────
  Future<void> _initFotoProfil() async {
    final cached = await FotoProfilService.instance.load(_userId);
    if (cached != null) return;
    final rawFoto = widget.user?['foto_profil']?.toString() ??
        SessionService.instance.currentUser?['foto_profil']?.toString();
    if (rawFoto != null && rawFoto.isNotEmpty && rawFoto != 'custom_avatar') {
      await FotoProfilService.instance.loadFromServer(
        userId: _userId,
        fotoProfilValue: rawFoto,
        baseUrl: AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api',
      );
    }
  }

  Future<void> _handlePickPhoto(bool hasExistingPhoto) async {
    await FotoProfilService.showPhotoPickerBottomSheet(
      context: context,
      hasExistingPhoto: hasExistingPhoto,
      onPhotoSelected: (bytes, fileName) async {
        await FotoProfilService.instance.save(_userId, bytes);
        String? errMsg;
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
        if (token != null && token.isNotEmpty) {
          final svc = AuthService(baseUrl: baseUrl);
          try {
            final savedName = await svc.updateFotoProfil(
              profilBytes: bytes,
              accessToken: token,
              fileName: fileName,
            );
            if (savedName != null) {
              final resolvedUrl = AuthService.resolveMediaUrl(
                savedName,
                baseUrl: baseUrl,
                defaultFolder: 'profil',
              );
              await SessionService.instance.updateUserData({
                'foto_profil': savedName,
                if (resolvedUrl != null) 'foto_profil_url': resolvedUrl,
              });
              if (resolvedUrl != null) {
                await FotoProfilService.instance.saveUrl(_userId, resolvedUrl);
              }
            }
          } catch (e) {
            errMsg = 'Gagal mengunggah ke server: $e';
          } finally {
            svc.close();
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errMsg ?? 'Foto profil berhasil diperbarui'),
              backgroundColor:
                  errMsg != null ? InventaColors.error : InventaColors.success,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      onPhotoRemoved: () async {
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
        if (token != null && token.isNotEmpty) {
          final svc = AuthService(baseUrl: baseUrl);
          try {
            await svc.deleteFotoProfil(accessToken: token);
          } catch (_) {
          } finally {
            svc.close();
          }
        }
        await FotoProfilService.instance.clear(_userId);
        await SessionService.instance.updateUserData({
          'foto_profil': null,
          'foto_profil_url': null,
        });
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

  // ── Save Profil ───────────────────────────────────────────────────────────
  Future<void> _submitSave() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final waNumber = _waController.text.trim();
    final currentFotoProfil =
        SessionService.instance.currentUser?['foto_profil'] ??
        widget.user?['foto_profil'];
    final effectiveProdiId = _selectedProdi?.id ?? _initialProdiId;
    final effectiveProdiNama = _selectedProdi?.nama ?? _currentProdiNama ?? '-';
    final bool prodiChanged =
        _selectedProdi != null && _selectedProdi!.id != _initialProdiId;

    final updated = {
      'nama': _namaController.text.trim().isNotEmpty
          ? _namaController.text.trim()
          : '-',
      'nim': _nim,
      'program_studi': effectiveProdiNama,
      'prodi_id': effectiveProdiId,
      'email': _email,
      'no_hp': waNumber.isNotEmpty ? '+62 $waNumber' : '-',
      'id_line': _lineController.text.trim(),
      'foto_profil': currentFotoProfil == 'custom_avatar'
          ? null
          : currentFotoProfil,
    };

    try {
      final prefs = EncryptedSharedPreferences();
      await prefs.setString('nama_$_userId', updated['nama'] as String);
      await prefs.setString('no_hp_$_userId', updated['no_hp'] as String);
      await SessionService.instance.saveAcademicData(
        userId: _userId,
        email: _email != '-' ? _email : null,
        nim: _nim != '-' ? _nim : null,
        prodi: effectiveProdiNama != '-' ? effectiveProdiNama : null,
        jurusan: effectiveProdiNama != '-' ? effectiveProdiNama : null,
      );
      await SessionService.instance.updateUserData(updated);

      if (widget.onSaveProfil != null) {
        await widget.onSaveProfil!(updated);
      } else {
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl;
        if (token != null &&
            token.isNotEmpty &&
            baseUrl != null &&
            baseUrl.isNotEmpty) {
          final authService = AuthService(baseUrl: baseUrl);
          try {
            await authService.updateProfil(
              accessToken: token,
              nama: updated['nama'] as String?,
              noHp: updated['no_hp'] as String?,
              prodiId: prodiChanged ? _selectedProdi!.id : null,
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

  // ── Build ─────────────────────────────────────────────────────────────────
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
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF111C2D)),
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
          child: Container(color: const Color(0xFFEDF2F7), height: 1),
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

                // Bagian Data Akademik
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

  // ── Avatar Section ────────────────────────────────────────────────────────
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

  // ── Data Akademik Section ─────────────────────────────────────────────────
  Widget _buildDataAkademikSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Icon(Icons.school_outlined, size: 18, color: Color(0xFF0D5BB5)),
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
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4FE),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFD6E4FF)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_rounded,
                      size: 12, color: Color(0xFF1D4ED8)),
                  SizedBox(width: 4),
                  Text(
                    'Dapat Diubah',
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
              // 1. NIM (terkunci)
              _buildLockedField(
                label: 'Nomor Induk Mahasiswa (NIM)',
                value: _nim,
                trailingIcon: Icons.lock_outline_rounded,
              ),
              const SizedBox(height: 14),

              // 2. Program Studi (dropdown)
              _buildProdiDropdown(),
              const SizedBox(height: 14),

              // 3. Email Institusi (terkunci)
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

  Widget _buildProdiDropdown() {
    final displayProdi = _selectedProdi?.nama ?? _currentProdiNama;
    final hasValue = displayProdi != null && displayProdi.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: const TextSpan(
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
                children: [
                  TextSpan(text: 'Program Studi '),
                  TextSpan(
                    text: '*',
                    style: TextStyle(color: Color(0xFFEF520A)),
                  ),
                ],
              ),
            ),
            if (_prodiLoading)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: Color(0xFF0D5BB5),
                ),
              )
            else if (_prodiError != null)
              GestureDetector(
                onTap: _loadProdiList,
                child: const Row(
                  children: [
                    Icon(Icons.refresh_rounded,
                        size: 13, color: Color(0xFFEF520A)),
                    SizedBox(width: 3),
                    Text(
                      'Muat ulang',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFFEF520A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        FormField<ProdiItem>(
          key: ValueKey('${_selectedProdi?.id ?? _initialProdiId ?? ''}_${displayProdi ?? ''}'),
          initialValue: _selectedProdi,
          validator: (_) {
            if (!hasValue && _initialProdiId == null) {
              return 'Program studi wajib dipilih.';
            }
            return null;
          },
          builder: (state) {
            final hasError = state.hasError;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: _prodiLoading ? null : _openProdiPicker,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF4FE),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: hasError
                            ? const Color(0xFFEF520A)
                            : const Color(0xFFD6E4FF),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.account_tree_outlined,
                          color: Color(0xFF64748B),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: hasValue
                              ? Text(
                                  displayProdi,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111C2D),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : _prodiLoading
                                  ? const Text(
                                      'Memuat daftar program studi...',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    )
                                  : Text(
                                      _prodiError ?? 'Pilih Program Studi',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.normal,
                                        color: _prodiError != null
                                            ? const Color(0xFFEF520A)
                                            : const Color(0xFF94A3B8),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasError)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, top: 5),
                    child: Text(
                      state.errorText ?? '',
                      style: const TextStyle(
                        color: Color(0xFFEF520A),
                        fontSize: 11,
                      ),
                    ),
                  ),
              ],
            );
          },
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

  // ── Kontak Section ────────────────────────────────────────────────────────
  Widget _buildInformasiKontakSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.badge_outlined, size: 18, color: Color(0xFF0D5BB5)),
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
              // 1. Nama Lengkap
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
                decoration: _fieldDecoration(hintText: 'Nama Lengkap Mahasiswa'),
                validator: (val) {
                  if ((val ?? '').trim().isEmpty) {
                    return 'Nama lengkap wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 2. Nomor WhatsApp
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
                  Icon(Icons.info_outline_rounded,
                      size: 13, color: Color(0xFF15558E)),
                  SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Pastikan nomor WhatsApp aktif dan dapat menerima pesan. Nomor ini akan digunakan untuk dihubungi admin ukm.',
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
            ],
          ),
        ),
      ],
    );
  }

  // ── Input Decoration ──────────────────────────────────────────────────────
  InputDecoration _fieldDecoration({required String hintText}) {
    return InputDecoration(
      isDense: true,
      filled: true,
      fillColor: const Color(0xFFEFF4FE),
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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

  // ── Buttons ───────────────────────────────────────────────────────────────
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

// ── Prodi Picker Modal ────────────────────────────────────────────────────────
class _EditProdiPickerModal extends StatefulWidget {
  const _EditProdiPickerModal({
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
  State<_EditProdiPickerModal> createState() => _EditProdiPickerModalState();
}

class _EditProdiPickerModalState extends State<_EditProdiPickerModal> {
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

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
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
                      color: Color(0xFF111C2D),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  color: const Color(0xFF64748B),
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
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF111C2D)),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFEFF4FE),
                hintText: 'Cari program studi...',
                hintStyle: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13.5,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: Color(0xFF64748B),
                ),
                suffixIcon: _keyword.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        color: const Color(0xFF64748B),
                        onPressed: () => _searchC.clear(),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFD6E4FF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: Color(0xFF0D5BB5),
                    width: 1.4,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEDF2F7)),

          // List konten
          Expanded(
            child: Builder(
              builder: (context) {
                if (widget.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF0D5BB5),
                    ),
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
                            color: Color(0xFFEF520A),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            widget.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF334155),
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
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _keyword.isEmpty
                                ? 'Belum ada data program studi.'
                                : 'Tidak ada prodi yang cocok dengan "$_keyword".',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 1,
                    indent: 20,
                    endIndent: 20,
                    color: Color(0xFFEDF2F7),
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
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF0D5BB5)
                              : const Color(0xFF111C2D),
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: Color(0xFF0D5BB5),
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
    );
  }
}
