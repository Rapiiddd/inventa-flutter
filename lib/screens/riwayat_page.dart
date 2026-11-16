import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';

/// Halaman Riwayat Peminjaman Alat UKM INVENTA.
/// Menampilkan daftar riwayat peminjaman dari backend dengan status badge:
/// Menunggu, Disetujui, Ditolak, Sedang Dipinjam, dan Selesai.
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
  String? _errorMessage;
  List<Map<String, dynamic>> _riwayatList = [];

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
    _fetchRiwayat();
  }

  Future<void> _fetchRiwayat() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _katalogService.getRiwayatPeminjaman();
      if (!mounted) return;
      setState(() {
        _riwayatList = list;
        _isLoading = false;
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
    }
  }

  Widget _buildStatusBadge(String? status) {
    final s = (status ?? 'menunggu').toLowerCase().trim();
    Color bgColor;
    Color textColor;
    Color dotColor;
    String label;

    if (s.contains('setuju') || s == 'approved') {
      bgColor = const Color(0xFFD1FADF);
      textColor = const Color(0xFF027A48);
      dotColor = const Color(0xFF12B76A);
      label = 'Disetujui';
    } else if (s.contains('tolak') || s == 'rejected') {
      bgColor = const Color(0xFFFEE4E2);
      textColor = const Color(0xFFB42318);
      dotColor = const Color(0xFFF04438);
      label = 'Ditolak';
    } else if (s.contains('pinjam') || s == 'borrowed') {
      bgColor = const Color(0xFFE0EAFF);
      textColor = const Color(0xFF155EEF);
      dotColor = const Color(0xFF2E90FA);
      label = 'Sedang Dipinjam';
    } else if (s.contains('selesai') || s == 'completed' || s == 'kembali') {
      bgColor = const Color(0xFFECFDF3);
      textColor = const Color(0xFF08745A);
      dotColor = const Color(0xFF08745A);
      label = 'Selesai';
    } else {
      // Menunggu / Pending
      bgColor = const Color(0xFFFEF0C7);
      textColor = const Color(0xFFB54708);
      dotColor = const Color(0xFFF79009);
      label = 'Menunggu';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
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
              color: dotColor,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayatCard(Map<String, dynamic> item) {
    final namaAlat = (item['nama_alat'] ?? 'Alat Inventaris').toString();
    final ukm = (item['ukm'] ?? 'UKM Polines').toString();
    final status = item['status']?.toString();
    final jumlah = item['jumlah']?.toString() ?? '1';
    final tglPinjam = (item['tanggal_pinjam'] ?? '-').toString();
    final tglKembali = (item['tanggal_kembali'] ?? '-').toString();
    final keperluan = (item['keperluan'] ?? '').toString();
    final createdAt = (item['created_at'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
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
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFD6E3FF),
                  borderRadius: BorderRadius.circular(9999),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                child: Text(
                  ukm,
                  style: const TextStyle(
                    color: Color(0xFF00468C),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              _buildStatusBadge(status),
            ],
          ),
          const SizedBox(height: 10),

          // Nama Alat
          Text(
            namaAlat,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),

          // Keperluan
          if (keperluan.isNotEmpty) ...[
            Text(
              keperluan,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF475569),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Kotak Detail Periode & Jumlah
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFEEF2F6)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: Color(0xFF15558E),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$tglPinjam s/d $tglKembali',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7EEFF),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$jumlah Unit',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF004D99),
                    ),
                  ),
                ),
              ],
            ),
          ),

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

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF004D99),
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(child: _buildErrorState(_errorMessage!));
    }

    if (_riwayatList.isEmpty) {
      return Center(child: _buildEmptyState());
    }

    return RefreshIndicator(
      onRefresh: _fetchRiwayat,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _riwayatList.length,
        itemBuilder: (context, index) {
          return _buildRiwayatCard(_riwayatList[index]);
        },
      ),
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
