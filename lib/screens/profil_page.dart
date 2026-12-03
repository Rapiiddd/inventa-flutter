import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../services/katalog_service.dart';
import '../services/session_service.dart';
import 'edit_profil_page.dart';
import 'ganti_kata_sandi_page.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({
    super.key,
    this.user,
    this.onLogout,
    this.onSaveProfil,
    this.onUbahPassword,
    this.onUploadFoto,
    this.authService,
  });

  final Map<String, dynamic>? user;
  final VoidCallback? onLogout;
  final Future<void> Function(Map<String, dynamic> updatedData)? onSaveProfil;
  final Future<void> Function(String newPassword)? onUbahPassword;
  final void Function(Uint8List bytes)? onUploadFoto;
  final AuthService? authService;

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  late Map<String, dynamic> _userData;
  String _passwordUpdatedLabel = '3 bulan lalu';
  Uint8List? _fotoKtmBytes;

  // ── Foto Profil (terpisah dari foto KTM) ─────────────────────────────────
  Uint8List? _fotoProfil;
  bool _isUploadingProfil = false;

  String get _userId =>
      _userData['id']?.toString() ??
      _userData['userId']?.toString() ??
      _userData['nim']?.toString() ??
      _userData['email']?.toString() ??
      'guest';

  @override
  void initState() {
    super.initState();
    _initUserData();
    FotoProfilService.instance.fotoNotifier.addListener(_onFotoNotifierChanged);
    _loadAcademicFromPrefs();
    _loadFotoKtm();
    _loadFotoProfil();
    _syncProfileFromServer();
    _loadPasswordUpdatedAt();
    _loadStatistikPeminjaman();
  }

  @override
  void dispose() {
    FotoProfilService.instance.fotoNotifier.removeListener(_onFotoNotifierChanged);
    super.dispose();
  }

  void _onFotoNotifierChanged() {
    if (!mounted) return;
    final latest = FotoProfilService.instance.fotoNotifier.value;
    if (_fotoProfil != latest) {
      setState(() => _fotoProfil = latest);
    }
  }

  Future<void> _syncProfileFromServer() async {
    final token = SessionService.instance.accessToken;
    if (token == null || token.isEmpty) return;

    final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
    final ownedSvc = widget.authService == null
        ? AuthService(baseUrl: baseUrl)
        : null;
    final svc = widget.authService ?? ownedSvc!;

    try {
      final remoteUser = await svc.getMe(accessToken: token);
      if (remoteUser.isEmpty || !mounted) return;

      await SessionService.instance.updateUserData(remoteUser);

      final serverFotoProfil = remoteUser['foto_profil']?.toString();
      final serverFotoProfilUrl = remoteUser['foto_profil_url']?.toString();
      final serverFotoKtm = remoteUser['foto_ktm']?.toString();

      setState(() {
        if (remoteUser['nama'] != null && remoteUser['nama'].toString().trim().isNotEmpty) {
          _userData['nama'] = remoteUser['nama'].toString().trim();
        }
        if (remoteUser['no_hp'] != null && remoteUser['no_hp'].toString().trim().isNotEmpty) {
          _userData['no_hp'] = remoteUser['no_hp'].toString().trim();
        }
        if (remoteUser['prodi_id'] != null) {
          _userData['prodi_id'] = remoteUser['prodi_id'];
        }
        if (remoteUser['program_studi'] != null &&
            remoteUser['program_studi'].toString().trim().isNotEmpty) {
          _userData['program_studi'] = remoteUser['program_studi'].toString().trim();
        }
        _userData['foto_profil'] =
            (serverFotoProfil != null && serverFotoProfil.trim().isNotEmpty)
                ? serverFotoProfil.trim()
                : null;
        if (serverFotoKtm != null && serverFotoKtm.trim().isNotEmpty) {
          _userData['foto_ktm'] = serverFotoKtm.trim();
        }
      });

      final effectiveProfilSource =
          (serverFotoProfilUrl != null && serverFotoProfilUrl.trim().isNotEmpty)
              ? serverFotoProfilUrl.trim()
              : serverFotoProfil;

      if (effectiveProfilSource != null && effectiveProfilSource.isNotEmpty) {
        final bytes = await FotoProfilService.instance.loadFromServer(
          userId: _userId,
          fotoProfilValue: effectiveProfilSource,
          baseUrl: baseUrl,
        );
        if (bytes != null && mounted) {
          setState(() => _fotoProfil = bytes);
        }
      }

      if (_fotoKtmBytes == null &&
          serverFotoKtm != null &&
          serverFotoKtm.trim().isNotEmpty) {
        await _loadFotoKtm();
      }
    } catch (_) {
      // Abaikan apabila sedang offline
    } finally {
      ownedSvc?.close();
    }
  }

  Future<void> _loadPasswordUpdatedAt() async {
    final prefs = EncryptedSharedPreferences();
    Future<String> safeGet(String key) async {
      try {
        return await prefs.getString(key);
      } catch (_) {
        return '';
      }
    }

    final rawById = await safeGet('password_updated_at_$_userId');
    final email = widget.user?['email']?.toString().trim().toLowerCase() ?? '';
    final rawByEmail = email.isNotEmpty
        ? await safeGet('password_updated_at_email_$email')
        : '';

    final dtById = rawById.isNotEmpty ? DateTime.tryParse(rawById) : null;
    final dtByEmail = rawByEmail.isNotEmpty ? DateTime.tryParse(rawByEmail) : null;

    DateTime? updatedAt;
    if (dtById != null && dtByEmail != null) {
      updatedAt = dtById.isAfter(dtByEmail) ? dtById : dtByEmail;
    } else {
      updatedAt = dtById ?? dtByEmail;
    }
    if (updatedAt == null) return;

    final diff = DateTime.now().difference(updatedAt);
    final String label;
    if (diff.inMinutes < 1) {
      label = 'baru saja';
    } else if (diff.inHours < 1) {
      label = '${diff.inMinutes} menit lalu';
    } else if (diff.inDays < 1) {
      label = '${diff.inHours} jam lalu';
    } else if (diff.inDays < 30) {
      label = '${diff.inDays} hari lalu';
    } else {
      label = '${(diff.inDays / 30).floor()} bulan lalu';
    }

    if (mounted) {
      setState(() {
        _passwordUpdatedLabel = label;
      });
    }
  }

  Future<void> _loadStatistikPeminjaman() async {
    final katalogService = KatalogService();
    try {
      final list = await katalogService.getRiwayatPeminjaman();
      final totalPinjam = list.length;

      int selesaiCount = 0;
      int terlambatCount = 0;
      int totalDenda = 0;

      for (final item in list) {
        final status = (item['status'] ?? '').toString().toLowerCase();
        if (status.contains('terlambat')) {
          selesaiCount++;
          terlambatCount++;
        } else if (status.contains('kembali') || status.contains('selesai')) {
          selesaiCount++;
        }

        final rawDenda = item['denda'];
        if (rawDenda != null) {
          final parsed = num.tryParse(rawDenda.toString()) ?? 0;
          totalDenda += parsed.toInt();
        }
      }

      final tepatWaktu = selesaiCount == 0
          ? '100%'
          : '${(((selesaiCount - terlambatCount) / selesaiCount) * 100).round()}%';

      if (mounted) {
        setState(() {
          _userData['total_pinjam'] = totalPinjam;
          _userData['tepat_waktu'] = tepatWaktu;
          _userData['bebas_denda'] = 'Rp $totalDenda';
        });
      }
    } catch (_) {
      // Abaikan jika gagal memuat statistik peminjaman
    } finally {
      katalogService.close();
    }
  }

  void _initUserData() {
    final user = widget.user ?? SessionService.instance.currentUser ?? {};
    final rawNama = user['nama']?.toString() ?? user['name']?.toString();
    final rawNim = user['nim']?.toString();
    final rawEmail = user['email']?.toString();
    final rawHp = user['no_hp']?.toString() ?? user['phone']?.toString();
    final rawProdi = user['program_studi']?.toString() ?? user['prodi']?.toString();
    final rawJurusan = user['jurusan']?.toString();
    final rawSemester = user['semester']?.toString();
    final rawFotoKtm = user['foto_ktm']?.toString();
    final rawFotoProfil = user['foto_profil']?.toString();

    _userData = {
      'id': user['id'] ?? user['userId'],
      'nama': (rawNama != null && rawNama.trim().isNotEmpty && rawNama != '-') ? rawNama.trim() : '-',
      'nim': (rawNim != null && rawNim.trim().isNotEmpty && rawNim != '-') ? rawNim.trim() : '-',
      'prodi_id': user['prodi_id'] ?? SessionService.instance.currentUser?['prodi_id'],
      'program_studi': (rawProdi != null && rawProdi.trim().isNotEmpty && rawProdi != '-') ? rawProdi.trim() : '-',
      'jurusan': (rawJurusan != null && rawJurusan.trim().isNotEmpty && rawJurusan != '-') ? rawJurusan.trim() : '-',
      'semester': (rawSemester != null && rawSemester.trim().isNotEmpty && rawSemester.trim() != '-') ? rawSemester.trim() : null,
      'email': (rawEmail != null && rawEmail.trim().isNotEmpty && rawEmail != '-') ? rawEmail.trim() : '-',
      'no_hp': (rawHp != null && rawHp.trim().isNotEmpty && rawHp != '-') ? rawHp.trim() : '-',
      'foto_ktm': (rawFotoKtm != null && rawFotoKtm.trim().isNotEmpty && rawFotoKtm != '-') ? rawFotoKtm.trim() : null,
      // Kolom foto_profil dari tabel pengguna (terpisah dari foto_ktm)
      'foto_profil': (rawFotoProfil != null && rawFotoProfil.trim().isNotEmpty && rawFotoProfil != '-') ? rawFotoProfil.trim() : null,
      'total_pinjam': user['total_pinjam'] ?? 0,
      'tepat_waktu': user['tepat_waktu'] ?? '100%',
      'bebas_denda': user['bebas_denda'] ?? 'Rp 0',
    };
  }

  Future<void> _loadFotoKtm() async {
    final rawFoto = _userData['foto_ktm']?.toString();
    if (rawFoto != null && rawFoto.isNotEmpty) {
      // Jika berupa nama file / URL dari server (mis. 5_1733000000.jpg)
      final isLikelyFileOrUrl = rawFoto.startsWith('http') ||
          rawFoto.endsWith('.jpg') ||
          rawFoto.endsWith('.jpeg') ||
          rawFoto.endsWith('.png') ||
          rawFoto.contains('/');
      if (isLikelyFileOrUrl) {
        final ktmUrl = AuthService.resolveMediaUrl(
          rawFoto,
          defaultFolder: 'foto_ktm',
        );
        if (ktmUrl != null) {
          try {
            final resp = await http
                .get(Uri.parse(ktmUrl))
                .timeout(const Duration(seconds: 15));
            if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
              if (mounted) {
                setState(() => _fotoKtmBytes = resp.bodyBytes);
              }
              return;
            }
          } catch (_) {}
        }
      } else {
        try {
          String cleanBase64 = rawFoto;
          if (cleanBase64.contains(',')) {
            cleanBase64 = cleanBase64.split(',').last;
          }
          cleanBase64 = cleanBase64.replaceAll(RegExp(r'\s+'), '');
          final bytes = base64Decode(cleanBase64);
          if (bytes.isNotEmpty) {
            if (mounted) {
              setState(() {
                _fotoKtmBytes = bytes;
              });
            }
            return;
          }
        } catch (_) {}
      }
    }

    // Cek juga dari EncryptedSharedPreferences bila tersimpan saat register/sesi sebelumnya
    // Hanya cari key foto_ktm (foto profil sudah dipisah ke _loadFotoProfil)
    try {
      final prefs = EncryptedSharedPreferences();
      final keys = [
        'foto_ktm_$_userId',
        if (_userData['nim'] != null && _userData['nim'] != '-') 'foto_ktm_${_userData['nim']}',
        if (_userData['email'] != null && _userData['email'] != '-') 'foto_ktm_${_userData['email']}',
      ];
      for (final k in keys) {
        String b64 = '';
        try {
          b64 = await prefs.getString(k);
        } catch (_) {
          b64 = '';
        }
        if (b64.isNotEmpty) {
          String clean = b64.contains(',') ? b64.split(',').last : b64;
          clean = clean.replaceAll(RegExp(r'\s+'), '');
          final bytes = base64Decode(clean);
          if (bytes.isNotEmpty && mounted) {
            setState(() {
              _fotoKtmBytes = bytes;
            });
            break;
          }
        }
      }
    } catch (_) {}
  }

  /// Memuat foto profil dari kolom `foto_profil` tabel pengguna.
  /// File disimpan di storage server.
  /// Prioritas: cache bytes lokal → URL server (foto_profil dari DB)
  Future<void> _loadFotoProfil() async {
    final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
    final fotoProfilValue = _userData['foto_profil']?.toString();

    // 1. Coba dari cache SharedPreferences lokal
    final cachedBytes = await FotoProfilService.instance.load(_userId);
    if (cachedBytes != null && mounted) {
      setState(() => _fotoProfil = cachedBytes);
      // Tetap perbarui URL notifier jika ada nilai dari DB
      if (fotoProfilValue != null &&
          fotoProfilValue.isNotEmpty &&
          fotoProfilValue != 'custom_avatar') {
        final resolved = AuthService.resolveMediaUrl(
          fotoProfilValue,
          baseUrl: baseUrl,
          defaultFolder: 'profil',
        );
        if (resolved != null) {
          await FotoProfilService.instance.saveUrl(_userId, resolved);
        }
      }
      return;
    }

    // 2. Coba dari kolom foto_profil (nama file / path / URL dari server DB)
    if (fotoProfilValue != null &&
        fotoProfilValue.isNotEmpty &&
        fotoProfilValue != 'custom_avatar') {
      final bytes = await FotoProfilService.instance.loadFromServer(
        userId: _userId,
        fotoProfilValue: fotoProfilValue,
        baseUrl: baseUrl,
      );
      if (bytes != null && mounted) {
        setState(() => _fotoProfil = bytes);
      }
    }
  }

  /// Pilih & upload foto profil (JPG/JPEG/PNG, maks 2 MB).
  /// Tersimpan di storage server.
  /// Data diambil dari kolom `foto_profil` di tabel pengguna.
  Future<void> _pickAndUploadFotoProfil() async {
    await FotoProfilService.showPhotoPickerBottomSheet(
      context: context,
      hasExistingPhoto: _fotoProfil != null ||
          (_userData['foto_profil'] != null &&
              _userData['foto_profil'] != 'custom_avatar'),
      onPhotoSelected: (Uint8List bytes, String fileName) async {
        // Preview sementara
        if (mounted) {
          setState(() {
            _fotoProfil = bytes;
            _isUploadingProfil = true;
          });
        }

        // Simpan ke cache lokal
        await FotoProfilService.instance.save(_userId, bytes);

        // Upload ke server
        String? serverMsg;
        final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
        final ownedSvc = widget.authService == null
            ? AuthService(baseUrl: baseUrl)
            : null;
        try {
          final token = SessionService.instance.accessToken;
          final svc = widget.authService ?? ownedSvc!;
          if (token != null && token.isNotEmpty) {
            final namaFile = await svc.updateFotoProfil(
              profilBytes: bytes,
              accessToken: token,
              fileName: fileName,
            );
            if (namaFile != null) {
              final resolvedUrl = AuthService.resolveMediaUrl(
                namaFile,
                baseUrl: baseUrl,
                defaultFolder: 'profil',
              );
              await SessionService.instance.updateUserData({
                'foto_profil': namaFile,
                if (resolvedUrl != null) 'foto_profil_url': resolvedUrl,
              });
              if (mounted) {
                setState(() => _userData['foto_profil'] = namaFile);
              }
              if (resolvedUrl != null) {
                await FotoProfilService.instance.saveUrl(_userId, resolvedUrl);
              }
            }
          } else {
            serverMsg = 'Token tidak ditemukan, foto hanya disimpan lokal.';
          }
        } catch (e) {
          serverMsg = 'Upload gagal: $e';
        } finally {
          ownedSvc?.close();
        }

        if (mounted) {
          setState(() => _isUploadingProfil = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(serverMsg ?? 'Foto profil berhasil diperbarui.'),
              backgroundColor: serverMsg != null
                  ? const Color(0xFFD92D20)
                  : const Color(0xFF12B76A),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      onPhotoRemoved: () async {
        final token = SessionService.instance.accessToken;
        final baseUrl = AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api';
        final ownedSvc = widget.authService == null
            ? AuthService(baseUrl: baseUrl)
            : null;
        try {
          final svc = widget.authService ?? ownedSvc!;
          if (token != null && token.isNotEmpty) {
            await svc.deleteFotoProfil(accessToken: token);
          }
        } catch (_) {
        } finally {
          ownedSvc?.close();
        }
        await FotoProfilService.instance.clear(_userId);
        await SessionService.instance.updateUserData({
          'foto_profil': null,
          'foto_profil_url': null,
        });
        if (mounted) {
          setState(() {
            _fotoProfil = null;
            _userData['foto_profil'] = null;
          });
        }
      },
    );
  }

  Future<void> _loadAcademicFromPrefs() async {
    final user = widget.user ?? SessionService.instance.currentUser ?? {};
    final id = user['id']?.toString() ?? user['userId']?.toString();
    final email = user['email']?.toString();
    final nim = user['nim']?.toString();

    final academic = await SessionService.instance.getAcademicData(
      email: email,
      nim: nim,
      id: id,
    );

    final prodi = academic['prodi'];
    final jurusan = academic['jurusan'];
    final semester = academic['semester'];

    if (!mounted) return;
    setState(() {
      if ((_userData['program_studi'] == '-' || _userData['program_studi'] == null) && prodi != null && prodi.isNotEmpty) {
        _userData['program_studi'] = prodi;
      }
      if ((_userData['jurusan'] == '-' || _userData['jurusan'] == null) && jurusan != null && jurusan.isNotEmpty) {
        _userData['jurusan'] = jurusan;
      }
      if (_userData['semester'] == null && semester != null && semester.isNotEmpty && semester != '-') {
        _userData['semester'] = semester;
      }
    });
  }

  String _getInitials(String? name) {
    final text = (name ?? '').trim();
    if (text.isEmpty || text == '-') return '?';
    final parts = text.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  void _showKtmDialog() {
    Uint8List? tempPhotoBytes;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final currentSavedPhoto = _fotoKtmBytes;
          final photoToShow = tempPhotoBytes ?? currentSavedPhoto;
          final isPreviewing = tempPhotoBytes != null;

          Future<void> pickNewPhoto() async {
            final picker = ImagePicker();
            try {
              final picked = await picker.pickImage(
                source: ImageSource.gallery,
                maxWidth: 1600,
                maxHeight: 1600,
                imageQuality: 88,
              );
              if (picked == null) return;

              final bytes = await picked.readAsBytes();
              final name = picked.name.toLowerCase();
              final hasValidExt = name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png');

              bool isValidFormat = hasValidExt;
              if (!isValidFormat && bytes.length >= 4) {
                final isJpg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
                final isPng = bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
                isValidFormat = isJpg || isPng;
              }

              if (bytes.isEmpty) {
                if (dialogCtx.mounted) {
                  ScaffoldMessenger.of(dialogCtx).showSnackBar(
                    const SnackBar(
                      content: Text('Foto tidak boleh kosong.'),
                      backgroundColor: Color(0xFFD92D20),
                    ),
                  );
                }
                return;
              }

              if (!isValidFormat) {
                if (dialogCtx.mounted) {
                  ScaffoldMessenger.of(dialogCtx).showSnackBar(
                    const SnackBar(
                      content: Text('Format harus JPG, JPEG, atau PNG.'),
                      backgroundColor: Color(0xFFD92D20),
                    ),
                  );
                }
                return;
              }

              const maxBytes = 2 * 1024 * 1024; // 2 MB
              if (bytes.lengthInBytes > maxBytes) {
                if (dialogCtx.mounted) {
                  ScaffoldMessenger.of(dialogCtx).showSnackBar(
                    const SnackBar(
                      content: Text('Ukuran foto maksimal 2 MB.'),
                      backgroundColor: Color(0xFFD92D20),
                    ),
                  );
                }
                return;
              }

              setDialogState(() {
                tempPhotoBytes = bytes;
              });
            } catch (e) {
              if (dialogCtx.mounted) {
                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                  SnackBar(
                    content: Text('Gagal memilih gambar: $e'),
                    backgroundColor: const Color(0xFFD92D20),
                  ),
                );
              }
            }
          }

          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF004AA0),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.badge_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'KTM DIGITAL POLINES',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: const Color(0xFF004AA0),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF004AA0), Color(0xFF07549F)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF004AA0).withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Avatar Bulat (Ketuk untuk ganti / upload)
                            GestureDetector(
                              onTap: pickNewPhoto,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                      border: Border.all(color: Colors.white, width: 2),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x1F000000),
                                          blurRadius: 4,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    alignment: Alignment.center,
                                    child: photoToShow != null
                                        ? Image.memory(
                                            photoToShow,
                                            width: 58,
                                            height: 58,
                                            fit: BoxFit.cover,
                                          )
                                        : Text(
                                            _getInitials(_userData['nama']),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF004AA0),
                                            ),
                                          ),
                                  ),
                                  // Kamera badge kecil di pojok
                                  Positioned(
                                    bottom: -2,
                                    right: -2,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF004AA0),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 1.5),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        color: Colors.white,
                                        size: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _userData['nama'] ?? '-',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'NIM: ${_userData['nim'] ?? '-'}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_userData['program_studi'] ?? '-'}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  // Tombol kecil "Ubah Foto"
                                  InkWell(
                                    onTap: pickNewPhoto,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.edit_outlined,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          photoToShow != null ? 'Ubah Foto' : 'Upload Foto',
                                          style: GoogleFonts.plusJakartaSans(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.underline,
                                            decorationColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'STATUS: MAHASISWA AKTIF',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Aksi Tombol
                  if (isPreviewing) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setDialogState(() {
                                tempPhotoBytes = null;
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF667085),
                              side: const BorderSide(color: Color(0xFFD0D5DD)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              'Batal',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final bytesToSave = tempPhotoBytes!;
                              // Simpan ke EncryptedSharedPreferences dan state lokal foto_ktm (terpisah dari foto_profil)
                              try {
                                final prefs = EncryptedSharedPreferences();
                                final b64 = base64Encode(bytesToSave);
                                await prefs.setString('foto_ktm_$_userId', b64);
                                if (_userData['nim'] != null && _userData['nim'] != '-') {
                                  await prefs.setString('foto_ktm_${_userData['nim']}', b64);
                                }
                                if (_userData['email'] != null && _userData['email'] != '-') {
                                  await prefs.setString('foto_ktm_${_userData['email']}', b64);
                                }
                                await SessionService.instance.updateUserData({'foto_ktm': b64});
                              } catch (_) {}

                              // ── Upload ke server ──────────────────────────────
                              String? serverMsg;
                              try {
                                final token = SessionService.instance.accessToken;
                                final svc = widget.authService;
                                if (svc != null && token != null && token.isNotEmpty) {
                                  final newNama = await svc.updateFotoKtm(
                                    ktmBytes: bytesToSave,
                                    accessToken: token,
                                  );
                                  if (newNama != null) {
                                    // Perbarui nama file di sesi lokal
                                    await SessionService.instance
                                        .updateUserData({'foto_ktm': newNama});
                                  }
                                } else {
                                  serverMsg = 'Token tidak ditemukan, foto hanya disimpan lokal.';
                                }
                              } catch (e) {
                                serverMsg = 'Upload ke server gagal: $e';
                              }
                              // ─────────────────────────────────────────────────

                              if (mounted) {
                                setState(() {
                                  _fotoKtmBytes = bytesToSave;
                                  _userData['foto_ktm'] = base64Encode(bytesToSave);
                                });
                              }

                              widget.onUploadFoto?.call(bytesToSave);
                              setDialogState(() {
                                tempPhotoBytes = null;
                              });
                              if (dialogCtx.mounted) {
                                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                                  SnackBar(
                                    content: Text(serverMsg ?? 'Foto KTM berhasil disimpan.'),
                                    backgroundColor: serverMsg != null
                                        ? const Color(0xFFD92D20)
                                        : const Color(0xFF12B76A),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF004AA0),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: Text(
                              'Simpan Foto',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF004AA0),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        'Tutup',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Keluar dari Akun?',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        content: Text(
          'Apakah Anda yakin ingin keluar dari INVENTA Polines? Sesi login Anda di perangkat ini akan diakhiri.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: const Color(0xFF475467),
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Batal',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF667085),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await SessionService.instance.clear();
              widget.onLogout?.call();
              if (mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD92D20),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: Text(
              'Keluar',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(_userData['nama'] ?? 'AH');

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FD),
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            _buildAppBar(),

            // Content Scroll
            Expanded(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kartu Profil Utama
                    _buildProfileCard(initials),

                    const SizedBox(height: 18),

                    // Rekam Jejak Peminjaman
                    _buildLoanStatsSection(),

                    const SizedBox(height: 20),

                    // Akun & Keamanan
                    _buildAccountSecuritySection(),

                    const SizedBox(height: 20),

                    // Aktivitas & Berkas Peminjaman
                    _buildActivityFilesSection(),

                    const SizedBox(height: 20),

                    // Bantuan & Informasi
                    _buildHelpInfoSection(),

                    const SizedBox(height: 24),

                    // Tombol Keluar dari Akun
                    _buildLogoutButton(),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  /// App Bar sesuai desain INVENTA
  Widget _buildAppBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Logo INVENTA
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF004D99), Color(0xFF07549F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F004D99),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Judul
          Expanded(
            child: Text(
              'Profil Mahasiswa',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF111C2D),
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          // Bantuan Icon
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Pusat Bantuan: Hubungi admin BEM Polines jika ada kendala.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(
              Icons.help_outline_rounded,
              color: Color(0xFF475467),
              size: 22,
            ),
            splashRadius: 20,
            tooltip: 'Bantuan',
          ),
        ],
      ),
    );
  }

  /// Kartu Profil Mahasiswa Utama
  Widget _buildProfileCard(String initials) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAECF0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Baris Avatar
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar Foto Profil (ketuk untuk ubah, TERPISAH dari foto KTM)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  GestureDetector(
                    onTap: _pickAndUploadFotoProfil,
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF004AA0),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: _isUploadingProfil
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : _fotoProfil != null
                              ? Image.memory(
                                  _fotoProfil!,
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                )
                              : (AuthService.resolveMediaUrl(
                                        _userData['foto_profil']?.toString(),
                                        defaultFolder: 'profil',
                                      ) !=
                                      null)
                                  ? Image.network(
                                      AuthService.resolveMediaUrl(
                                        _userData['foto_profil']?.toString(),
                                        defaultFolder: 'profil',
                                      )!,
                                      width: 58,
                                      height: 58,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Text(
                                        initials,
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      initials,
                                      style: GoogleFonts.plusJakartaSans(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                    ),
                  ),
                  // Badge kamera (ubah foto profil)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: GestureDetector(
                      onTap: _pickAndUploadFotoProfil,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFF004AA0),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          color: Colors.white,
                          size: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Nama Mahasiswa
          Text(
            _userData['nama'] ?? '-',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 4),

          // NIM & Semester
          Row(
            children: [
              Text(
                'NIM ${_userData['nim'] ?? '-'}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475467),
                ),
              ),
              if (_userData['semester'] != null && _userData['semester'] != '-') ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text('•', style: TextStyle(color: Color(0xFF98A2B3))),
                ),
                Text(
                  _userData['semester']!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF004AA0),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),

          // Prodi & Jurusan
          Text(
            _userData['program_studi'] == _userData['jurusan']
                ? (_userData['program_studi'] ?? '-')
                : '${_userData['program_studi'] ?? '-'} • ${_userData['jurusan'] ?? '-'}',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF667085),
            ),
          ),

          const SizedBox(height: 14),

          // Kotak Biru Muda Kontak (Email & WA)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F5FF),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFD0E1FD)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.mail_outline_rounded,
                      color: Color(0xFF004AA0),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _userData['email'] ?? '-',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: const Color(0xFF344054),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Color(0xFF12B76A),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _userData['no_hp'] ?? '-',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: const Color(0xFF344054),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Tombol Dua: KTM Digital & Edit Profil
          Row(
            children: [
              // Tombol KTM Digital
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showKtmDialog,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8F1FC),
                    foregroundColor: const Color(0xFF004AA0),
                    side: const BorderSide(color: Color(0xFFC7DCFA)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  icon: const Icon(Icons.badge_outlined, size: 16, color: Color(0xFF004AA0)),
                  label: Text(
                    'KTM Digital',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF004AA0),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // Tombol Edit Profil
              Expanded(
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE55300), Color(0xFFF97316)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33E55300),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final updated = await Navigator.push<Map<String, dynamic>>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditProfilPage(
                            user: _userData,
                            onSaveProfil: widget.onSaveProfil,
                          ),
                        ),
                      );
                      if (updated != null && mounted) {
                        setState(() {
                          _userData = {..._userData, ...updated};
                        });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 18, color: Colors.white),
                    label: Text(
                      'Edit Profil',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Bagian Rekam Jejak Peminjaman
  Widget _buildLoanStatsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'REKAM JEJAK PEMINJAMAN',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF475467),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),

        // 3 Kartu Statistik
        Row(
          children: [
            // Kartu 1: Total Pinjam
            Expanded(
              child: _buildStatCard(
                icon: Icons.inventory_2_outlined,
                iconColor: const Color(0xFF004AA0),
                iconBgColor: const Color(0xFFE8F1FC),
                value: '${_userData['total_pinjam'] ?? 14}',
                valueColor: const Color(0xFF111C2D),
                label: 'Total Pinjam',
              ),
            ),
            const SizedBox(width: 8),

            // Kartu 2: 100% Tepat Waktu
            Expanded(
              child: _buildStatCard(
                icon: Icons.check_circle_outline_rounded,
                iconColor: const Color(0xFF12B76A),
                iconBgColor: const Color(0xFFD1FADF),
                value: '${_userData['tepat_waktu'] ?? '100%'}',
                valueColor: const Color(0xFF12B76A),
                label: 'Tepat Waktu',
              ),
            ),
            const SizedBox(width: 8),

            // Kartu 3: Bebas Denda
            Expanded(
              child: _buildStatCard(
                icon: Icons.verified_outlined,
                iconColor: const Color(0xFF155EEF),
                iconBgColor: const Color(0xFFE0EAFF),
                value: '${_userData['bebas_denda'] ?? 'Rp 0'}',
                valueColor: const Color(0xFF155EEF),
                label: 'Bebas Denda',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String value,
    required Color valueColor,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEAECF0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x04000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF667085),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Bagian Akun & Keamanan
  Widget _buildAccountSecuritySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AKUN & KEAMANAN',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF475467),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAECF0)),
          ),
          child: Column(
            children: [
              // Ganti Kata Sandi
              _buildSettingItem(
                icon: Icons.history_rounded,
                title: 'Ganti Kata Sandi',
                subtitle: 'Terakhir diperbarui $_passwordUpdatedLabel',
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GantiKataSandiPage(
                        user: _userData,
                        onUbahPassword: widget.onUbahPassword,
                      ),
                    ),
                  );
                  _loadPasswordUpdatedAt();
                },
              ),
              const Divider(height: 1, indent: 56, color: Color(0xFFF2F4F7)),

              // Verifikasi Nomor WhatsApp
              _buildSettingItem(
                icon: Icons.phone_android_rounded,
                title: 'Verifikasi Nomor WhatsApp',
                subtitle: '${_userData['no_hp'] ?? '-'} (Aktif OTP)',
                trailing: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Color(0xFF12B76A), size: 18),
                    SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: Color(0xFF98A2B3), size: 18),
                  ],
                ),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Nomor WhatsApp telah terverifikasi dengan sistem autentikasi Polines.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Bagian Aktivitas & Berkas Peminjaman
  Widget _buildActivityFilesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AKTIVITAS & BERKAS PEMINJAMAN',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF475467),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAECF0)),
          ),
          child: Column(
            children: [
              _buildSettingItem(
                icon: Icons.receipt_long_outlined,
                title: 'Riwayat',
                subtitle: 'Arsip formulir serah terima alat',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Segera hadir: Arsip serah terima alat inventaris.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Bagian Bantuan & Informasi
  Widget _buildHelpInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BANTUAN & INFORMASI',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF475467),
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEAECF0)),
          ),
          child: Column(
            children: [
              _buildSettingItem(
                icon: Icons.info_outline_rounded,
                title: 'Tentang INVENTA Polines',
                subtitle: 'Sistem Manajemen Logistik Kampus v2.4.0',
                onTap: () {
                  showAboutDialog(
                    context: context,
                    applicationName: 'INVENTA Polines',
                    applicationVersion: 'v2.4.0',
                    applicationLegalese: '© 2026 PBL Politeknik Negeri Semarang',
                    children: [
                      const SizedBox(height: 10),
                      Text(
                        'Sistem peminjaman dan pengelolaan inventaris sarana prasarana UKM dan Ormawa Polines.',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tombol Keluar dari Akun
  Widget _buildLogoutButton() {
    return InkWell(
      onTap: _showLogoutConfirmation,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE4E2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFECDCA)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.logout_rounded,
              color: Color(0xFFD92D20),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              'Keluar dari Akun',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFFD92D20),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Item Pengaturan Reusable
  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F1FC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: const Color(0xFF004AA0),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111C2D),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF667085),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ??
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF98A2B3),
                  size: 20,
                ),
          ],
        ),
      ),
    );
  }

  /// Bottom Navigation Bar (Tab Profil Aktif)
  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0C000000),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: 3,
        height: 62,
        backgroundColor: Colors.white,
        elevation: 0,
        indicatorColor: const Color(0xFFE8F1FC),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          if (index == 3) {
            // Sudah di profil
            return;
          }
          Navigator.pop(context, index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF004AA0)),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded, color: Color(0xFF004AA0)),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            selectedIcon: Icon(Icons.notifications_rounded, color: Color(0xFF004AA0)),
            label: 'Notifikasi',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_circle_outlined),
            selectedIcon: Icon(Icons.account_circle_rounded, color: Color(0xFF004AA0)),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
