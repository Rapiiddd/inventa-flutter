import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_service.dart';
import 'foto_profil_service.dart';

/// Service global untuk mengelola sesi autentikasi dan data profil mahasiswa
/// secara persisten di SharedPreferences serta reaktif via ValueNotifier.
class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  AuthSession? _currentSession;
  AuthSession? get currentSession => _currentSession;
  Map<String, dynamic>? get currentUser => _currentSession?.user;
  String? get accessToken => _currentSession?.accessToken;
  bool get hasSession => _currentSession != null;

  /// ValueNotifier global agar UI dapat bereaksi secara instan ketika sesi berubah (login/logout).
  final ValueNotifier<AuthSession?> sessionNotifier =
      ValueNotifier<AuthSession?>(null);

  /// Memuat sesi dari SharedPreferences saat aplikasi pertama kali dibuka / refresh Chrome.
  Future<AuthSession?> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? prefs.getString('session_token');
      final userStr = prefs.getString('auth_user') ?? prefs.getString('session_user');

      if (token != null && token.isNotEmpty && userStr != null && userStr.isNotEmpty) {
        final decoded = jsonDecode(userStr);
        if (decoded is Map) {
          final user = Map<String, dynamic>.from(decoded);
          _currentSession = AuthSession(accessToken: token, user: user);
          sessionNotifier.value = _currentSession;
          return _currentSession;
        }
      }
    } catch (e) {
      debugPrint('SessionService.init error: $e');
    }
    _currentSession = null;
    sessionNotifier.value = null;
    return null;
  }

  /// Menyimpan sesi ke memori dan SharedPreferences.
  Future<void> saveSession(AuthSession session) async {
    _currentSession = session;
    sessionNotifier.value = session;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', session.accessToken);
      await prefs.setString('session_token', session.accessToken);
      await prefs.setString('auth_user', jsonEncode(session.user));
      await prefs.setString('session_user', jsonEncode(session.user));
    } catch (e) {
      debugPrint('SessionService.saveSession error: $e');
    }
  }

  /// Memperbarui data pengguna yang sedang login di sesi dan SharedPreferences.
  Future<void> updateUserData(Map<String, dynamic> updatedFields) async {
    if (_currentSession == null) return;
    try {
      final newUser = Map<String, dynamic>.from(_currentSession!.user);
      newUser.addAll(updatedFields);
      _currentSession = AuthSession(
        accessToken: _currentSession!.accessToken,
        user: newUser,
      );
      sessionNotifier.value = _currentSession;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_user', jsonEncode(newUser));
      await prefs.setString('session_user', jsonEncode(newUser));
    } catch (e) {
      debugPrint('SessionService.updateUserData error: $e');
    }
  }

  /// Mengambil data akademik (prodi, jurusan, semester) dari SharedPreferences.
  Future<Map<String, String?>> getAcademicData({
    String? email,
    String? nim,
    String? id,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? prodi;
      String? jurusan;
      String? semester;

      final keys = [
        if (email != null && email.isNotEmpty) email,
        if (nim != null && nim.isNotEmpty) nim,
        if (id != null && id.isNotEmpty) id,
      ];

      for (final k in keys) {
        prodi ??= prefs.getString('prodi_$k');
        jurusan ??= prefs.getString('jurusan_$k');
        semester ??= prefs.getString('semester_$k');
      }

      prodi ??= prefs.getString('user_prodi') ?? prefs.getString('program_studi');
      jurusan ??= prefs.getString('user_jurusan') ?? prefs.getString('jurusan');
      semester ??= prefs.getString('user_semester') ?? prefs.getString('semester');

      return {
        'prodi': prodi,
        'jurusan': jurusan,
        'semester': semester,
      };
    } catch (e) {
      debugPrint('SessionService.getAcademicData error: $e');
      return {'prodi': null, 'jurusan': null, 'semester': null};
    }
  }

  /// Menyimpan data akademik ke SharedPreferences.
  Future<void> saveAcademicData({
    required String userId,
    String? email,
    String? nim,
    String? prodi,
    String? jurusan,
    String? semester,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = [
        userId,
        if (email != null && email.isNotEmpty) email,
        if (nim != null && nim.isNotEmpty) nim,
      ];

      for (final k in keys) {
        if (prodi != null) await prefs.setString('prodi_$k', prodi);
        if (jurusan != null) await prefs.setString('jurusan_$k', jurusan);
        if (semester != null) await prefs.setString('semester_$k', semester);
      }
    } catch (e) {
      debugPrint('SessionService.saveAcademicData error: $e');
    }
  }

  /// Menghapus sesi dan data tersimpan saat logout.
  Future<void> clear() async {
    _currentSession = null;
    sessionNotifier.value = null;
    FotoProfilService.instance.fotoNotifier.value = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('session_token');
      await prefs.remove('auth_user');
      await prefs.remove('session_user');
    } catch (e) {
      debugPrint('SessionService.clear error: $e');
    }
  }
}

