import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk mengelola foto profil mahasiswa.
///
/// Foto profil (kolom `foto_profil` di tabel pengguna) TERPISAH dari foto KTM.
/// File disimpan di server: /var/www/html/inventa/storage/app/public/profil/
///
/// Prioritas tampilan:
///   1. Bytes lokal (foto baru dipilih dari device, belum di-upload)
///   2. Bytes yang sudah disimpan di SharedPreferences (cache lokal)
///   3. Gambar dari URL server (foto_profil dari database)
class FotoProfilService {
  FotoProfilService._();
  static final FotoProfilService instance = FotoProfilService._();

  /// ValueNotifier global untuk menyinkronkan foto profil (bytes) di seluruh aplikasi.
  final ValueNotifier<Uint8List?> fotoNotifier = ValueNotifier<Uint8List?>(null);

  /// ValueNotifier untuk URL foto profil dari server (kolom foto_profil).
  final ValueNotifier<String?> fotoUrlNotifier = ValueNotifier<String?>(null);

  String _getKey(String? userId) {
    final cleanId = (userId == null || userId.trim().isEmpty) ? 'guest' : userId.trim();
    return 'foto_profil_$cleanId';
  }

  String _getUrlKey(String? userId) {
    final cleanId = (userId == null || userId.trim().isEmpty) ? 'guest' : userId.trim();
    return 'foto_profil_url_$cleanId';
  }

