import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import '../widgets/inventa_widgets.dart';
import 'pengembalian_page.dart';
import 'riwayat_page.dart';

/// Halaman Detail Peminjaman Alat UKM INVENTA.
/// Menampilkan informasi lengkap peminjaman, status terkini, jadwal,
/// tombol batalkan pengajuan (saat menunggu persetujuan), serta tombol
/// ajukan pengembalian (saat sedang dipinjam / terlambat).
class DetailPeminjamanPage extends StatefulWidget {
  const DetailPeminjamanPage({
    super.key,
    required this.peminjaman,
    required this.statusInfo,
    this.katalogService,
  });

  final Map<String, dynamic> peminjaman;
  final StatusInfo statusInfo;
  final KatalogService? katalogService;

  @override
  State<DetailPeminjamanPage> createState() => _DetailPeminjamanPageState();
}

class _DetailPeminjamanPageState extends State<DetailPeminjamanPage> {
  late final KatalogService _katalogService;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
  }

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

  String get _keperluan => (widget.peminjaman['keperluan'] ?? '-').toString();

  String get _createdAt => (widget.peminjaman['created_at'] ?? '').toString();

  String get _catatanAdmin =>
      (widget.peminjaman['catatan_admin'] ?? '').toString();

  bool get _canCancel =>
      widget.statusInfo.category == RiwayatStatusCategory.menungguPersetujuan;

  bool get _canReturn =>
      widget.statusInfo.category == RiwayatStatusCategory.sedangDipinjam ||
      widget.statusInfo.category == RiwayatStatusCategory.terlambat;

  String _formatSimpleDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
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

  Future<void> _confirmAndCancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Batalkan Pengajuan?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Pengajuan peminjaman "$_namaAlat" akan dibatalkan dan tidak lagi diproses oleh Admin UKM.',
          style: const TextStyle(
            fontSize: 13,
            color: InventaColors.textBody,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Kembali'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: InventaColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Ya, Batalkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    try {
      await _katalogService.batalkanPeminjaman(_peminjamanId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengajuan peminjaman berhasil dibatalkan.'),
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
        SnackBar(
          content: Text(msg),
          backgroundColor: InventaColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tglPinjam = _formatSimpleDate(
        (widget.peminjaman['tanggal_pinjam'] ?? '-').toString());
    final tglKembali = _formatSimpleDate(
        (widget.peminjaman['tanggal_kembali'] ?? '-').toString());

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FC),
      appBar: inventaAppBar(context, title: 'Detail Peminjaman'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 14),
                  _buildJadwalDanKeperluanCard(tglPinjam, tglKembali),
                  if (_catatanAdmin.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _buildCatatanAdminCard(),
                  ],
                  const SizedBox(height: 20),
                  if (_canReturn)
                    GradientButton(
                      label: 'Ajukan Pengembalian',
                      trailingIcon: Icons.assignment_return_rounded,
                      onPressed: () async {
                        final result = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PengembalianPage(
                              peminjaman: widget.peminjaman,
                              katalogService: _katalogService,
                            ),
                          ),
                        );
                        if (result == true && context.mounted) {
                          Navigator.pop(context, true);
                        }
                      },
                    )
                  else ...[
                    _buildStatusInfoHint(),
                    if (_canCancel) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isCancelling ? null : _confirmAndCancel,
                          icon: _isCancelling
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: InventaColors.error,
                                  ),
                                )
                              : const Icon(Icons.cancel_outlined, size: 18),
                          label: Text(
                            _isCancelling
                                ? 'Membatalkan...'
                                : 'Batalkan Pengajuan',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: InventaColors.error,
                            side: const BorderSide(color: InventaColors.error),
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _peminjamanId > 0 ? '#PINJAM-$_peminjamanId' : 'Detail Pinjaman',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.statusInfo.bgColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.statusInfo.dotColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.statusInfo.label,
                      style: TextStyle(
                        color: widget.statusInfo.textColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Builder(
            builder: (context) {
              final rawFoto = (widget.peminjaman['image_url'] ??
                      widget.peminjaman['foto_alat'] ??
                      widget.peminjaman['foto'])
                  ?.toString();
              final fotoUrl = AuthService.resolveMediaUrl(
                rawFoto,
                defaultFolder: 'alat',
              );
              return Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF004D99), InventaColors.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: fotoUrl != null
                        ? Image.network(
                            fotoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              _getAlatIcon(_namaAlat),
                              color: Colors.white,
                              size: 26,
                            ),
                          )
                        : Icon(
                            _getAlatIcon(_namaAlat),
                            color: Colors.white,
                            size: 26,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _namaAlat,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: InventaColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _namaUkm,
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
              );
            },
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Jumlah Unit',
                style: TextStyle(
                  fontSize: 12.5,
                  color: InventaColors.textMuted,
                ),
              ),
              Text(
                '$_jumlah Unit',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: InventaColors.textDark,
                ),
              ),
            ],
          ),
          if (_createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Tanggal Diajukan',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: InventaColors.textMuted,
                  ),
                ),
                Text(
                  _createdAt,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: InventaColors.textDark,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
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

  Widget _buildJadwalDanKeperluanCard(String tglPinjam, String tglKembali) {
    final rawTotal = widget.peminjaman['total_biaya'] ?? 0;
    final totalBiaya = (num.tryParse(rawTotal.toString()) ?? 0).round();
    final statusBayar = (widget.peminjaman['status_pembayaran'] ??
            (totalBiaya > 0 ? 'belum_bayar' : 'gratis'))
        .toString();
    final isLunas = statusBayar == 'lunas';

    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Jadwal & Keperluan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: InventaColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow(
            Icons.calendar_today_outlined,
            'Tanggal Pinjam',
            tglPinjam,
          ),
          const SizedBox(height: 10),
          _infoRow(
            Icons.event_available_outlined,
            'Batas Pengembalian',
            tglKembali,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: totalBiaya <= 0
                  ? const Color(0xFFF8FAFC)
                  : isLunas
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: totalBiaya <= 0
                    ? const Color(0xFFE2E8F0)
                    : isLunas
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFFDE68A),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      totalBiaya > 0
                          ? 'Tagihan Sewa: Rp ${_formatRupiah(totalBiaya)}'
                          : 'Tagihan Sewa: Gratis (Rp 0)',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: InventaColors.textDark,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: totalBiaya <= 0
                            ? const Color(0xFFE0EAFF)
                            : isLunas
                                ? const Color(0xFFD8F3EA)
                                : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        totalBiaya <= 0
                            ? 'Gratis'
                            : isLunas
                                ? 'Lunas'
                                : 'Belum Bayar',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: totalBiaya <= 0
                              ? const Color(0xFF155EEF)
                              : isLunas
                                  ? const Color(0xFF005A3C)
                                  : const Color(0xFF9D4300),
                        ),
                      ),
                    ),
                  ],
                ),
                if (totalBiaya > 0 && !isLunas) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'Pembayaran dilakukan tunai / QRIS saat pengambilan alat di sekretariat UKM.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF9D4300),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Keperluan Peminjaman',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: InventaColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              _keperluan.isNotEmpty ? _keperluan : '-',
              style: const TextStyle(
                fontSize: 13,
                color: InventaColors.textDark,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatatanAdminCard() {
    return Container(
      decoration: _cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Catatan Admin UKM',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: InventaColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF4FE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _catatanAdmin,
              style: const TextStyle(
                fontSize: 12.5,
                color: InventaColors.textBody,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusInfoHint() {
    String message;
    switch (widget.statusInfo.category) {
      case RiwayatStatusCategory.menungguPersetujuan:
        message =
            'Menunggu persetujuan Admin UKM. Anda masih dapat membatalkan pengajuan ini sebelum disetujui.';
        break;
      case RiwayatStatusCategory.disetujuiSiapDiambil:
        message =
            'Pengajuan sudah disetujui! Silakan ambil alat di Sekretariat UKM. Tombol pengembalian akan tersedia setelah Admin UKM mengonfirmasi pengambilan barang.';
        break;
      case RiwayatStatusCategory.sudahDikembalikan:
        message = 'Peminjaman telah selesai dan alat sudah dikembalikan.';
        break;
      case RiwayatStatusCategory.ditolak:
        message = 'Pengajuan peminjaman ini ditolak oleh Admin UKM.';
        break;
      case RiwayatStatusCategory.dibatalkan:
        message = 'Pengajuan peminjaman ini telah Anda batalkan.';
        break;
      default:
        message = 'Status peminjaman: ${widget.statusInfo.label}.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: InventaColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12.5,
                color: InventaColors.textBody,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 17, color: InventaColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: InventaColors.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: InventaColors.textDark,
          ),
        ),
      ],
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
