import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:encrypted_shared_preferences/encrypted_shared_preferences.dart';

import '../services/auth_service.dart';
import '../services/foto_profil_service.dart';
import '../services/katalog_service.dart';
import '../services/session_service.dart';
import '../widgets/inventa_widgets.dart';

/// Halaman Form Pengajuan Peminjaman Alat UKM INVENTA.
/// Menampilkan data pemohon terverifikasi, jadwal operasional pengambilan &
/// pengembalian, alasan peminjaman, serta berkas pendukung KTM/SPJ.
class FormPengajuanPinjamPage extends StatefulWidget {
  const FormPengajuanPinjamPage({
    super.key,
    required this.alatId,
    required this.katalogService,
    this.namaAlat,
    this.namaUkm,
    this.biayaSewa = 'Rp 0',
    this.biayaSatuan,
    this.fotoUrl,
    this.fallbackIcon = Icons.camera_alt_rounded,
    this.namaPemohon,
    this.nim,
    this.programStudi,
    this.onSubmit,
  });

  final int alatId;
  final KatalogService katalogService;
  final String? namaAlat;
  final String? namaUkm;
  final String? biayaSewa;
  final int? biayaSatuan;
  final String? fotoUrl;
  final IconData? fallbackIcon;
  final String? namaPemohon;
  final String? nim;
  final String? programStudi;
  final Future<void> Function(Map<String, dynamic> data)? onSubmit;

  @override
  State<FormPengajuanPinjamPage> createState() =>
      _FormPengajuanPinjamPageState();
}

