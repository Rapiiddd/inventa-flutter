import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import 'detail_peminjaman_page.dart';
import 'pengembalian_page.dart';

/// Status kategori peminjaman untuk pemetaan badge dan filter
enum RiwayatStatusCategory {
  menungguPersetujuan,
  disetujuiSiapDiambil,
  sedangDipinjam,
  menungguPengembalian,
  sudahDikembalikan,
  ditolak,
  dibatalkan,
  terlambat,
  lainnya,
}

class StatusInfo {
  final String label;
  final Color bgColor;
  final Color textColor;
  final Color dotColor;
  final RiwayatStatusCategory category;

  const StatusInfo({
    required this.label,
    required this.bgColor,
    required this.textColor,
    required this.dotColor,
    required this.category,
  });
}

/// Halaman Riwayat Peminjaman Alat UKM INVENTA.
/// Menampilkan daftar riwayat peminjaman dari backend dengan status badge:
/// Menunggu Persetujuan, Disetujui Siap Diambil, Sedang Dipinjam, Sudah Dikembalikan, Ditolak, Terlambat.
class RiwayatPage extends StatefulWidget {
  const RiwayatPage({
    super.key,
    this.isEmbedded = false,
    this.katalogService,
  });

  final bool isEmbedded;
  final KatalogService? katalogService;

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  late final KatalogService _katalogService;

  bool _isLoading = true;
  bool _isFetching = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _riwayatList = [];
  String _selectedFilter = 'Semua';