  /// Memuat foto profil dari SharedPreferences (cache bytes) berdasarkan userId.
  /// Jika tidak ada cache bytes, coba gunakan URL yang tersimpan.
  Future<Uint8List?> load(String? userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Load cached URL
      final savedUrl = prefs.getString(_getUrlKey(userId));
      if (savedUrl != null && savedUrl.isNotEmpty) {
        fotoUrlNotifier.value = savedUrl;
      }
      // Load cached bytes
      final base64String = prefs.getString(_getKey(userId));
      if (base64String != null && base64String.isNotEmpty) {
        final bytes = base64Decode(base64String);
        fotoNotifier.value = bytes;
        return bytes;
      }
    } catch (e) {
      debugPrint('Gagal memuat foto profil: $e');
    }
    fotoNotifier.value = null;
    return null;
  }

  /// Memuat foto profil dari URL server (kolom foto_profil di tabel pengguna).
  /// Menyimpan bytes ke cache lokal setelah berhasil diunduh.
  Future<Uint8List?> loadFromServer({
    required String? userId,
    required String? fotoProfilValue,
    required String baseUrl,
  }) async {
    if (fotoProfilValue == null || fotoProfilValue.trim().isEmpty) return null;

    // Jika sudah berupa URL lengkap
    String url = fotoProfilValue.trim();
    if (!url.startsWith('http')) {
      // Buat URL lengkap dari nama file
      final cleanBase = baseUrl.replaceFirst(RegExp(r'/api.*$'), '');
      url = '$cleanBase/storage/profil/$url';
    }

    fotoUrlNotifier.value = url;

    // Simpan URL ke prefs
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_getUrlKey(userId), url);
    } catch (_) {}

    // Unduh bytes
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        await save(userId, response.bodyBytes);
        return response.bodyBytes;
      }
    } catch (e) {
      debugPrint('Gagal mengunduh foto profil dari server: $e');
    }
    return null;
  }

  /// Menyimpan foto profil ke SharedPreferences sebagai base64 string.
  Future<bool> save(String? userId, Uint8List bytes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getKey(userId);
      final base64String = base64Encode(bytes);
      final success = await prefs.setString(key, base64String);
      if (success) {
        fotoNotifier.value = bytes;
      }
      return success;
    } catch (e) {
      debugPrint('Gagal menyimpan foto profil: $e');
      return false;
    }
  }

  /// Menyimpan URL foto profil server ke cache.
  Future<void> saveUrl(String? userId, String url) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_getUrlKey(userId), url);
      fotoUrlNotifier.value = url;
    } catch (e) {
      debugPrint('Gagal menyimpan URL foto profil: $e');
    }
  }

  /// Menghapus foto profil dari SharedPreferences (cache lokal + URL).
  Future<bool> clear(String? userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _getKey(userId);
      final urlKey = _getUrlKey(userId);
      await prefs.remove(urlKey);
      final success = await prefs.remove(key);
      if (success) {
        fotoNotifier.value = null;
        fotoUrlNotifier.value = null;
      }
      return success;
    } catch (e) {
      debugPrint('Gagal menghapus foto profil: $e');
      return false;
    }
  }

  /// Validasi berkas foto: hanya JPG/JPEG/PNG dan maksimal 2 MB.
  static bool validateImage(Uint8List bytes, {String? fileName, String? mimeType}) {
    const maxBytes = 2 * 1024 * 1024; // 2 MB
    if (bytes.isEmpty || bytes.lengthInBytes > maxBytes) {
      return false;
    }

    if (fileName != null && fileName.isNotEmpty) {
      final lower = fileName.toLowerCase();
      final hasValidExt = lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png');
      if (!hasValidExt) {
        return false;
      }
    }

    if (mimeType != null && mimeType.isNotEmpty) {
      final lowerMime = mimeType.toLowerCase();
      final hasValidMime = lowerMime == 'image/jpeg' || lowerMime == 'image/jpg' || lowerMime == 'image/png';
      if (!hasValidMime) {
        return false;
      }
    }

    // Cek magic bytes JPG (FF D8 FF) atau PNG (89 50 4E 47)
    if (bytes.length >= 4) {
      final isJpg = bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
      final isPng = bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
      if (isJpg || isPng) {
        return true;
      }
    }

    // Jika magic bytes tidak cocok tetapi fileName valid
    if (fileName != null && fileName.isNotEmpty) {
      final lower = fileName.toLowerCase();
      return lower.endsWith('.jpg') || lower.endsWith('.jpeg') || lower.endsWith('.png');
    }

    return bytes.isNotEmpty;
  }

  /// Menampilkan modal bottom sheet untuk memilih foto profil.
  /// Mendukung "Pilih dari Galeri", "Ambil Foto" (disembunyikan di web),
  /// dan "Hapus Foto" (hanya jika foto sudah ada).
  static Future<void> showPhotoPickerBottomSheet({
    required BuildContext context,
    required bool hasExistingPhoto,
    required void Function(Uint8List bytes, String fileName) onPhotoSelected,
    VoidCallback? onPhotoRemoved,
  }) async {
    final picker = ImagePicker();

    Future<void> pick(ImageSource source) async {
      try {
        final picked = await picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 88,
        );
        if (picked == null) return;

        final bytes = await picked.readAsBytes();
        final isValid = validateImage(
          bytes,
          fileName: picked.name,
          mimeType: picked.mimeType,
        );

        if (!isValid) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Foto maksimal 2MB, format JPG/JPEG/PNG.'),
                backgroundColor: Color(0xFFD92D20),
                duration: Duration(seconds: 3),
              ),
            );
          }
          return;
        }

        onPhotoSelected(bytes, picked.name);
      } catch (e) {
        debugPrint('Error saat memilih foto: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal memilih gambar: $e'),
              backgroundColor: const Color(0xFFD92D20),
            ),
          );
        }
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (bCtx) => SafeArea(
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
                    Text(
                      'Foto Profil',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF111C2D),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFF667085)),
                      onPressed: () => Navigator.pop(bCtx),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Format: JPG, JPEG, atau PNG • Maks. 2 MB',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: const Color(0xFF667085),
                  ),
                ),
              ),
              const Divider(height: 16),

              // Pilih dari Galeri
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F1FC),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: Color(0xFF004AA0), size: 20),
                ),
                title: Text(
                  'Pilih dari Galeri',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: const Color(0xFF111C2D),
                  ),
                ),
                subtitle: Text(
                  'JPG, JPEG, atau PNG (maks. 2 MB)',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF667085)),
                ),
                onTap: () {
                  Navigator.pop(bCtx);
                  pick(ImageSource.gallery);
                },
              ),

              // Ambil Foto (Hanya jika bukan web)
              if (!kIsWeb)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F1FC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.camera_alt_outlined, color: Color(0xFF004AA0), size: 20),
                  ),
                  title: Text(
                    'Ambil Foto',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: const Color(0xFF111C2D),
                    ),
                  ),
                  subtitle: Text(
                    'Gunakan kamera perangkat',
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF667085)),
                  ),
                  onTap: () {
                    Navigator.pop(bCtx);
                    pick(ImageSource.camera);
                  },
                ),

              // Hapus Foto (Hanya tampil jika foto sudah ada)
              if (hasExistingPhoto)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE4E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFD92D20), size: 20),
                  ),
                  title: Text(
                    'Hapus Foto Profil',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: const Color(0xFFD92D20),
                    ),
                  ),
                  subtitle: Text(
                    'Kembalikan ke inisial default',
                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: const Color(0xFF667085)),
                  ),
                  onTap: () {
                    Navigator.pop(bCtx);
                    onPhotoRemoved?.call();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