class _FormPengajuanPinjamPageState extends State<FormPengajuanPinjamPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _whatsAppController;
  late final TextEditingController _alasanController;
  final FocusNode _whatsAppFocusNode = FocusNode();

  int _jumlah = 1;
  int _resolvedBiayaSatuan = 0;
  String? _resolvedFotoUrl;
  late DateTime _pickupDate;
  late TimeOfDay _pickupTime;
  late DateTime _returnDate;
  late TimeOfDay _returnTime;

  bool _agreedToTerms = true;
  bool _isSubmitting = false;

  String? _fileName;
  String? _fileSize;
  Uint8List? _ktmBytes;
  bool _ktmFromAccount = false;

  String? _spjName;
  String? _spjSize;
  Uint8List? _spjBytes;

  bool get _hasSpj => _spjName != null;
  bool get _hasKtm => _fileName != null || _ktmBytes != null;

  late final TapGestureRecognizer _sopTapRecognizer;

  @override
  void initState() {
    super.initState();
    final user = SessionService.instance.currentUser;
    _whatsAppController = TextEditingController(
      text: user?['no_hp']?.toString() ?? '+62 812-3456-7890',
    );
    _alasanController = TextEditingController();
    _alasanController.addListener(_onFieldChanged);

    // Default jadwal: besok (terpilih otomatis agar form langsung valid)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    _pickupDate = tomorrow;
    _pickupTime = const TimeOfDay(hour: 8, minute: 30);
    _returnDate = tomorrow.add(const Duration(days: 2));
    _returnTime = const TimeOfDay(hour: 16, minute: 0);

    _sopTapRecognizer = TapGestureRecognizer()..onTap = _showSopDialog;
    _initAlatMeta();
    _loadKtmFromAccount();
  }

  int _parseRupiahToInt(String? raw) {
    if (raw == null || raw.isEmpty) return 0;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }

  String _formatRupiah(int value) {
    if (value <= 0) return '0';
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final revIdx = s.length - i;
      buf.write(s[i]);
      if (revIdx > 1 && revIdx % 3 == 1) {
        buf.write('.');
      }
    }
    return buf.toString();
  }

  Future<void> _initAlatMeta() async {
    _resolvedBiayaSatuan =
        widget.biayaSatuan ?? _parseRupiahToInt(widget.biayaSewa);
    _resolvedFotoUrl = AuthService.resolveMediaUrl(
      widget.fotoUrl,
      defaultFolder: 'alat',
    );

    if (widget.alatId > 0 && widget.onSubmit == null) {
      try {
        final detail = await widget.katalogService.getDetailAlat(widget.alatId);
        if (!mounted) return;
        final rawBiaya = detail['biaya_pinjam'] ?? 0;
        final parsed = (num.tryParse(rawBiaya.toString()) ?? 0).round();
        final rawFoto =
            (detail['image_url'] ?? detail['foto'])?.toString();
        final resolvedFoto = AuthService.resolveMediaUrl(
          rawFoto,
          defaultFolder: 'alat',
        );
        setState(() {
          _resolvedBiayaSatuan = parsed;
          if (resolvedFoto != null) {
            _resolvedFotoUrl = resolvedFoto;
          }
        });
      } catch (_) {}
    }
  }

  Future<void> _loadKtmFromAccount() async {
    final user = SessionService.instance.currentUser;
    final rawFotoKtm = user?['foto_ktm']?.toString().trim();

    if (rawFotoKtm != null && rawFotoKtm.isNotEmpty && rawFotoKtm != '-') {
      if (!mounted) return;
      setState(() {
        _fileName = rawFotoKtm.length > 40 ? 'KTM_Terdaftar.jpg' : rawFotoKtm;
        _fileSize = 'Terdaftar di Akun';
        _ktmFromAccount = true;
      });
      return;
    }

    try {
      final prefs = EncryptedSharedPreferences();
      final userId = user?['id']?.toString() ?? user?['userId']?.toString();
      final nim = user?['nim']?.toString();
      final email = user?['email']?.toString();
      final keys = [
        if (userId != null && userId.isNotEmpty) 'foto_ktm_$userId',
        if (nim != null && nim.isNotEmpty && nim != '-') 'foto_ktm_$nim',
        if (email != null && email.isNotEmpty && email != '-') 'foto_ktm_$email',
      ];
      for (final k in keys) {
        String b64 = '';
        try {
          b64 = await prefs.getString(k);
        } catch (_) {
          b64 = '';
        }
        if (b64.isNotEmpty) {
          if (!mounted) return;
          setState(() {
            _fileName = 'KTM_Terdaftar.jpg';
            _fileSize = 'Terdaftar di Akun';
            _ktmFromAccount = true;
          });
          return;
        }
      }
    } catch (_) {}
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _alasanController.removeListener(_onFieldChanged);
    _whatsAppController.dispose();
    _alasanController.dispose();
    _whatsAppFocusNode.dispose();
    _sopTapRecognizer.dispose();
    super.dispose();
  }

  // --- Helper Format Bahasa Indonesia (Tanpa package intl) ---
  String _formatIndonesianDate(DateTime dt) {
    const days = [
      '',
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = days[dt.weekday];
    final monthName = months[dt.month];
    return '$dayName, ${dt.day} $monthName ${dt.year}';
  }

  String _formatTimeWib(TimeOfDay t) {
    final hour = t.hour.toString().padLeft(2, '0');
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB (Sekretariat Gedung PKM)';
  }

  int get _durasiHari {
    final d1 = DateTime(_pickupDate.year, _pickupDate.month, _pickupDate.day);
    final d2 = DateTime(_returnDate.year, _returnDate.month, _returnDate.day);
    final diff = d2.difference(d1).inDays;
    return diff > 0 ? diff : 1;
  }

  bool _isTimeWithinOperasional(TimeOfDay t) {
    final minutes = t.hour * 60 + t.minute;
    // Jam buka operasional: 08:00 (480 mnt) s/d 16:30 (990 mnt)
    return minutes >= 480 && minutes <= 990;
  }

  String _formatApiDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  bool get _isAlasanValid {
    return _alasanController.text.trim().isNotEmpty;
  }

  bool get _isJadwalValid {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pickupDay =
        DateTime(_pickupDate.year, _pickupDate.month, _pickupDate.day);
    final returnDay =
        DateTime(_returnDate.year, _returnDate.month, _returnDate.day);

    if (pickupDay.isBefore(today)) return false;
    if (returnDay.isBefore(pickupDay)) return false;
    return true;
  }

  bool get _isFormReady =>
      _isAlasanValid && _isJadwalValid && _hasKtm && _agreedToTerms;

  Future<void> _pickPickupDateTime() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = today;
    final lastDate = DateTime(now.year + 2);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _pickupDate.isBefore(firstDate) ? firstDate : _pickupDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'PILIH TANGGAL PENGAMBILAN',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _pickupTime,
      helpText: 'PILIH JAM PENGAMBILAN (08:00 - 16:30 WIB)',
    );
    if (pickedTime == null || !mounted) return;

    if (!_isTimeWithinOperasional(pickedTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Jam operasional pengambilan hanya dibuka pukul 08:00 - 16:30 WIB.',
          ),
          backgroundColor: InventaColors.error,
        ),
      );
    }

    setState(() {
      _pickupDate = pickedDate;
      _pickupTime = pickedTime;

      // Jika tanggal pengembalian sebelum tanggal pengambilan baru, geser otomatis
      final currentPickup = DateTime(
        _pickupDate.year,
        _pickupDate.month,
        _pickupDate.day,
      );
      final currentReturn = DateTime(
        _returnDate.year,
        _returnDate.month,
        _returnDate.day,
      );
      if (currentReturn.isBefore(currentPickup)) {
        _returnDate = _pickupDate.add(const Duration(days: 2));
      }
    });
  }

  Future<void> _pickReturnDateTime() async {
    final firstDate = DateTime(
      _pickupDate.year,
      _pickupDate.month,
      _pickupDate.day,
    );
    final lastDate = DateTime(DateTime.now().year + 2);

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _returnDate.isBefore(firstDate) ? firstDate : _returnDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'PILIH TANGGAL PENGEMBALIAN',
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _returnTime,
      helpText: 'PILIH JAM PENGEMBALIAN (08:00 - 16:30 WIB)',
    );
    if (pickedTime == null || !mounted) return;

    final newReturnDay = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
    );
    final pickupDay = DateTime(
      _pickupDate.year,
      _pickupDate.month,
      _pickupDate.day,
    );

    if (newReturnDay.isBefore(pickupDay)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Tanggal pengembalian tidak boleh sebelum tanggal pinjam.',
          ),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    if (!_isTimeWithinOperasional(pickedTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Jam operasional pengembalian hanya dibuka pukul 08:00 - 16:30 WIB.',
          ),
          backgroundColor: InventaColors.error,
        ),
      );
    }

    setState(() {
      _returnDate = pickedDate;
      _returnTime = pickedTime;
    });
  }

  void _showSopDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.rule_folder_outlined, color: Color(0xFF07549F)),
              SizedBox(width: 8),
              Text(
                'SOP Peminjaman Alat Polines',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '1. Peminjam wajib civitas akademika aktif Polines dengan KTM yang valid.\n'
                  '2. Pengambilan dan pengembalian dilakukan di Sekretariat UKM Gedung PKM sesuai jam kerja (08:00 - 16:30 WIB).\n'
                  '3. Peminjam wajib memeriksa kelengkapan unit bersama pengurus UKM saat serah terima.\n'
                  '4. Segala kerusakan atau kehilangan barang menjadi tanggung jawab penuh peminjam untuk mengganti unit yang setara.\n'
                  '5. Keterlambatan pengembalian tanpa konfirmasi dapat dikenakan penangguhan izin peminjaman.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: Color(0xFF334155),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Mengerti & Tutup'),
            ),
          ],
        );
      },
    );
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }

  Future<void> _pickKtmFile() async {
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
      final valid = FotoProfilService.validateImage(
        bytes,
        fileName: picked.name,
        mimeType: picked.mimeType,
      );
      if (!valid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto KTM maksimal 2MB, format JPG/JPEG/PNG.'),
            backgroundColor: InventaColors.error,
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _ktmBytes = bytes;
        _fileName = picked.name;
        _fileSize = _formatBytes(bytes.lengthInBytes);
        _ktmFromAccount = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih berkas KTM: $e'),
          backgroundColor: InventaColors.error,
        ),
      );
    }
  }

  void _removeKtmFile() {
    setState(() {
      _fileName = null;
      _fileSize = null;
      _ktmBytes = null;
      _ktmFromAccount = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Berkas KTM dihapus.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickSpjFile() async {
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
      final valid = FotoProfilService.validateImage(
        bytes,
        fileName: picked.name,
        mimeType: picked.mimeType,
      );
      if (!valid) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Berkas surat pengantar maksimal 2MB (JPG/JPEG/PNG).'),
            backgroundColor: InventaColors.error,
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _spjName = picked.name;
        _spjSize = _formatBytes(bytes.lengthInBytes);
        _spjBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memilih surat pengantar: $e'),
          backgroundColor: InventaColors.error,
        ),
      );
    }
  }

  void _removeSpjFile() {
    setState(() {
      _spjName = null;
      _spjSize = null;
      _spjBytes = null;
    });
  }

  Future<void> _submitPengajuan() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    if (!_isFormReady) return;

    setState(() => _isSubmitting = true);

    try {
      if (widget.onSubmit != null) {
        final payload = {
          'alat_id': widget.alatId,
          'jumlah': _jumlah,
          'tanggal_pinjam': _formatApiDate(_pickupDate),
          'tanggal_kembali': _formatApiDate(_returnDate),
          'keperluan': _alasanController.text.trim(),
        };
        await widget.onSubmit!(payload);
      } else {
        await widget.katalogService.ajukanPeminjaman(
          alatId: widget.alatId,
          jumlah: _jumlah,
          tanggalPinjam: _formatApiDate(_pickupDate),
          tanggalKembali: _formatApiDate(_returnDate),
          keperluan: _alasanController.text.trim(),
          lampiranBytes: _spjBytes,
          lampiranFilename: _spjName,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengajuan berhasil dikirim'),
          backgroundColor: Color(0xFF08745A),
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
        SnackBar(
          content: Text(msg),
          backgroundColor: InventaColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FC),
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
          'Form Pengajuan Pinjam',
          style: TextStyle(
            color: Color(0xFF111C2D),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 14),
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0xFF0D5BB5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
        ],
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Form(
            key: _formKey,
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. KARTU RINGKASAN ALAT
                _buildRingkasanAlatCard(),
                const SizedBox(height: 14),

                // 2. KARTU DATA PEMOHON
                _buildDataPemohonCard(),
                const SizedBox(height: 14),

                // 3. KARTU JADWAL & RENCANA PEMINJAMAN
                _buildJadwalCard(),
                const SizedBox(height: 14),

                // 4. KARTU KEPERLUAN & BERKAS PENDUKUNG
                _buildKeperluanDanBerkasCard(),
                const SizedBox(height: 14),

                // 5. KARTU PERSETUJUAN
                _buildPersetujuanCard(),
                const SizedBox(height: 18),

                // 6. TOMBOL KIRIM PENGAJUAN (ORANYE GRADASI)
                _buildSubmitButton(),
                const SizedBox(height: 10),

                // 7. TOMBOL BATAL & KEMBALI
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Batal & Kembali ke Katalog',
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
    );
  }

  /// 1. Kartu Ringkasan Alat
  Widget _buildRingkasanAlatCard() {
    return Container(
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
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Foto Alat
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF0F2648),
                        Color(0xFF0A192F),
                      ],
                    ),
                  ),
                  child: _resolvedFotoUrl != null
                      ? Image.network(
                          _resolvedFotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, st) {
                            return Center(
                              child: Icon(
                                widget.fallbackIcon ?? Icons.camera_alt_rounded,
                                size: 34,
                                color: Colors.white,
                              ),
                            );
                          },
                        )
                      : Center(
                          child: Icon(
                            widget.fallbackIcon ?? Icons.camera_alt_rounded,
                            size: 34,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),

              // Detail Singkat
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.namaAlat ?? 'Alat Inventaris',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111C2D),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.camera_alt_outlined,
                          size: 13,
                          color: Color(0xFF15558E),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            widget.namaUkm ?? 'UKM Fotografi Polines',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF15558E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Biaya Sewa',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    Text(
                      _resolvedBiayaSatuan > 0
                          ? (_jumlah > 1
                              ? 'Rp ${_formatRupiah(_resolvedBiayaSatuan * _jumlah)} ($_jumlah x Rp ${_formatRupiah(_resolvedBiayaSatuan)})'
                              : 'Rp ${_formatRupiah(_resolvedBiayaSatuan)}')
                          : 'Gratis (Rp 0)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF08745A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jumlah Pinjam',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              Row(
                children: [
                  InkWell(
                    onTap: _jumlah > 1
                        ? () => setState(() => _jumlah--)
                        : null,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(6),
                        color: _jumlah > 1
                            ? const Color(0xFFF8FAFC)
                            : const Color(0xFFF1F5F9),
                      ),
                      child: Icon(
                        Icons.remove,
                        size: 16,
                        color: _jumlah > 1
                            ? const Color(0xFF1E293B)
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minWidth: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '$_jumlah',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _jumlah++),
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                        borderRadius: BorderRadius.circular(6),
                        color: const Color(0xFFF8FAFC),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 16,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 2. Kartu Data Pemohon
  Widget _buildDataPemohonCard() {
    return Container(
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
          // Header Row
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: Color(0xFF15558E),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Data Pemohon',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111C2D),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: Color(0xFF08745A),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Terverifikasi',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF08745A),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Kotak Biru Muda Data Mahasiswa
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  'Nama Mahasiswa',
                  widget.namaPemohon ??
                      SessionService.instance.currentUser?['nama']?.toString() ??
                      '-',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  'NIM',
                  widget.nim ??
                      SessionService.instance.currentUser?['nim']?.toString() ??
                      '-',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  'Program Studi',
                  widget.programStudi ??
                      SessionService.instance.currentUser?['prodi']?.toString() ??
                      SessionService.instance.currentUser?['program_studi']?.toString() ??
                      '-',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Field Nomor WhatsApp Aktif
          const Text(
            'Nomor WhatsApp Aktif',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _whatsAppController,
            focusNode: _whatsAppFocusNode,
            keyboardType: TextInputType.phone,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              prefixIcon: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 17,
                  color: Color(0xFF08745A),
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 36,
                minHeight: 36,
              ),
              suffixIcon: IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 17,
                  color: Color(0xFF64748B),
                ),
                onPressed: () => _whatsAppFocusNode.requestFocus(),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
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
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return null;
              final digits = text.replaceAll(RegExp(r'\D'), '');
              if (digits.length < 8) {
                return 'Nomor WhatsApp minimal 8 digit angka.';
              }
              return null;
            },
          ),
          const SizedBox(height: 4),
          const Text(
            'Nomor untuk dihubungi admin UKM',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
            ),
          ),
        ),
      ],
    );
  }

  /// 3. Kartu Jadwal & Rencana Peminjaman
  Widget _buildJadwalCard() {
    return Container(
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
          // Header
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FE),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  size: 15,
                  color: Color(0xFF15558E),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Jadwal & Rencana Peminjaman',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111C2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tanggal & Jam Pengambilan
          const Text(
            'Tanggal & Jam Pengambilan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _pickPickupDateTime,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 17,
                    color: Color(0xFF15558E),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatIndonesianDate(_pickupDate),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111C2D),
                          ),
                        ),
                        Text(
                          _formatTimeWib(_pickupTime),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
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
                  'Jam buka operasional UKM: 08:00 - 16:30 WIB',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Rencana Pengembalian
          const Text(
            'Rencana Pengembalian',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _pickReturnDateTime,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FA),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 17,
                    color: Color(0xFF15558E),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatIndonesianDate(_returnDate),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111C2D),
                          ),
                        ),
                        Text(
                          _formatTimeWib(_returnTime),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Chip Durasi Terhitung Otomatis
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE5EDFC),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.timelapse_rounded,
                  size: 15,
                  color: Color(0xFF15558E),
                ),
                const SizedBox(width: 6),
                Text(
                  'Durasi: $_durasiHari Hari',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15558E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 4. Kartu Keperluan & Berkas Pendukung
  Widget _buildKeperluanDanBerkasCard() {
    return Container(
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
          // Header
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FE),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.assignment_outlined,
                  size: 15,
                  color: Color(0xFF15558E),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Keperluan & Berkas Pendukung',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111C2D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Textarea Alasan Peminjaman
          const Text.rich(
            TextSpan(
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
              children: [
                TextSpan(text: 'Alasan Peminjaman '),
                TextSpan(
                  text: '*',
                  style: TextStyle(color: InventaColors.error),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _alasanController,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF334155),
              height: 1.4,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFEFF4FE),
              contentPadding: const EdgeInsets.all(12),
              hintText: 'Tuliskan alasan peminjaman alat secara spesifik...',
              hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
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
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Keperluan peminjaman wajib diisi.';
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Berkas KTM (Wajib - otomatis dari registrasi/akun jika sudah ada)
          RichText(
            text: const TextSpan(
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
              children: [
                TextSpan(text: 'Kartu Tanda Mahasiswa (KTM) '),
                TextSpan(
                  text: '*',
                  style: TextStyle(color: InventaColors.error),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (_fileName == null)
            InkWell(
              onTap: _pickKtmFile,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FE),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFD6E4FF)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      size: 18,
                      color: Color(0xFF15558E),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Pilih Foto KTM (Wajib)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF15558E),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4FE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD6E4FF)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1FADF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.badge_rounded,
                      color: Color(0xFF08745A),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fileName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111C2D),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Color(0xFF08745A),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              _ktmFromAccount
                                  ? 'Terverifikasi dari Akun'
                                  : '${_fileSize ?? '-'} • Terpilih',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF08745A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_ktmFromAccount)
                    IconButton(
                      tooltip: 'Hapus berkas KTM',
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                      onPressed: _removeKtmFile,
                    )
                  else
                    TextButton(
                      onPressed: _pickKtmFile,
                      child: const Text(
                        'Ganti',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // Surat Pengantar / SPJ (Opsional)
          const Text(
            'Surat Pengantar / SPJ (Opsional)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 6),

          if (_hasSpj) ...[
            Container(
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4FE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD6E4FF)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0EAFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.image_outlined,
                      color: Color(0xFF155EEF),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _spjName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111C2D),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: Color(0xFF08745A),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${_spjSize ?? '-'} • Terpilih',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF08745A),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus surat pengantar',
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Color(0xFF64748B),
                    ),
                    onPressed: _removeSpjFile,
                  ),
                ],
              ),
            ),
          ],

          // Tombol Pilih Surat Pengantar / SPJ (Opsional)
          InkWell(
            onTap: _pickSpjFile,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF4FE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFD3E2FB)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _hasSpj
                        ? Icons.edit_outlined
                        : Icons.add_circle_outline_rounded,
                    size: 16,
                    color: const Color(0xFF15558E),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _hasSpj
                        ? 'Ganti Surat Pengantar / SPJ'
                        : 'Pilih Surat Pengantar / SPJ (Opsional)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15558E),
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

  /// 5. Kartu Persetujuan & SOP
  Widget _buildPersetujuanCard() {
    return Container(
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
      padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: _agreedToTerms,
            activeColor: const Color(0xFF004AA0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            onChanged: (val) {
              setState(() {
                _agreedToTerms = val ?? false;
              });
            },
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: RichText(
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF334155),
                    height: 1.45,
                  ),
                  children: [
                    const TextSpan(
                      text:
                          'Saya bertanggung jawab penuh atas keutuhan, kebersihan, dan ketepatan waktu pengembalian alat inventaris UKM ini sesuai dengan ',
                    ),
                    TextSpan(
                      text: 'SOP Peminjaman Alat Polines',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0D5BB5),
                        decoration: TextDecoration.underline,
                      ),
                      recognizer: _sopTapRecognizer,
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 6. Tombol Kirim Pengajuan (Oranye Gradien)
  Widget _buildSubmitButton() {
    final isEnabled = _isFormReady && !_isSubmitting;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: isEnabled
            ? const LinearGradient(
                colors: [Color(0xFFE58A00), Color(0xFFEF520A)],
              )
            : null,
        color: isEnabled ? null : const Color(0xFFCBD5E1),
        boxShadow: isEnabled
            ? const [
                BoxShadow(
                  color: Color(0x33EF520A),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ElevatedButton.icon(
        onPressed: isEnabled ? _submitPengajuan : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: _isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.send_rounded,
                size: 16,
                color: Colors.white,
              ),
        label: Text(
          _isSubmitting
              ? 'Mengirim Pengajuan...'
              : 'Kirim Pengajuan Peminjaman',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