  final List<String> _filterOptions = const [
    'Semua',
    'Aktif',
    'Selesai',
  ];

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
    _fetchRiwayat();
  }

  @override
  void didUpdateWidget(covariant RiwayatPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fetchRiwayat();
  }

  Future<void> _fetchRiwayat() async {
    if (_isFetching) return;
    _isFetching = true;

    if (_riwayatList.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final list = await _katalogService.getRiwayatPeminjaman();
      if (!mounted) return;
      setState(() {
        _riwayatList = list;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.message.contains('Sesi telah berakhir')) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    } finally {
      _isFetching = false;
    }
  }

  String _normalizeStatus(dynamic raw) {
    if (raw == null) return '';
    return raw.toString().trim().toLowerCase().replaceAll(RegExp(r'[\s_]+'), '');
  }

  String _formatCustomStatus(String raw) {
    final clean = raw.trim().replaceAll('_', ' ');
    if (clean.isEmpty) return 'Tidak Diketahui';
    return clean.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  StatusInfo _resolveStatusInfo(String? rawStatus) {
    final raw = (rawStatus ?? '').trim();
    final norm = _normalizeStatus(raw);

    // 1. menunggu / pending / diajukan -> label "Menunggu Persetujuan" (oranye)
    if (norm == 'menunggu' ||
        norm == 'pending' ||
        norm == 'diajukan' ||
        norm == 'menungguapproval') {
      return const StatusInfo(
        label: 'Menunggu Persetujuan',
        bgColor: Color(0xFFFEF0C7),
        textColor: Color(0xFFB54708),
        dotColor: Color(0xFFF79009),
        category: RiwayatStatusCategory.menungguPersetujuan,
      );
    }

    // 2. menunggu_pengambilan / disetujui / diterima -> label "Disetujui, Siap Diambil" (hijau)
    if (norm == 'menunggupengambilan' ||
        norm == 'disetujui' ||
        norm == 'diterima' ||
        norm == 'approved') {
      return const StatusInfo(
        label: 'Disetujui, Siap Diambil',
        bgColor: Color(0xFFD1FADF),
        textColor: Color(0xFF027A48),
        dotColor: Color(0xFF12B76A),
        category: RiwayatStatusCategory.disetujuiSiapDiambil,
      );
    }

    // 3. sudah_diambil / dipinjam / sedang_dipinjam -> label "Sedang Dipinjam" (biru)
    if (norm == 'sudahdiambil' ||
        norm == 'dipinjam' ||
        norm == 'sedangdipinjam' ||
        norm == 'borrowed') {
      return const StatusInfo(
        label: 'Sedang Dipinjam',
        bgColor: Color(0xFFE0EAFF),
        textColor: Color(0xFF155EEF),
        dotColor: Color(0xFF2E90FA),
        category: RiwayatStatusCategory.sedangDipinjam,
      );
    }

    // 3b. menunggu_pengembalian / pengembalian -> label "Menunggu Verifikasi Kembali" (oranye)
    if (norm == 'menunggupengembalian' || norm == 'pengembalian') {
      return const StatusInfo(
        label: 'Menunggu Verifikasi Kembali',
        bgColor: Color(0xFFFEF0C7),
        textColor: Color(0xFFB54708),
        dotColor: Color(0xFFF79009),
        category: RiwayatStatusCategory.menungguPengembalian,
      );
    }

    // 4. sudah_dikembalikan / dikembalikan / selesai -> label "Sudah Dikembalikan" (abu-abu)
    if (norm == 'sudahdikembalikan' ||
        norm == 'dikembalikan' ||
        norm == 'selesai' ||
        norm == 'completed') {
      return const StatusInfo(
        label: 'Sudah Dikembalikan',
        bgColor: Color(0xFFF1F5F9),
        textColor: Color(0xFF475569),
        dotColor: Color(0xFF64748B),
        category: RiwayatStatusCategory.sudahDikembalikan,
      );
    }

    // 5. ditolak / rejected -> label "Ditolak" (merah)
    if (norm == 'ditolak' || norm == 'rejected') {
      return const StatusInfo(
        label: 'Ditolak',
        bgColor: Color(0xFFFEE4E2),
        textColor: Color(0xFFB42318),
        dotColor: Color(0xFFF04438),
        category: RiwayatStatusCategory.ditolak,
      );
    }

    // 5b. dibatalkan / cancelled / batal -> label "Dibatalkan" (abu-abu)
    if (norm == 'dibatalkan' || norm == 'cancelled' || norm == 'canceled' || norm == 'batal') {
      return const StatusInfo(
        label: 'Dibatalkan',
        bgColor: Color(0xFFF1F5F9),
        textColor: Color(0xFF475569),
        dotColor: Color(0xFF94A3B8),
        category: RiwayatStatusCategory.dibatalkan,
      );
    }

    // 6. terlambat / belum_kembali -> label "Terlambat" (merah)
    if (norm == 'terlambat' ||
        norm == 'belumkembali' ||
        norm == 'late' ||
        norm == 'overdue') {
      return const StatusInfo(
        label: 'Terlambat',
        bgColor: Color(0xFFFEE4E2),
        textColor: Color(0xFFB42318),
        dotColor: Color(0xFFF04438),
        category: RiwayatStatusCategory.terlambat,
      );
    }

    // 7. nilai lain yang tidak dikenal -> tampilkan teks status apa adanya dengan underscore diganti spasi dan huruf awal besar
    if (raw.isEmpty) {
      return const StatusInfo(
        label: 'Menunggu Persetujuan',
        bgColor: Color(0xFFFEF0C7),
        textColor: Color(0xFFB54708),
        dotColor: Color(0xFFF79009),
        category: RiwayatStatusCategory.menungguPersetujuan,
      );
    }

    return StatusInfo(
      label: _formatCustomStatus(raw),
      bgColor: const Color(0xFFF1F5F9),
      textColor: const Color(0xFF334155),
      dotColor: const Color(0xFF64748B),
      category: RiwayatStatusCategory.lainnya,
    );
  }

  bool _isItemMatchingFilter(Map<String, dynamic> item, String filter) {
    if (filter == 'Semua') return true;

    final info = _resolveStatusInfo(item['status']?.toString());
    final cat = info.category;

    if (filter == 'Aktif') {
      return cat == RiwayatStatusCategory.menungguPersetujuan ||
          cat == RiwayatStatusCategory.disetujuiSiapDiambil ||
          cat == RiwayatStatusCategory.sedangDipinjam ||
          cat == RiwayatStatusCategory.menungguPengembalian ||
          cat == RiwayatStatusCategory.terlambat;
    }

    if (filter == 'Selesai') {
      return cat == RiwayatStatusCategory.sudahDikembalikan ||
          cat == RiwayatStatusCategory.ditolak ||
          cat == RiwayatStatusCategory.dibatalkan;
    }

    if (filter == 'Menunggu' || filter == 'Menunggu Persetujuan') {
      return cat == RiwayatStatusCategory.menungguPersetujuan;
    }
    if (filter == 'Disetujui' || filter == 'Disetujui, Siap Diambil') {
      return cat == RiwayatStatusCategory.disetujuiSiapDiambil;
    }
    if (filter == 'Sedang Dipinjam') {
      return cat == RiwayatStatusCategory.sedangDipinjam;
    }
    if (filter == 'Sudah Dikembalikan') {
      return cat == RiwayatStatusCategory.sudahDikembalikan;
    }
    if (filter == 'Ditolak') {
      return cat == RiwayatStatusCategory.ditolak;
    }
    if (filter == 'Terlambat') {
      return cat == RiwayatStatusCategory.terlambat;
    }

    return true;
  }

  List<Map<String, dynamic>> get _filteredRiwayatList {
    if (_selectedFilter == 'Semua') {
      return _riwayatList;
    }
    return _riwayatList
        .where((item) => _isItemMatchingFilter(item, _selectedFilter))
        .toList();
  }

  Widget _buildStatusBadge(String? status) {
    final info = _resolveStatusInfo(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: info.bgColor,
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
              color: info.dotColor,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            info.label,
            style: TextStyle(
              color: info.textColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAlatIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kamera') || lower.contains('lens') || lower.contains('dslr')) {
      return Icons.camera_alt_rounded;
    } else if (lower.contains('bola') || lower.contains('futsal') || lower.contains('basket')) {
      return Icons.sports_soccer_rounded;
    } else if (lower.contains('tripod') || lower.contains('gimbal') || lower.contains('video')) {
      return Icons.videocam_rounded;
    } else if (lower.contains('sound') || lower.contains('mic') || lower.contains('audio') || lower.contains('speaker')) {
      return Icons.volume_up_rounded;
    } else if (lower.contains('tenda') || lower.contains('camping')) {
      return Icons.holiday_village_rounded;
    }
    return Icons.inventory_2_rounded;
  }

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
        'Des'
      ];
      return '${dt.day} ${months[dt.month]} ${dt.year}';
    } catch (_) {
      return dateStr;
    }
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

  Widget _buildRiwayatCard(Map<String, dynamic> item) {
    final namaAlat = (item['nama_alat'] ?? 'Alat Inventaris').toString();
    final ukm = (item['ukm'] ?? 'UKM Polines').toString();
    final status = item['status']?.toString();
    final jumlah = item['jumlah']?.toString() ?? '1';
    final rawTglPinjam = (item['tanggal_pinjam'] ?? '-').toString();
    final rawTglKembali = (item['tanggal_kembali'] ?? '-').toString();
    final tglPinjam = _formatSimpleDate(rawTglPinjam);
    final tglKembali = _formatSimpleDate(rawTglKembali);
    final keperluan = (item['keperluan'] ?? '').toString();
    final catatanAdmin = (item['catatan_admin'] ?? '').toString().trim();
    final createdAt = (item['created_at'] ?? '').toString();
    final rawTotalBiaya = item['total_biaya'] ?? 0;
    final totalBiaya = (num.tryParse(rawTotalBiaya.toString()) ?? 0).round();
    final statusPembayaran =
        (item['status_pembayaran'] ?? (totalBiaya > 0 ? 'belum_bayar' : 'gratis'))
            .toString();
    final statusCategory = _resolveStatusInfo(status).category;
    final showRejectedNotice = catatanAdmin.isNotEmpty &&
        (statusCategory == RiwayatStatusCategory.sedangDipinjam ||
            statusCategory == RiwayatStatusCategory.terlambat);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Tag UKM & Badge Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF2FE),
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 9, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.group_outlined,
                        size: 13,
                        color: Color(0xFF004D99),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          ukm,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF004D99),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 12),

          // Baris Alat: Foto/Ikon Alat + Nama Alat & Badge Jumlah
          Builder(
            builder: (context) {
              final rawFoto = (item['image_url'] ??
                      item['foto_alat'] ??
                      item['foto'])
                  ?.toString();
              final fotoAlatUrl = AuthService.resolveMediaUrl(
                rawFoto,
                defaultFolder: 'alat',
              );
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF004D99), Color(0xFF07549F)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: fotoAlatUrl != null
                        ? Image.network(
                            fotoAlatUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              _getAlatIcon(namaAlat),
                              color: Colors.white,
                              size: 22,
                            ),
                          )
                        : Icon(
                            _getAlatIcon(namaAlat),
                            color: Colors.white,
                            size: 22,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          namaAlat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111C2D),
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Jumlah Pinjam: $jumlah Unit',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF15558E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Keperluan
          if (keperluan.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEEF2F6)),
              ),
              child: Text(
                'Keperluan: $keperluan',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF475569),
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: totalBiaya <= 0
                  ? const Color(0xFFF8FAFC)
                  : statusPembayaran == 'lunas'
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: totalBiaya <= 0
                    ? const Color(0xFFE2E8F0)
                    : statusPembayaran == 'lunas'
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFFDE68A),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  totalBiaya > 0
                      ? 'Biaya Sewa: Rp ${_formatRupiah(totalBiaya)}'
                      : 'Biaya Sewa: Gratis (Rp 0)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111C2D),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: totalBiaya <= 0
                        ? const Color(0xFFE0EAFF)
                        : statusPembayaran == 'lunas'
                            ? const Color(0xFFD8F3EA)
                            : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    totalBiaya <= 0
                        ? 'Gratis'
                        : statusPembayaran == 'lunas'
                            ? 'Lunas'
                            : 'Belum Bayar',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: totalBiaya <= 0
                          ? const Color(0xFF155EEF)
                          : statusPembayaran == 'lunas'
                              ? const Color(0xFF005A3C)
                              : const Color(0xFF9D4300),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Kotak Jadwal Periode Peminjaman
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F6FD),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFDCE8FA)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  size: 15,
                  color: Color(0xFF004D99),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$tglPinjam s/d $tglKembali',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (showRejectedNotice) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE4E2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Text(
                'Bukti pengembalian ditolak: $catatanAdmin',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB42318),
                ),
              ),
            ),
          ],

          if (createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Diajukan: $createdAt',
              style: const TextStyle(
                fontSize: 10.5,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final statusInfo = _resolveStatusInfo(status);
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DetailPeminjamanPage(
                          peminjaman: item,
                          statusInfo: statusInfo,
                          katalogService: _katalogService,
                        ),
                      ),
                    );
                    if (result == true) {
                      _fetchRiwayat();
                    }
                  },
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Detail Peminjaman'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF004D99),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (_resolveStatusInfo(status).category ==
                      RiwayatStatusCategory.sedangDipinjam ||
                  _resolveStatusInfo(status).category ==
                      RiwayatStatusCategory.terlambat) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PengembalianPage(
                            peminjaman: item,
                            katalogService: _katalogService,
                          ),
                        ),
                      );
                      if (result == true) {
                        _fetchRiwayat();
                      }
                    },
                    icon:
                        const Icon(Icons.assignment_return_outlined, size: 16),
                    label: const Text('Ajukan Pengembalian'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004D99),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF4FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              size: 38,
              color: Color(0xFF004D99),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum Ada Riwayat',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Riwayat pengajuan peminjaman alat Anda akan muncul di sini setelah diajukan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _fetchRiwayat,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Perbarui'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF004D99),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: Color(0xFFDE350B),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _fetchRiwayat,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Coba Lagi'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF004D99),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStats() {
    int aktifCount = 0;
    int selesaiCount = 0;
    int terlambatCount = 0;

    for (final item in _riwayatList) {
      final cat = _resolveStatusInfo(item['status']?.toString()).category;
      if (cat == RiwayatStatusCategory.terlambat) {
        terlambatCount++;
      } else if (cat == RiwayatStatusCategory.sudahDikembalikan ||
          cat == RiwayatStatusCategory.ditolak ||
          cat == RiwayatStatusCategory.dibatalkan) {
        selesaiCount++;
      } else if (cat == RiwayatStatusCategory.menungguPersetujuan ||
          cat == RiwayatStatusCategory.disetujuiSiapDiambil ||
          cat == RiwayatStatusCategory.sedangDipinjam ||
          cat == RiwayatStatusCategory.menungguPengembalian) {
        aktifCount++;
      }
    }

    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              label: 'PEMINJAMAN AKTIF',
              count: aktifCount,
              labelColor: const Color(0xFFE58A00),
              valueColor: const Color(0xFFE58A00),
              onTap: () => setState(() => _selectedFilter = 'Aktif'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              label: 'SELESAI',
              count: selesaiCount,
              labelColor: const Color(0xFF08745A),
              valueColor: const Color(0xFF08745A),
              onTap: () => setState(() => _selectedFilter = 'Selesai'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              label: 'TERLAMBAT',
              count: terlambatCount,
              labelColor: const Color(0xFFD92D20),
              valueColor: const Color(0xFF111C2D),
              onTap: () => setState(() => _selectedFilter = 'Terlambat'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required int count,
    required Color labelColor,
    required Color valueColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE8EEF8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: labelColor,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: valueColor,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: _filterOptions.map((filter) {
            final isSelected = _selectedFilter == filter;
            final count = filter == 'Semua'
                ? _riwayatList.length
                : _riwayatList
                    .where((item) => _isItemMatchingFilter(item, filter))
                    .length;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(
                  '$filter ($count)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : const Color(0xFF475569),
                  ),
                ),
                selected: isSelected,
                selectedColor: const Color(0xFF004D99),
                backgroundColor: const Color(0xFFF1F5F9),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isSelected ? const Color(0xFF004D99) : const Color(0xFFE2E8F0),
                  ),
                ),
                showCheckmark: false,
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  }
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmptyFilteredState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Color(0xFFEFF4FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.filter_list_off_rounded,
              size: 30,
              color: Color(0xFF004D99),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Tidak Ada Riwayat ($_selectedFilter)',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Belum ada peminjaman dengan status "$_selectedFilter".',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF004D99),
        ),
      );
    }

    if (_errorMessage != null) {
      return RefreshIndicator(
        onRefresh: _fetchRiwayat,
        color: const Color(0xFF004D99),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Center(child: _buildErrorState(_errorMessage!)),
          ),
        ),
      );
    }

    if (_riwayatList.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchRiwayat,
        color: const Color(0xFF004D99),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.7,
            child: Center(child: _buildEmptyState()),
          ),
        ),
      );
    }

    final filtered = _filteredRiwayatList;

    return Column(
      children: [
        _buildSummaryStats(),
        _buildFilterChips(),
        const Divider(height: 1, thickness: 1, color: Color(0xFFEDF2F7)),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchRiwayat,
            color: const Color(0xFF004D99),
            child: filtered.isEmpty
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(child: _buildEmptyFilteredState()),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      return _buildRiwayatCard(filtered[index]);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmbedded) {
      return _buildBody();
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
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
          'Riwayat Peminjaman',
          style: TextStyle(
            color: Color(0xFF111C2D),
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: const Color(0xFFEDF2F7),
            height: 1,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }
}
