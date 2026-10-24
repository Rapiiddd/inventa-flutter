import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Klien autentikasi untuk backend REST API.
///
/// baseUrl adalah alamat backend API, contoh:
/// - Android Emulator: http://10.0.2.2:3000/api
/// - HP fisik: http://192.168.1.10:3000/api (gunakan IP komputer yang benar)
/// - Server produksi: https://domain-anda.example/api
///
/// Kontrak endpoint yang diharapkan: POST {baseUrl}/auth/login dengan JSON
/// {"email":"...", "password":"..."}; respons sukses harus memuat
/// `access_token` atau `token` dan objek `user`.
class AuthService {
  AuthService({required String baseUrl, http.Client? client})
      : _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
        _client = client ?? http.Client(),
        _ownsClient = client == null {
    if (_baseUrl.isEmpty) {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'Tidak boleh kosong.');
    }
  }

  final String _baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$_baseUrl/login');
    late final http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password, 'device_name': 'inventa-mobile'}),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AuthException('Respons server bukan JSON yang valid.');
    }

    if (decoded is! Map) {
      throw const AuthException('Format respons server tidak sesuai.');
    }
    final data = Map<String, dynamic>.from(decoded);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message']?.toString();
      throw AuthException(
        message != null && message.isNotEmpty
            ? message
            : 'Login gagal (HTTP ${response.statusCode}).',
      );
    }

    final token = (data['access_token'] ?? data['token'])?.toString();
    if (token == null || token.isEmpty) {
      throw const AuthException(
        'Login berhasil menerima respons, tetapi token tidak ditemukan.',
      );
    }

    final rawUser = data['user'];
    final user = rawUser is Map<String, dynamic>
        ? rawUser
        : rawUser is Map
            ? Map<String, dynamic>.from(rawUser)
            : <String, dynamic>{};

    return AuthSession(accessToken: token, user: user);
  }

  /// Panggil ketika AuthService tidak akan digunakan lagi.
  void close() {
    if (_ownsClient) _client.close();
  }
}

class AuthSession {
  const AuthSession({required this.accessToken, required this.user});

  final String accessToken;
  final Map<String, dynamic> user;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
