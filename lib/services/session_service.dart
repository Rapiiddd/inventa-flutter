import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import 'auth_service.dart';
import 'foto_profil_service.dart';

/// Service global untuk mengelola sesi autentikasi dan data profil mahasiswa
/// secara persisten di EncryptedSharedPreferences serta reaktif via ValueNotifier.
class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  final EncryptedSharedPreferences _prefs = EncryptedSharedPreferences();

  AuthSession? _currentSession;
  bool _isPersistentSession = true;
  AuthSession? get currentSession => _currentSession;
  Map<String, dynamic>? get currentUser => _currentSession?.user;
  String? get accessToken => _currentSession?.accessToken;
  bool get hasSession => _currentSession != null;
  bool get isPersistentSession => _isPersistentSession;

  /// ValueNotifier global agar UI dapat bereaksi secara instan ketika sesi berubah (login/logout).
  final ValueNotifier<AuthSession?> sessionNotifier =
      ValueNotifier<AuthSession?>(null);

  Future<String> _safeGetString(String key) async {
    try {
      return await _prefs.getString(key);
    } catch (_) {
      return '';
    }
  }

  /// Membaca preferensi "Ingat saya di perangkat ini" (default: true).
  Future<bool> getRememberMe() async {
    final raw = await _safeGetString('remember_me');
    if (raw.isEmpty) return true;
    return raw.toLowerCase() != 'false';
  }

  /// Membaca email terakhir yang tersimpan jika fitur "Ingat perangkat ini" aktif.
  Future<String> getSavedEmail() async {
    final remember = await getRememberMe();
    if (!remember) return '';
    return _safeGetString('saved_email');
  }

  /// Menyimpan preferensi "Ingat saya di perangkat ini" dan email terakhir.
  Future<void> saveRememberPreference({
    required bool rememberMe,
    String? email,
  }) async {
    try {
      await _prefs.setString('remember_me', rememberMe ? 'true' : 'false');
      if (rememberMe && email != null && email.trim().isNotEmpty) {
        await _prefs.setString('saved_email', email.trim());
      } else if (!rememberMe) {
        await _prefs.remove('saved_email');
      }
    } catch (e) {
      debugPrint('SessionService.saveRememberPreference error: $e');
    }
  }

  /// Memuat sesi dari EncryptedSharedPreferences saat aplikasi pertama kali dibuka / refresh Chrome.
  Future<AuthSession?> init() async {
    try {
      final rememberMe = await getRememberMe();
      if (!rememberMe) {
        await _clearPersistedSessionOnly();
        _currentSession = null;
        _isPersistentSession = false;
        sessionNotifier.value = null;
        return null;
      }

      var token = await _safeGetString('auth_token');
      if (token.isEmpty) {
        token = await _safeGetString('session_token');
      }
      var userStr = await _safeGetString('auth_user');
      if (userStr.isEmpty) {
        userStr = await _safeGetString('session_user');
      }

      if (token.isNotEmpty && userStr.isNotEmpty) {
        final decoded = jsonDecode(userStr);
        if (decoded is Map) {
          final user = Map<String, dynamic>.from(decoded);
          _currentSession = AuthSession(accessToken: token, user: user);
          _isPersistentSession = true;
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

  Future<void> _clearPersistedSessionOnly() async {
    try {
      await _prefs.remove('auth_token');
      await _prefs.remove('session_token');
      await _prefs.remove('auth_user');
      await _prefs.remove('session_user');
    } catch (e) {
      debugPrint('SessionService._clearPersistedSessionOnly error: $e');
    }
  }

  /// Menyimpan sesi ke memori, dan ke EncryptedSharedPreferences jika [persist] bernilai true.
  /// Jika [persist] bernilai false ("Ingat saya di perangkat ini" tidak dicentang),
  /// sesi hanya aktif selama aplikasi berjalan dan otomatis keluar saat aplikasi ditutup.
  Future<void> saveSession(AuthSession session, {bool persist = true}) async {
    _currentSession = session;
    _isPersistentSession = persist;
    sessionNotifier.value = session;
    try {
      await _prefs.setString('remember_me', persist ? 'true' : 'false');
      if (persist) {
        await _prefs.setString('auth_token', session.accessToken);
        await _prefs.setString('session_token', session.accessToken);
        await _prefs.setString('auth_user', jsonEncode(session.user));
        await _prefs.setString('session_user', jsonEncode(session.user));
      } else {
        await _clearPersistedSessionOnly();
      }
    } catch (e) {
      debugPrint('SessionService.saveSession error: $e');
    }
  }

  /// Memperbarui data pengguna yang sedang login di sesi dan EncryptedSharedPreferences.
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

      if (_isPersistentSession) {
        await _prefs.setString('auth_user', jsonEncode(newUser));
        await _prefs.setString('session_user', jsonEncode(newUser));
      }
    } catch (e) {
      debugPrint('SessionService.updateUserData error: $e');
    }
  }

  /// Mengambil data akademik (prodi, jurusan, semester) dari EncryptedSharedPreferences.
  Future<Map<String, String?>> getAcademicData({
    String? email,
    String? nim,
    String? id,
  }) async {
    try {
      String? prodi;
      String? jurusan;
      String? semester;

      final keys = [
        if (email != null && email.isNotEmpty) email,
        if (nim != null && nim.isNotEmpty) nim,
        if (id != null && id.isNotEmpty) id,
      ];

      for (final k in keys) {
        if (prodi == null) {
          final p = await _safeGetString('prodi_$k');
          if (p.isNotEmpty) prodi = p;
        }
        if (jurusan == null) {
          final j = await _safeGetString('jurusan_$k');
          if (j.isNotEmpty) jurusan = j;
        }
        if (semester == null) {
          final s = await _safeGetString('semester_$k');
          if (s.isNotEmpty) semester = s;
        }
      }

      if (prodi == null) {
        final p1 = await _safeGetString('user_prodi');
        final p2 = await _safeGetString('program_studi');
        prodi = p1.isNotEmpty ? p1 : (p2.isNotEmpty ? p2 : null);
      }
      if (jurusan == null) {
        final j1 = await _safeGetString('user_jurusan');
        final j2 = await _safeGetString('jurusan');
        jurusan = j1.isNotEmpty ? j1 : (j2.isNotEmpty ? j2 : null);
      }
      if (semester == null) {
        final s1 = await _safeGetString('user_semester');
        final s2 = await _safeGetString('semester');
        semester = s1.isNotEmpty ? s1 : (s2.isNotEmpty ? s2 : null);
      }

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

  /// Menyimpan data akademik ke EncryptedSharedPreferences.
  Future<void> saveAcademicData({
    required String userId,
    String? email,
    String? nim,
    String? prodi,
    String? jurusan,
    String? semester,
  }) async {
    try {
      final keys = [
        userId,
        if (email != null && email.isNotEmpty) email,
        if (nim != null && nim.isNotEmpty) nim,
      ];

      for (final k in keys) {
        if (prodi != null) await _prefs.setString('prodi_$k', prodi);
        if (jurusan != null) await _prefs.setString('jurusan_$k', jurusan);
        if (semester != null) await _prefs.setString('semester_$k', semester);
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
    FotoProfilService.instance.fotoUrlNotifier.value = null;
    try {
      await _prefs.remove('auth_token');
      await _prefs.remove('session_token');
      await _prefs.remove('auth_user');
      await _prefs.remove('session_user');
    } catch (e) {
      debugPrint('SessionService.clear error: $e');
    }
  }
}

