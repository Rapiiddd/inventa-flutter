import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import 'form_pengajuan_pinjam_page.dart';
import 'katalog_page.dart';

/// Halaman Detail Alat INVENTA
/// Menampilkan informasi komprehensif alat, galeri visual, kelengkapan barang,
/// biaya sewa, serta ketentuan peminjaman sesuai desain sistem inventaris kampus.
class DetailAlatPage extends StatefulWidget {
  const DetailAlatPage({
    super.key,
    this.alat,
    this.alatId,
    this.katalogService,
    this.onPinjamTap,
  });

  final AlatItem? alat;
  final int? alatId;
  final KatalogService? katalogService;
  final VoidCallback? onPinjamTap;

  @override
  State<DetailAlatPage> createState() => _DetailAlatPageState();
}

class _DetailAlatPageState extends State<DetailAlatPage> {
  int _selectedImageIndex = 0;
  late final KatalogService _katalogService;

  AlatItem? _alat;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
    _alat = widget.alat;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final effectiveId = widget.alatId ?? int.tryParse(_alat?.id ?? '');
    if (effectiveId == null || effectiveId <= 0) return;

    if (_alat == null) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final detail = await _katalogService.getDetailAlat(effectiveId);
      if (!mounted) return;
      setState(() {
        _alat = AlatItem.fromApi(detail);
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.message.contains('Sesi telah berakhir')) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (_alat == null) {
        setState(() {
          _errorMessage = msg;
          _isLoading = false;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: const Color(0xFFD92D20),
          ),
        );
      }
    }
  }

  List<String> _getGallery(AlatItem alat) {
    if (alat.galleryImages.isNotEmpty) {
      return alat.galleryImages;
    }
    if (alat.imageUrl != null) {
      return [alat.imageUrl!];
    }
    return const [];
  }

  void _showTanyaDialog(AlatItem alat) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F1FC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.forum_outlined,
                        color: Color(0xFF15558E),
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pusat Bantuan & Pertanyaan Alat',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF111C2D),
                            ),
                          ),
                          Text(
                            alat.ukm,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Ingin bertanya ketersediaan spesifik, kelayakan alat, atau jadwal penggunaan untuk kegiatan kampus?',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildContactRow(
                        Icons.person_pin_rounded,
                        'Penanggung Jawab',
                        'Sekretariat ${alat.ukm}',
                      ),
                      const SizedBox(height: 8),
                      _buildContactRow(
                        Icons.location_on_outlined,
                        'Lokasi Verifikasi',
                        alat.location,
                      ),
                      const SizedBox(height: 8),
                      _buildContactRow(
                        Icons.access_time_rounded,
                        'Jam Operasional',
                        alat.operationalHours,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004AA0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Silakan hubungi Sekretariat ${alat.ukm} di ${alat.location}',
                          ),
                          backgroundColor: const Color(0xFF004AA0),
                        ),
                      );
                    },
                    child: const Text(
                      'Tutup & Hubungi Sekretariat',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContactRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF15558E)),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF334155),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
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
        'Detail Alat',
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
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _alat == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF1F5FC),
        appBar: _buildAppBar(context),
        body: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF004AA0),
          ),
        ),
      );
    }

    if (_errorMessage != null && _alat == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF1F5FC),
        appBar: _buildAppBar(context),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Color(0xFFDE350B),
                ),
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111C2D),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadDetail,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF004AA0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final alat = _alat ??
        const AlatItem(
          id: '0',
          name: 'Alat Tidak Ditemukan',
          ukm: 'UKM',
          category: 'Umum',
          tag: 'Tersedia',
          isAvailable: true,
          fallbackIcon: Icons.inventory_2_rounded,
          description: 'Tidak ada informasi alat.',
          specifications: 'Tidak ada informasi alat.',
        );

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5FC),
      appBar: _buildAppBar(context),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // KARTU 1: GAMBAR & GALERI THUMBNAIL
            _buildGalleryCard(alat),
            const SizedBox(height: 14),

            // KARTU 2: IDENTITAS ALAT & BIAYA SEWA
            _buildInfoCard(alat),
            const SizedBox(height: 14),

            // KARTU 3: ISI BARANG YANG DIPINJAMKAN
            _buildPackageItemsCard(alat),
            const SizedBox(height: 14),

            // KARTU 4: KETENTUAN PEMINJAMAN
            _buildRentalTermsCard(alat),
            const SizedBox(height: 14),

            // KARTU 5: SPESIFIKASI TEKNIS TAMBAHAN
            _buildTechnicalSpecsCard(alat),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomActionBar(alat),
    );
  }

  /// Kartu 1: Gambar Utama + Badges + Baris Thumbnail
  Widget _buildGalleryCard(AlatItem alat) {
    final gallery = _getGallery(alat);
    final currentImage =
        gallery.isNotEmpty ? gallery[_selectedImageIndex % gallery.length] : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2852),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Frame Gambar Utama
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 220,
              width: double.infinity,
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
              child: Stack(
                children: [
                  // Gambar Produk atau Fallback Icon
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: currentImage != null
                          ? Image.network(
                              currentImage,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return Center(
                                  child: Icon(
                                    alat.fallbackIcon,
                                    size: 80,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  ),
                                );
                              },
                            )
                          : Center(
                              child: Icon(
                                alat.fallbackIcon,
                                size: 80,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                    ),
                  ),

                  // Overlay Badge Atas: Status Ketersediaan & Asset ID
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Badge Status (Tersedia / Sedang Dipinjam)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x1F000000),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: alat.isAvailable
                                      ? const Color(0xFF08745A)
                                      : const Color(0xFFDE350B),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                alat.isAvailable ? 'Tersedia' : 'Sedang Dipinjam',
                                style: TextStyle(
                                  color: alat.isAvailable
                                      ? const Color(0xFF08745A)
                                      : const Color(0xFFDE350B),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Badge Asset ID
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF15558E).withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'Asset ID: ${alat.effectiveAssetId}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Baris Thumbnail Galeri
          if (gallery.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: List.generate(
                gallery.length > 4 ? 4 : gallery.length,
                (index) {
                  final isSelected = _selectedImageIndex == index;
                  final thumbUrl = gallery[index];

                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedImageIndex = index),
                      child: Container(
                        height: 56,
                        margin: EdgeInsets.only(
                          left: index == 0 ? 0 : 3.5,
                          right: index == (gallery.length > 4 ? 3 : gallery.length - 1)
                              ? 0
                              : 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF0D5BB5)
                                : const Color(0xFFE2E8F0),
                            width: isSelected ? 2.2 : 1,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            thumbUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, st) {
                              return Center(
                                child: Icon(
                                  alat.fallbackIcon,
                                  size: 20,
                                  color: const Color(0xFF64748B),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Kartu 2: Identitas Alat, Deskripsi, dan Kotak Biaya Sewa
  Widget _buildInfoCard(AlatItem alat) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2852),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag UKM & Kategori
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 15,
                    color: Color(0xFF15558E),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      alat.ukm,
                      style: const TextStyle(
                        color: Color(0xFF15558E),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (alat.category.isNotEmpty && alat.category != alat.ukm) ...[
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF64748B),
                  ),
                ),
                Text(
                  alat.category,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          // Nama Alat
          Text(
            alat.displayName,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111C2D),
              height: 1.3,
            ),
          ),
          const SizedBox(height: 6),

          // Deskripsi Alat
          Text(
            alat.description,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF4B5563),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),

          // Kotak Biaya Sewa
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F3FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0E7FF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BIAYA SEWA',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 3),
                RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontFamily: 'sans-serif',
                      color: Color(0xFF15558E),
                      fontWeight: FontWeight.w800,
                    ),
                    children: [
                      const TextSpan(
                        text: 'Rp\n',
                        style: TextStyle(fontSize: 12, height: 1.1),
                      ),
                      TextSpan(
                        text: alat.rentalFee.replaceFirst('Rp ', '').replaceFirst('Rp', ''),
                        style: const TextStyle(fontSize: 20, height: 1.1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu 3: Isi Barang Yang Dipinjamkan (Daftar Kelengkapan Item)
  Widget _buildPackageItemsCard(AlatItem alat) {
    final items = alat.packageItems;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2852),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Isi Barang Yang Dipinjamkan',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Pastikan semua item di bawah ini ada saat serah terima di Sekretariat UKM:',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),

          // Chips / Pills Kelengkapan
          if (items.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items.map((item) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF3FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFD6E4FF),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 15,
                        color: Color(0xFF0D9488),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            )
          else
            const Text(
              'Kelengkapan standar unit dan kabel konektor operasional.',
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
        ],
      ),
    );
  }

  /// Kartu 4: Ketentuan Peminjaman Sesuai Desain
  Widget _buildRentalTermsCard(AlatItem alat) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEBF2FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD3E2FB)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 17,
                color: Color(0xFF15558E),
              ),
              SizedBox(width: 7),
              Text(
                'Ketentuan Peminjaman',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF15558E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),

          // Poin 1: Durasi Pinjam
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 16,
                color: Color(0xFF15558E),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(text: 'Durasi maksimal pinjam: '),
                      TextSpan(
                        text: '${alat.maxLoanDays} Hari Operasional',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const TextSpan(text: ' berturut-turut.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),

          // Poin 2: KTM Aktif
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.badge_outlined,
                size: 16,
                color: Color(0xFF15558E),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Menyertakan foto Kartu Tanda Mahasiswa (KTM) aktif dan tujuan peminjaman.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF334155),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),

          // Poin 3: Titik Pengambilan
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Color(0xFF15558E),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF334155),
                      height: 1.4,
                    ),
                    children: [
                      const TextSpan(text: 'Titik Pengambilan: '),
                      TextSpan(
                        text: alat.location,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      TextSpan(text: ' (${alat.operationalHours}).'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kartu 5: Spesifikasi Teknis & Kelengkapan Detail
  Widget _buildTechnicalSpecsCard(AlatItem alat) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2852),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Spesifikasi Teknis & Kelengkapan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Text(
              alat.specifications,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF334155),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Sticky Bottom Action Bar: Tombol Tanya + Ajukan Peminjaman
  Widget _buildBottomActionBar(AlatItem alat) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFEEF2F6), width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F0D2852),
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Tombol Tanya
            InkWell(
              onTap: () => _showTanyaDialog(alat),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 62,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 19,
                      color: Color(0xFF15558E),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tanya',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF15558E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Tombol Ajukan Peminjaman
            Expanded(
              child: SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () {
                    if (widget.onPinjamTap != null) {
                      widget.onPinjamTap!();
                    } else if (alat.isAvailable) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FormPengajuanPinjamPage(
                            alatId: int.tryParse(alat.id) ?? widget.alatId ?? 0,
                            namaAlat: alat.displayName,
                            namaUkm: alat.ukm,
                            biayaSewa: alat.rentalFee,
                            fotoUrl: alat.imageUrl,
                            fallbackIcon: alat.fallbackIcon,
                            katalogService: _katalogService,
                          ),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: alat.isAvailable
                        ? const Color(0xFFE65100)
                        : const Color(0xFF9E9E9E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                  ),
                  label: Text(
                    alat.isAvailable ? 'Ajukan Peminjaman' : 'Alat Sedang Dipinjam',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
