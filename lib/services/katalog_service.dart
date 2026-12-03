import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'session_service.dart';

/// Service untuk memuat katalog alat, kategori, dan detail alat dari backend API.
class KatalogService {
  String get _effectiveBaseUrl =>
      (_customBaseUrl ?? AuthService.lastBaseUrl ?? 'http://127.0.0.1:8000/api')
          .replaceFirst(RegExp(r'/+$'), '');

  KatalogService({String? baseUrl, http.Client? client})
      : _customBaseUrl =
            (baseUrl != null && baseUrl.trim().isNotEmpty) ? baseUrl.trim() : null,
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String? _customBaseUrl;
  String get _baseUrl => _effectiveBaseUrl;
  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  Map<String, String> _buildHeaders() {
    final token = SessionService.instance.accessToken;
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'Connection': 'close',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _getWithAutoRecover(Uri Function() uriBuilder) async {
    try {
      return await _client
          .get(uriBuilder(), headers: _buildHeaders())
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      if (_customBaseUrl == null) {
        await AuthService.resolveAndroidBaseUrl(
          timeout: const Duration(seconds: 4),
        );
        return await _client
            .get(uriBuilder(), headers: _buildHeaders())
            .timeout(const Duration(seconds: 20));
      }
      rethrow;
    } on http.ClientException {
      if (_customBaseUrl == null) {
        await AuthService.resolveAndroidBaseUrl(
          timeout: const Duration(seconds: 4),
        );
        return await _client
            .get(uriBuilder(), headers: _buildHeaders())
            .timeout(const Duration(seconds: 20));
      }
      rethrow;
    }
  }

  /// Mengambil daftar kategori alat dari backend.
  /// GET '$_baseUrl/kategori' -> data['data']
  Future<List<Map<String, dynamic>>> getKategori() async {
    late final http.Response response;

    try {
      response = await _getWithAutoRecover(
        () => Uri.parse('$_baseUrl/kategori'),
      );
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    return _handleListResponse(response, 'kategori');
  }

  /// Mengambil daftar inventaris alat dari backend.
  /// GET '$_baseUrl/alat' dengan query q dan kategori_id -> data['data']
  Future<List<Map<String, dynamic>>> getAlat({
    String? q,
    int? kategoriId,
  }) async {
    final queryParams = <String, String>{};
    if (q != null && q.trim().isNotEmpty) {
      queryParams['q'] = q.trim();
    }
    if (kategoriId != null && kategoriId > 0) {
      queryParams['kategori_id'] = kategoriId.toString();
    }

    late final http.Response response;

    try {
      response = await _getWithAutoRecover(
        () => Uri.parse('$_baseUrl/alat').replace(
          queryParameters: queryParams.isNotEmpty ? queryParams : null,
        ),
      );
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    return _handleListResponse(response, 'daftar alat');
  }

  /// Mengambil detail alat berdasarkan ID.
  /// GET '$_baseUrl/alat/{id}' -> data['data']
  Future<Map<String, dynamic>> getDetailAlat(int id) async {
    final uri = Uri.parse('$_baseUrl/alat/$id');
    late final http.Response response;

    try {
      response = await _client
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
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
            : 'Gagal memuat detail alat (HTTP ${response.statusCode}).',
      );
    }

    final item = data['data'];
    if (item is Map) {
      return Map<String, dynamic>.from(item);
    }
    return data;
  }

  /// Mengajukan peminjaman alat baru ke backend.
  /// POST '$_baseUrl/peminjaman'
  /// Body: {alat_id, jumlah, tanggal_pinjam, tanggal_kembali, keperluan}
  /// Sukses 201 -> mengembalikan data['id']
  Future<int> ajukanPeminjaman({
    required int alatId,
    required int jumlah,
    required String tanggalPinjam,
    required String tanggalKembali,
    required String keperluan,
    Uint8List? lampiranBytes,
    String? lampiranFilename,
  }) async {
    final uri = Uri.parse('$_baseUrl/peminjaman');
    late final http.Response response;

    try {
      if (lampiranBytes != null && lampiranBytes.isNotEmpty) {
        final request = http.MultipartRequest('POST', uri);
        final token = SessionService.instance.accessToken;
        request.headers['Accept'] = 'application/json';
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.fields['alat_id'] = alatId.toString();
        request.fields['jumlah'] = jumlah.toString();
        request.fields['tanggal_pinjam'] = tanggalPinjam;
        request.fields['tanggal_kembali'] = tanggalKembali;
        request.fields['keperluan'] = keperluan;
        request.files.add(
          http.MultipartFile.fromBytes(
            'lampiran',
            lampiranBytes,
            filename: (lampiranFilename != null && lampiranFilename.isNotEmpty)
                ? lampiranFilename
                : 'surat_izin.jpg',
          ),
        );
        final streamed =
            await request.send().timeout(const Duration(seconds: 25));
        response = await http.Response.fromStream(streamed);
      } else {
        response = await _client
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode({
                'alat_id': alatId,
                'jumlah': jumlah,
                'tanggal_pinjam': tanggalPinjam,
                'tanggal_kembali': tanggalKembali,
                'keperluan': keperluan,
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

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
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

    if (response.statusCode == 422) {
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        final messages = <String>[];
        for (final entry in rawErrors.entries) {
          if (entry.value is List) {
            messages.addAll((entry.value as List).map((e) => e.toString()));
          } else if (entry.value != null) {
            messages.add(entry.value.toString());
          }
        }
        if (messages.isNotEmpty) {
          throw AuthException(messages.join('\n'));
        }
      }
      throw AuthException(
        data['message']?.toString() ?? 'Data pengajuan peminjaman tidak valid.',
      );
    }

    if (response.statusCode != 201 && (response.statusCode < 200 || response.statusCode >= 300)) {
      final message = data['message']?.toString();
      throw AuthException(
        message != null && message.isNotEmpty
            ? message
            : 'Gagal mengajukan peminjaman (HTTP ${response.statusCode}).',
      );
    }

    final rawId = data['id'] ?? (data['data'] is Map ? data['data']['id'] : null);
    if (rawId is int) return rawId;
    return int.tryParse(rawId?.toString() ?? '') ?? 0;
  }

  /// Mengajukan pengembalian alat yang sedang dipinjam ke backend.
  /// POST '$_baseUrl/peminjaman/{peminjamanId}/pengembalian'
  /// Wajib menyertakan foto bukti dan koordinat GPS (latitude, longitude).
  Future<Map<String, dynamic>> ajukanPengembalian({
    required int peminjamanId,
    required String kondisi,
    required double latitude,
    required double longitude,
    String catatan = '',
    Uint8List? fotoBuktiBytes,
    String? fotoBuktiFileName,
  }) async {
    if (peminjamanId <= 0) {
      throw const AuthException('ID peminjaman tidak valid.');
    }

    final uri = Uri.parse('$_baseUrl/peminjaman/$peminjamanId/pengembalian');
    late final http.Response response;
    final trimmedCatatan = catatan.trim();

    try {
      if (fotoBuktiBytes != null && fotoBuktiBytes.isNotEmpty) {
        final request = http.MultipartRequest('POST', uri);
        final token = SessionService.instance.accessToken;
        request.headers['Accept'] = 'application/json';
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        request.fields['kondisi'] = kondisi;
        request.fields['latitude'] = latitude.toString();
        request.fields['longitude'] = longitude.toString();
        if (trimmedCatatan.isNotEmpty) {
          request.fields['catatan'] = trimmedCatatan;
        }
        final fileName =
            (fotoBuktiFileName != null && fotoBuktiFileName.trim().isNotEmpty)
                ? fotoBuktiFileName.trim()
                : 'bukti_pengembalian.jpg';
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto_bukti',
            fotoBuktiBytes,
            filename: fileName,
          ),
        );

        final streamed =
            await _client.send(request).timeout(const Duration(seconds: 20));
        response = await http.Response.fromStream(streamed);
      } else {
        response = await _client
            .post(
              uri,
              headers: _buildHeaders(),
              body: jsonEncode({
                'kondisi': kondisi,
                'latitude': latitude,
                'longitude': longitude,
                if (trimmedCatatan.isNotEmpty) 'catatan': trimmedCatatan,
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

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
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

    if (response.statusCode == 422) {
      final rawErrors = data['errors'];
      if (rawErrors is Map) {
        final messages = <String>[];
        for (final entry in rawErrors.entries) {
          if (entry.value is List) {
            messages.addAll((entry.value as List).map((e) => e.toString()));
          } else if (entry.value != null) {
            messages.add(entry.value.toString());
          }
        }
        if (messages.isNotEmpty) {
          throw AuthException(messages.join('\n'));
        }
      }
      throw AuthException(
        data['message']?.toString() ?? 'Data pengajuan pengembalian tidak valid.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['message']?.toString();
      throw AuthException(
        message != null && message.isNotEmpty
            ? message
            : 'Gagal mengajukan pengembalian (HTTP ${response.statusCode}).',
      );
    }

    final item = data['data'];
    if (item is Map) {
      return Map<String, dynamic>.from(item);
    }
    return data;
  }

  /// Mengambil daftar riwayat peminjaman pengguna.
  /// GET '$_baseUrl/peminjaman' -> data['data']
  /// (field: id, status, jumlah, tanggal_pinjam, tanggal_kembali, keperluan, created_at, nama_alat, ukm)
  Future<List<Map<String, dynamic>>> getRiwayatPeminjaman() async {
    final uri = Uri.parse('$_baseUrl/peminjaman');
    late final http.Response response;

    try {
      response = await _client
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    return _handleListResponse(response, 'riwayat peminjaman');
  }

  Future<List<Map<String, dynamic>>> _handleListResponse(
    http.Response response,
    String contextName,
  ) async {
    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const AuthException('Respons server bukan JSON yang valid.');
    }

    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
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
            : 'Gagal memuat $contextName (HTTP ${response.statusCode}).',
      );
    }

    final rawList = data['data'];
    if (rawList is List) {
      return rawList
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    return <Map<String, dynamic>>[];
  }

  /// Membatalkan pengajuan peminjaman yang masih berstatus menunggu persetujuan.
  /// POST '$_baseUrl/peminjaman/{peminjamanId}/batal'
  Future<void> batalkanPeminjaman(int peminjamanId) async {
    if (peminjamanId <= 0) {
      throw const AuthException('ID peminjaman tidak valid.');
    }

    final uri = Uri.parse('$_baseUrl/peminjaman/$peminjamanId/batal');
    late final http.Response response;

    try {
      response = await _client
          .post(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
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
            : 'Gagal membatalkan peminjaman (HTTP ${response.statusCode}).',
      );
    }
  }

  /// Mengambil daftar notifikasi pengguna yang sedang login.
  /// GET '$_baseUrl/notifikasi' -> { data: [...], unread_count: int }
  Future<Map<String, dynamic>> getNotifikasi() async {
    final uri = Uri.parse('$_baseUrl/notifikasi');
    late final http.Response response;

    try {
      response = await _client
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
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
            : 'Gagal memuat notifikasi (HTTP ${response.statusCode}).',
      );
    }

    final rawList = data['data'];
    final list = rawList is List
        ? rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];

    final rawUnread = data['unread_count'];
    final unreadCount = rawUnread is int
        ? rawUnread
        : int.tryParse(rawUnread?.toString() ?? '') ??
            list.where((e) => e['dibaca'] != true).length;

    return {
      'data': list,
      'unread_count': unreadCount,
    };
  }

  /// Menandai satu notifikasi sebagai sudah dibaca.
  Future<int> markNotifikasiRead(int id) async {
    final uri = Uri.parse('$_baseUrl/notifikasi/$id/read');
    late final http.Response response;

    try {
      response = await _client
          .post(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map && decoded['unread_count'] != null) {
      return int.tryParse(decoded['unread_count'].toString()) ?? 0;
    }
    return 0;
  }

  /// Menandai semua notifikasi sebagai sudah dibaca.
  Future<void> markAllNotifikasiRead() async {
    final uri = Uri.parse('$_baseUrl/notifikasi/read-all');
    late final http.Response response;

    try {
      response = await _client
          .post(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AuthException('Server terlalu lama merespons. Coba lagi.');
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa alamat API dan jaringan.',
      );
    }

    if (response.statusCode == 401) {
      await SessionService.instance.clear();
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthException('Gagal memperbarui notifikasi (HTTP ${response.statusCode}).');
    }
  }
}
