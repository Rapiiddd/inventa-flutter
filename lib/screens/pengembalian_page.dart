import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../services/katalog_service.dart';
import '../widgets/inventa_widgets.dart';

/// Halaman Pengajuan Pengembalian Alat UKM INVENTA.
/// Memerlukan GPS aktif di lokasi pengembalian serta foto bukti pengembalian
/// yang akan diverifikasi (approve/reject) oleh Admin UKM.
class PengembalianPage extends StatefulWidget {
  const PengembalianPage({
    super.key,
    required this.peminjaman,
    this.katalogService,
    this.onSubmit,
  });

  final Map<String, dynamic> peminjaman;
  final KatalogService? katalogService;
  final Future<void> Function(Map<String, dynamic> payload)? onSubmit;

  @override
  State<PengembalianPage> createState() => _PengembalianPageState();
}

class _KondisiOption {
  const _KondisiOption({
    required this.value,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
  });

  final String value;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
}

class _PengembalianPageState extends State<PengembalianPage> {
  static const List<_KondisiOption> _kondisiOptions = [
    _KondisiOption(
      value: 'baik',
      title: 'Baik / Normal',
      subtitle: 'Unit lengkap, bersih, dan berfungsi dengan baik',
      icon: Icons.check_circle_outline_rounded,
      accentColor: InventaColors.success,
    ),
    _KondisiOption(
      value: 'rusak_ringan',
      title: 'Rusak Ringan',
      subtitle: 'Ada lecet, komponen longgar, atau kendala minor',
      icon: Icons.warning_amber_rounded,
      accentColor: Color(0xFFD97706),
    ),
    _KondisiOption(
      value: 'rusak_berat',
      title: 'Rusak Berat / Hilang',
      subtitle: 'Unit tidak dapat digunakan atau ada bagian hilang',
      icon: Icons.report_problem_outlined,
      accentColor: InventaColors.error,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _catatanController = TextEditingController();
  late final KatalogService _katalogService;

  String _selectedKondisi = 'baik';
  Uint8List? _fotoBuktiBytes;
  String? _fotoBuktiName;
  bool _agreedToChecklist = false;
  bool _isSubmitting = false;

  bool _isFetchingLocation = false;
  double? _latitude;
  double? _longitude;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
    _catatanController.addListener(_onFieldChanged);
    _ambilLokasiGps();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _catatanController.removeListener(_onFieldChanged);
    _catatanController.dispose();
    super.dispose();
  }

  // ---------- Getter data peminjaman ----------
  int get _peminjamanId {
    final raw = widget.peminjaman['id'];
    if (raw is int) return raw;
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  String get _namaAlat =>
      (widget.peminjaman['nama_alat'] ?? 'Alat Inventaris').toString();

  String get _namaUkm =>
      (widget.peminjaman['ukm'] ?? 'UKM Polines').toString();

  String get _jumlah => (widget.peminjaman['jumlah'] ?? '1').toString();

  String get _tglPinjam => _formatSimpleDate(
      (widget.peminjaman['tanggal_pinjam'] ?? '-').toString());

  String get _tglKembali => _formatSimpleDate(
      (widget.peminjaman['tanggal_kembali'] ?? '-').toString());

  String get _keperluan => (widget.peminjaman['keperluan'] ?? '').toString();

  String get _catatanAdmin =>
      (widget.peminjaman['catatan_admin'] ?? '').toString();

  bool get _isTerlambat {
    final norm = (widget.peminjaman['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_]+'), '');
    return norm == 'terlambat' ||
        norm == 'belumkembali' ||
        norm == 'late' ||
        norm == 'overdue';
  }

  bool get _isCatatanRequired => _selectedKondisi != 'baik';

  bool get _hasValidLocation => _latitude != null && _longitude != null;

  bool get _hasFotoBukti =>
      _fotoBuktiBytes != null && _fotoBuktiBytes!.isNotEmpty;

  bool get _isFormReady {
    if (!_agreedToChecklist) return false;
    if (!_hasFotoBukti) return false;
    if (!_hasValidLocation) return false;
    if (_isCatatanRequired && _catatanController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  // ---------- GPS ----------
  Future<void> _ambilLokasiGps() async {
    setState(() {
      _isFetchingLocation = true;
      _locationError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _latitude = null;
          _longitude = null;
          _locationError =
              'GPS tidak aktif. Aktifkan layanan lokasi perangkat Anda terlebih dahulu.';
          _isFetchingLocation = false;
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _latitude = null;
          _longitude = null;
          _locationError =
              'Izin lokasi ditolak. Izinkan akses lokasi agar dapat mengirim bukti pengembalian.';
          _isFetchingLocation = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      setState(() {
        _latitude = pos.latitude;
        _longitude = pos.longitude;
        _locationError = null;
        _isFetchingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _latitude = null;
        _longitude = null;
        _locationError = 'Gagal mendapatkan lokasi GPS: $e';
        _isFetchingLocation = false;
      });
    }
  }

  // ---------- Helper ----------
  String _formatSimpleDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      const months = [
        '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
        'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
      ];
      return '${dt.day} ${months[dt.month]} ${dt.year}';
    } catch (_) {
      return dateStr;
    }
  }

  IconData _getAlatIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kamera') ||
        lower.contains('lens') ||
        lower.contains('dslr')) {
      return Icons.camera_alt_rounded;
    } else if (lower.contains('bola') ||
        lower.contains('futsal') ||
        lower.contains('basket')) {
      return Icons.sports_soccer_rounded;
    } else if (lower.contains('tripod') ||
        lower.contains('gimbal') ||
        lower.contains('video')) {
      return Icons.videocam_rounded;
    } else if (lower.contains('sound') ||
        lower.contains('mic') ||
        lower.contains('audio') ||
        lower.contains('speaker')) {
      return Icons.volume_up_rounded;
    } else if (lower.contains('tenda') || lower.contains('camping')) {
      return Icons.holiday_village_rounded;
    }
    return Icons.inventory_2_rounded;
  }

  // ---------- Foto bukti ----------
  Future<void> _pickBuktiFoto(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final valid = FotoProfilService.validateImage(
        bytes,
        fileName: picked.name,
        mimeType: picked.mimeType,
      );

      if (!valid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Foto maksimal 2MB dengan format JPG, JPEG, atau PNG.'),
            backgroundColor: InventaColors.error,
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _fotoBuktiBytes = bytes;
        _fotoBuktiName = picked.name;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil gambar: $e'),
          backgroundColor: InventaColors.error,
        ),
      );
    }
  }

  void _showBuktiPickerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!kIsWeb)
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined,
                      color: InventaColors.primary),
                  title: const Text('Ambil Foto Sekarang',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Gunakan kamera perangkat'),
                  onTap: () {
                    Navigator.pop(bCtx);
                    _pickBuktiFoto(ImageSource.camera);
                  },
                ),
              if (kIsWeb)
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined,
                      color: InventaColors.primary),
                  title: const Text('Pilih dari Galeri',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('JPG, JPEG, atau PNG (maks. 2 MB)'),
                  onTap: () {
                    Navigator.pop(bCtx);
                    _pickBuktiFoto(ImageSource.gallery);
                  },
                ),
              if (_fotoBuktiBytes != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: InventaColors.error),
                  title: const Text(
                    'Hapus Foto Bukti',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: InventaColors.error,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(bCtx);
                    setState(() {
                      _fotoBuktiBytes = null;
                      _fotoBuktiName = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Submit ----------
  Future<void> _submitPengembalian() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    if (!_hasValidLocation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aktifkan GPS dan pastikan lokasi sudah terdeteksi.'),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    if (!_hasFotoBukti) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto bukti pengembalian wajib diunggah.'),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    if (!_agreedToChecklist) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Centang pernyataan pemeriksaan unit terlebih dahulu.'),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final payload = <String, dynamic>{
        'peminjaman_id': _peminjamanId,
        'kondisi': _selectedKondisi,
        'catatan': _catatanController.text.trim(),
        'latitude': _latitude,
        'longitude': _longitude,
        if (_fotoBuktiName != null) 'foto_bukti_name': _fotoBuktiName,
      };

      if (widget.onSubmit != null) {
        await widget.onSubmit!(payload);
      } else {
        await _katalogService.ajukanPengembalian(
          peminjamanId: _peminjamanId,
          kondisi: _selectedKondisi,
          latitude: _latitude!,
          longitude: _longitude!,
          catatan: _catatanController.text.trim(),
          fotoBuktiBytes: _fotoBuktiBytes,
          fotoBuktiFileName: _fotoBuktiName,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bukti pengembalian berhasil dikirim untuk verifikasi Admin UKM.'),
          backgroundColor: InventaColors.success,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final msg = e is AuthException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: InventaColors.error),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FC),
      appBar: inventaAppBar(context, title: 'Pengembalian Alat'),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_catatanAdmin.trim().isNotEmpty) ...[
                      _buildRejectedNoticeBanner(),
                      const SizedBox(height: 14),
                    ],
                    if (_isTerlambat) ...[
                      _buildTerlambatBanner(),
                      const SizedBox(height: 14),
                    ],
                    _buildRingkasanPeminjamanCard(),
                    const SizedBox(height: 14),
                    _buildLokasiGpsCard(),
                    const SizedBox(height: 14),
                    _buildFotoBuktiCard(),
                    const SizedBox(height: 14),
                    _buildKondisiAlatCard(),
                    const SizedBox(height: 14),
                    _buildCatatanDanPersetujuanCard(),
                    const SizedBox(height: 18),
                    GradientButton(
                      label: 'Kirim Bukti Pengembalian',
                      trailingIcon: Icons.assignment_turned_in_rounded,
                      isLoading: _isSubmitting,
                      onPressed: _isFormReady ? _submitPengembalian : null,
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text(
                          'Batal & Kembali',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRejectedNoticeBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: InventaColors.errorBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: InventaColors.errorDark, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pengembalian Sebelumnya Ditolak Admin UKM',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: InventaColors.errorDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Alasan: $_catatanAdmin',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF991B1B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerlambatBanner() {
    final denda = widget.peminjaman['denda']?.toString();
    final adaDenda = denda != null &&
        denda.isNotEmpty &&
        (double.tryParse(denda) ?? 0) > 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: InventaColors.errorBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule_rounded,
              color: InventaColors.errorDark, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Peminjaman Melewati Tenggat Waktu',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: InventaColors.errorDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  adaDenda
                      ? 'Segera kembalikan alat ke Sekretariat UKM. Estimasi denda: Rp $denda'
                      : 'Segera lakukan serah terima alat di Sekretariat UKM untuk menyelesaikan peminjaman.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF991B1B),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLokasiGpsCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const FieldLabel('Verifikasi Lokasi GPS', isRequired: true),
              TextButton.icon(
                onPressed: _isFetchingLocation ? null : _ambilLokasiGps,
                icon: const Icon(Icons.my_location_rounded, size: 15),
                label: Text(_isFetchingLocation ? 'Mencari...' : 'Perbarui'),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'GPS wajib aktif dan berada di area Sekretariat UKM / Gedung PKM Polines.',
            style: TextStyle(fontSize: 12, color: InventaColors.textMuted),
          ),
          const SizedBox(height: 12),
          if (_isFetchingLocation)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Mengambil koordinat GPS Anda...',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: InventaColors.textBody,
                    ),
                  ),
                ],
              ),
            )
          else if (_hasValidLocation)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA6F4C5)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    color: InventaColors.success,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'GPS Aktif & Terdeteksi',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: InventaColors.success,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: InventaColors.textBody,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: InventaColors.errorBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_off_rounded,
                        color: InventaColors.errorDark,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _locationError ?? 'Lokasi GPS belum tersedia.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: InventaColors.errorDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (!kIsWeb) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Geolocator.openLocationSettings(),
                        child: const Text('Buka Pengaturan Lokasi'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRingkasanPeminjamanCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF2FE),
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: Text(
                    _namaUkm,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: InventaColors.primary,
                    ),
                  ),
                ),
              ),
              if (_peminjamanId > 0)
                Text(
                  '#PINJAM-$_peminjamanId',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF64748B),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF004D99), InventaColors.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_getAlatIcon(_namaAlat),
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _namaAlat,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: InventaColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Jumlah: $_jumlah Unit',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: InventaColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.calendar_month_outlined,
                        size: 16, color: InventaColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$_tglPinjam s/d $_tglKembali',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: InventaColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_keperluan.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Keperluan: $_keperluan',
                    style: const TextStyle(
                      fontSize: 12,
                      color: InventaColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKondisiAlatCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Kondisi Alat Saat Dikembalikan', isRequired: true),
          const SizedBox(height: 4),
          const Text(
            'Pilih kondisi unit sesuai hasil pengecekan sebelum diserahkan.',
            style: TextStyle(fontSize: 12, color: InventaColors.textMuted),
          ),
          const SizedBox(height: 12),
          ..._kondisiOptions.map((opt) {
            final isSelected = _selectedKondisi == opt.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => setState(() => _selectedKondisi = opt.value),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? opt.accentColor.withValues(alpha: 0.08)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? opt.accentColor
                          : const Color(0xFFE2E8F0),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(opt.icon, color: opt.accentColor, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              opt.title,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: InventaColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              opt.subtitle,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: InventaColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: isSelected
                            ? opt.accentColor
                            : const Color(0xFF94A3B8),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFotoBuktiCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FieldLabel('Foto Bukti Pengembalian', isRequired: true),
          const SizedBox(height: 4),
          const Text(
            'Wajib unggah foto kondisi alat saat berada di lokasi pengembalian (JPG/PNG, maks. 2 MB).',
            style: TextStyle(fontSize: 12, color: InventaColors.textMuted),
          ),
          const SizedBox(height: 12),
          if (_fotoBuktiBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                _fotoBuktiBytes!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _fotoBuktiName ?? 'bukti_pengembalian.jpg',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: InventaColors.textBody,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showBuktiPickerSheet,
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ganti'),
                ),
              ],
            ),
          ] else
            InkWell(
              onTap: _showBuktiPickerSheet,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.add_a_photo_outlined,
                        size: 30, color: InventaColors.primary),
                    SizedBox(height: 8),
                    Text(
                      'Ambil / Pilih Foto Bukti Alat',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: InventaColors.primary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Wajib diisi sebelum mengirim pengembalian',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: InventaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCatatanDanPersetujuanCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(
            _isCatatanRequired
                ? 'Catatan Kondisi / Kerusakan'
                : 'Catatan Pengembalian (Opsional)',
            isRequired: _isCatatanRequired,
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _catatanController,
            maxLines: 3,
            textInputAction: TextInputAction.newline,
            decoration: inventaInputDecoration(
              hintText: _isCatatanRequired
                  ? 'Jelaskan bagian yang rusak atau komponen yang hilang...'
                  : 'Tambahkan catatan untuk pengurus UKM jika ada...',
              fillColor: const Color(0xFFF8FAFC),
              borderColor: const Color(0xFFE2E8F0),
            ),
            validator: (val) {
              if (_isCatatanRequired && (val ?? '').trim().isEmpty) {
                return 'Catatan wajib diisi jika kondisi alat tidak baik.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined,
                    size: 18, color: InventaColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Serah terima dilakukan di Sekretariat UKM (Gedung PKM) pada jam operasional 08:00 - 16:30 WIB.',
                    style: TextStyle(
                      fontSize: 12,
                      color: InventaColors.textBody,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _agreedToChecklist,
            onChanged: (val) =>
                setState(() => _agreedToChecklist = val ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: InventaColors.primary,
            title: const Text(
              'Saya menyatakan alat yang dikembalikan sesuai kondisi di atas dan siap diverifikasi oleh Admin UKM.',
              style: TextStyle(
                fontSize: 12.5,
                color: InventaColors.textDark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x080D2852),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    );
  }
}
