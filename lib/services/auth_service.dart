import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'session_service.dart';

class ProdiItem {
  const ProdiItem({required this.id, required this.nama});

  final int id;
  final String nama;

  factory ProdiItem.fromJson(Map<String, dynamic> json) {
    return ProdiItem(
      id: (json['id'] as num).toInt(),
      nama: json['nama']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama': nama,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProdiItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => nama;
}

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
    lastBaseUrl = _baseUrl;
  }

  static String? lastBaseUrl;
  final String _baseUrl;
  final http.Client _client;
  final bool _ownsClient;

  Future<String> forgotPassword({required String email}) async {
    final uri = Uri.parse('$_baseUrl/forgot-password');
    late final http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email.trim().toLowerCase()}),
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    Map<String, dynamic> data = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        }
      } catch (_) {}
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg = data['message']?.toString().trim();
      throw AuthException(
        (msg != null && msg.isNotEmpty)
            ? msg
            : 'Gagal mengirim permintaan reset password (${response.statusCode}).',
      );
    }

    final msg = data['message']?.toString().trim();
    return (msg != null && msg.isNotEmpty)
        ? msg
        : 'Password baru telah dikirim ke email Anda.';
  }

  Future<AuthSession> login({
    required String email,
    required String password,
    bool rememberMe = true,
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
            body: jsonEncode({
              'email': email,
              'password': password,
              'device_name': 'inventa-mobile',
              'remember_me': rememberMe,
            }),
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

    final session = AuthSession(accessToken: token, user: user);
    await SessionService.instance.saveRememberPreference(
      rememberMe: rememberMe,
      email: email,
    );
    await SessionService.instance.saveSession(session, persist: rememberMe);
    return session;
  }

  /// Mengambil daftar program studi dari backend.
  /// GET $_baseUrl/prodi
  Future<List<ProdiItem>> getProdiList() async {
    final uri = Uri.parse('$_baseUrl/prodi');
    late final http.Response response;

    try {
      response = await _client.get(
        uri,
        headers: const {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));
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

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final rawList = data['data'];
      if (rawList is List) {
        return rawList
            .whereType<Map>()
            .map((e) => ProdiItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      return [];
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Gagal memuat daftar program studi (HTTP ${response.statusCode}).',
    );
  }

  /// Mendaftarkan pengguna baru ke backend.
  /// POST $_baseUrl/register
  /// Body: {nama, nim, email, no_hp, password, prodi_id, foto_ktm}
  /// Sukses 200/201 -> mengembalikan email.
  /// Status 422 -> menggabungkan errors menjadi satu AuthException.
  /// Status lainnya -> throw AuthException(data['message']).
  Future<String> register({
    required String nama,
    required String nim,
    required String email,
    String? noHp,
    required String password,
    required int prodiId,
    Uint8List? ktmBytes,
    String? ktmFileName,
  }) async {
    final uri = Uri.parse('$_baseUrl/register');
    late final http.Response response;

    try {
      if (ktmBytes != null) {
        final request = http.MultipartRequest('POST', uri);
        request.headers['Accept'] = 'application/json';
        request.fields['nama'] = nama;
        request.fields['nim'] = nim;
        request.fields['email'] = email;
        if (noHp != null && noHp.isNotEmpty) {
          request.fields['no_hp'] = noHp;
        }
        request.fields['password'] = password;
        request.fields['prodi_id'] = prodiId.toString();

        request.files.add(
          http.MultipartFile.fromBytes(
            'foto_ktm',
            ktmBytes,
            filename: ktmFileName ?? 'ktm.jpg',
          ),
        );

        final streamed =
            await _client.send(request).timeout(const Duration(seconds: 20));
        response = await http.Response.fromStream(streamed);
      } else {
        response = await _client
            .post(
              uri,
              headers: const {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'nama': nama,
                'nim': nim,
                'email': email,
                'no_hp': noHp,
                'password': password,
                'prodi_id': prodiId,
              }),
            )
            .timeout(const Duration(seconds: 15));
      }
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

    if (response.statusCode == 200 || response.statusCode == 201) {
      return email;
    }

    if (response.statusCode == 422) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = errors.values
            .expand<dynamic>((v) => v is List ? v : [v])
            .map((v) => v.toString().trim())
            .where((m) => m.isNotEmpty)
            .join('\n');
        if (messages.isNotEmpty) {
          throw AuthException(messages);
        }
      }
      final message = data['message']?.toString();
      throw AuthException(
        message != null && message.isNotEmpty
            ? message
            : 'Data yang dimasukkan tidak valid.',
      );
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Pendaftaran gagal (HTTP ${response.statusCode}).',
    );
  }

  /// Memverifikasi kode OTP alur pendaftaran.
  /// POST $_baseUrl/register/verify
  /// Body: {email, otp}
  /// Sukses 201 (atau 200).
  /// Status lain -> throw AuthException(data['message']).
  Future<void> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final uri = Uri.parse('$_baseUrl/register/verify');
    late final http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'otp': otp}),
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

    if (response.statusCode == 201 || response.statusCode == 200) {
      return;
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Verifikasi gagal (HTTP ${response.statusCode}).',
    );
  }

  /// Mengirim ulang kode OTP alur pendaftaran.
  /// POST $_baseUrl/register/resend
  /// Body: {email}
  /// Sukses 200 (atau 201).
  /// Status lain -> throw AuthException(data['message']).
  Future<void> resendOtp({
    required String email,
  }) async {
    final uri = Uri.parse('$_baseUrl/register/resend');
    late final http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email}),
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

    if (response.statusCode == 200 || response.statusCode == 201) {
      return;
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Gagal mengirim ulang OTP (HTTP ${response.statusCode}).',
    );
  }

  /// Panggil ketika AuthService tidak akan digunakan lagi.
  void close() {
    if (_ownsClient) _client.close();
  }

  /// Memperbarui foto KTM mahasiswa yang sudah login.
  /// POST $_baseUrl/update-foto-ktm  (multipart, auth Bearer token)
  /// Mengembalikan nama file baru yang disimpan di server, atau null jika gagal.
  Future<String?> updateFotoKtm({
    required Uint8List ktmBytes,
    required String accessToken,
    String? fileName,
  }) async {
    final uri = Uri.parse('$_baseUrl/update-foto-ktm');
    late final http.Response response;

    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $accessToken';

      request.files.add(
        http.MultipartFile.fromBytes(
          'foto_ktm',
          ktmBytes,
          filename: fileName ?? 'ktm.jpg',
        ),
      );

      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed);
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

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data['foto_ktm']?.toString();
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Gagal memperbarui foto KTM (HTTP ${response.statusCode}).',
    );
  }

  /// Memperbarui foto profil mahasiswa yang sudah login.
  /// POST $_baseUrl/update-foto-profil  (multipart, auth Bearer token)
  /// File disimpan di server di folder /profil/ (kolom foto_profil di tabel pengguna).
  /// Mengembalikan nama file / path baru yang disimpan di server, atau null jika gagal.
  Future<String?> updateFotoProfil({
    required Uint8List profilBytes,
    required String accessToken,
    String? fileName,
  }) async {
    final uri = Uri.parse('$_baseUrl/update-foto-profil');
    late final http.Response response;

    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Accept'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $accessToken';

      request.files.add(
        http.MultipartFile.fromBytes(
          'foto_profil',
          profilBytes,
          filename: fileName ?? 'profil.jpg',
        ),
      );

      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed);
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

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data['foto_profil']?.toString();
    }

    final message = data['message']?.toString();
    throw AuthException(
      message != null && message.isNotEmpty
          ? message
          : 'Gagal memperbarui foto profil (HTTP ${response.statusCode}).',
    );
  }

  /// Update kata sandi pengguna yang sedang login.
  Future<void> updatePassword({
    required String accessToken,
    required String currentPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('$_baseUrl/update-password');
    late final http.Response response;

    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode({
              'current_password': currentPassword,
              'new_password': newPassword,
            }),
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
            : 'Gagal memperbarui kata sandi (HTTP ${response.statusCode}).',
      );
    }
  }

  /// Update data profil pengguna yang sedang login.
  Future<Map<String, dynamic>> updateProfil({
    required String accessToken,
    String? nama,
    String? noHp,
    String? email,
    int? prodiId,
  }) async {
    final uri = Uri.parse('$_baseUrl/update-profil');
    late final http.Response response;

    final payload = <String, dynamic>{};
    if (nama != null && nama.trim().isNotEmpty) payload['nama'] = nama.trim();
    if (noHp != null) payload['no_hp'] = noHp.trim();
    if (email != null && email.trim().isNotEmpty) payload['email'] = email.trim();
    if (prodiId != null) payload['prodi_id'] = prodiId;

    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode(payload),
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
            : 'Gagal memperbarui profil (HTTP ${response.statusCode}).',
      );
    }

    if (data['user'] is Map) {
      return Map<String, dynamic>.from(data['user'] as Map);
    }
    return payload;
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
