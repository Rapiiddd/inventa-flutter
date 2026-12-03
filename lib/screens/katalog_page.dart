import 'dart:async';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';
import '../widgets/inventa_widgets.dart';
import 'detail_alat_page.dart';
import 'form_pengajuan_pinjam_page.dart';
import 'notifikasi_page.dart';
import 'profil_page.dart';
import 'riwayat_page.dart';
import 'scan_qr_alat_page.dart';

/// Alias untuk kompatibilitas kode hasil ekspor Figma
typedef KatalogAlatUKM = KatalogPage;

/// Model data inventaris alat UKM
class AlatItem {
  final String id;
  final String assetId;
  final String name;
  final String? fullName;
  final String ukm;
  final String category;
  final String tag;
  final int? kategoriId;
  final bool isAvailable;
  final String? imageUrl;
  final List<String> galleryImages;
  final IconData fallbackIcon;
  final String description;
  final String rentalFee;
  final int biayaPinjam;
  final List<String> packageItems;
  final String specifications;
  final String location;
  final int maxLoanDays;
  final String operationalHours;

  const AlatItem({
    required this.id,
    this.assetId = '',
    required this.name,
    this.fullName,
    required this.ukm,
    required this.category,
    required this.tag,
    this.kategoriId,
    required this.isAvailable,
    this.imageUrl,
    this.galleryImages = const [],
    required this.fallbackIcon,
    required this.description,
    this.rentalFee = 'Rp 0',
    this.biayaPinjam = 0,
    this.packageItems = const [],
    required this.specifications,
    this.location = 'Gedung PKM Polines Lt. 2',
    this.maxLoanDays = 3,
    this.operationalHours = '09.00 - 16.00 WIB',
  });

  static String formatRupiah(int value) {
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

  factory AlatItem.fromApi(Map<String, dynamic> json) {
    final rawId = json['id']?.toString() ?? '0';
    final nama = (json['nama_alat'] ?? json['name'] ?? '').toString();

    // Parse category
    String cat = '';
    if (json['kategori'] is Map) {
      final k = json['kategori'] as Map;
      cat = (k['nama_kategori'] ?? k['nama'] ?? k['name'] ?? '').toString();
    } else if (json['kategori'] != null) {
      cat = json['kategori'].toString();
    }
    if (cat.isEmpty) {
      cat = (json['kategori_nama'] ?? 'Umum').toString();
    }

    // Parse UKM
    String ukmStr = '';
    if (json['ukm'] is Map) {
      final u = json['ukm'] as Map;
      ukmStr = (u['nama_ukm'] ?? u['nama'] ?? u['name'] ?? '').toString();
    } else if (json['ukm'] != null) {
      ukmStr = json['ukm'].toString();
    }
    if (ukmStr.isEmpty) {
      ukmStr = (json['nama_ukm'] ?? 'UKM Polines').toString();
    }

    final lokasi =
        (json['ukm_lokasi'] ?? json['lokasi'] ?? 'Gedung PKM Polines').toString();
    final deskripsi = (json['deskripsi'] ??
            json['description'] ??
            'Tidak ada deskripsi tersedia.')
        .toString();
    final fotoRaw = (json['image_url'] ??
            json['foto'] ??
            json['foto_alat'] ??
            json['gambar'])
        ?.toString();
    final resolvedFoto = AuthService.resolveMediaUrl(
      fotoRaw,
      defaultFolder: 'alat',
    );

    final rawBiaya =
        json['biaya_pinjam'] ?? json['harga_sewa'] ?? json['biaya'] ?? 0;
    final parsedBiaya = (num.tryParse(rawBiaya.toString()) ?? 0).round();
    final formattedFee = parsedBiaya > 0
        ? 'Rp ${formatRupiah(parsedBiaya)}'
        : 'Gratis (Rp 0)';

    final rawKodeAset = json['kode_aset']?.toString().trim();
    final rawStatus = (json['status'] ?? 'tersedia').toString().toLowerCase();
    final isAvail = rawStatus != 'tidak_tersedia' && json['aktif'] != false;

    final lowerName = nama.toLowerCase();
    final lowerCat = cat.toLowerCase();
    IconData icon = Icons.inventory_2_rounded;
    if (lowerName.contains('kamera') ||
        lowerName.contains('lens') ||
        lowerCat.contains('foto')) {
      icon = Icons.camera_alt_rounded;
    } else if (lowerName.contains('tripod') ||
        lowerName.contains('gimbal') ||
        lowerName.contains('video')) {
      icon = Icons.videocam_rounded;
    } else if (lowerName.contains('sound') ||
        lowerName.contains('mic') ||
        lowerName.contains('audio') ||
        lowerCat.contains('musik')) {
      icon = Icons.album_rounded;
    } else if (lowerName.contains('arduino') ||
        lowerName.contains('sensor') ||
        lowerCat.contains('robot')) {
      icon = Icons.memory_rounded;
    } else if (lowerCat.contains('olahraga') || lowerName.contains('bola')) {
      icon = Icons.sports_soccer_rounded;
    }

    final parsedKategoriId = json['kategori_id'] is int
        ? json['kategori_id'] as int
        : int.tryParse(json['kategori_id']?.toString() ?? '');

    return AlatItem(
      id: rawId,
      assetId: (rawKodeAset != null && rawKodeAset.isNotEmpty)
          ? rawKodeAset
          : '#$rawId',
      name: nama,
      fullName: nama,
      ukm: ukmStr,
      category: cat,
      tag: cat.isNotEmpty ? cat : 'Tersedia',
      kategoriId: parsedKategoriId,
      isAvailable: isAvail,
      imageUrl: resolvedFoto,
      fallbackIcon: icon,
      description: deskripsi,
      rentalFee: formattedFee,
      biayaPinjam: parsedBiaya,
      specifications: deskripsi,
      location: lokasi,
      packageItems: const ['Unit alat utama'],
    );
  }

  String get displayName => fullName ?? name;

  String get effectiveAssetId {
    if (assetId.isNotEmpty) return assetId;
    return '#${id.replaceAll('INV-', '')}';
  }
}

class KatalogPage extends StatefulWidget {
  const KatalogPage({
    super.key,
    this.user,
    this.onLogout,
    this.katalogService,
    this.authService,
  });

  final Map<String, dynamic>? user;
  final VoidCallback? onLogout;
  final KatalogService? katalogService;
  final AuthService? authService;

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  int _currentTabIndex = 0;
  int? _selectedKategoriId;
  String _searchQuery = '';
  String _statusFilter = 'Semua'; // 'Semua', 'Tersedia', 'Sedang Dipinjam'

  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  late final KatalogService _katalogService;
  bool _isLoading = true;
  bool _isLoadingAlat = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _kategoriList = [];
  List<AlatItem> _alatList = [];
  List<AlatItem> _allAlatList = [];
  int _unreadNotifCount = 0;

  Future<void> _fetchUnreadNotif() async {
    try {
      final res = await _katalogService.getNotifikasi();
      if (!mounted) return;
      final unread = res['unread_count'] as int? ?? 0;
      setState(() => _unreadNotifCount = unread);
    } catch (_) {
      // Abaikan error ringan badge notifikasi
    }
  }

  @override
  void initState() {
    super.initState();
    _katalogService = widget.katalogService ?? KatalogService();
    _fetchData();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final hasFilter =
          _selectedKategoriId != null || _searchQuery.isNotEmpty;
      final futures = <Future<dynamic>>[
        _katalogService.getKategori(),
        _katalogService.getAlat(
          q: _searchQuery.isNotEmpty ? _searchQuery : null,
          kategoriId: _selectedKategoriId,
        ),
        if (hasFilter) _katalogService.getAlat(),
      ];
      final results = await Future.wait(futures);
      if (!mounted) return;
      final kategoriData = results[0] as List<Map<String, dynamic>>;
      final filteredAlat = (results[1] as List<Map<String, dynamic>>)
          .map((e) => AlatItem.fromApi(e))
          .toList();
      final allAlat = hasFilter
          ? (results[2] as List<Map<String, dynamic>>)
              .map((e) => AlatItem.fromApi(e))
              .toList()
          : filteredAlat;
      setState(() {
        _kategoriList = kategoriData;
        _alatList = filteredAlat;
        _allAlatList = allAlat;
        _isLoading = false;
      });
      _fetchUnreadNotif();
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

  Future<void> _fetchAlat() async {
    setState(() {
      _isLoadingAlat = true;
      _errorMessage = null;
    });

    try {
      final list = await _katalogService.getAlat(
        q: _searchQuery.isNotEmpty ? _searchQuery : null,
        kategoriId: _selectedKategoriId,
      );
      if (!mounted) return;
      final mapped = list.map((e) => AlatItem.fromApi(e)).toList();
      setState(() {
        _alatList = mapped;
        if (_selectedKategoriId == null && _searchQuery.isEmpty) {
          _allAlatList = mapped;
        }
        _isLoadingAlat = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.message.contains('Sesi telah berakhir')) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoadingAlat = false;
      });
    }
  }

  void _onSearchChanged(String val) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final trimmed = val.trim();
      if (_searchQuery != trimmed) {
        setState(() {
          _searchQuery = trimmed;
        });
        _fetchAlat();
      }
    });
  }

  List<AlatItem> get _filteredAlatList {
    return _alatList.where((alat) {
      // Filter ketersediaan
      if (_statusFilter == 'Tersedia' && !alat.isAvailable) {
        return false;
      }
      if (_statusFilter == 'Sedang Dipinjam' && alat.isAvailable) {
        return false;
      }
      return true;
    }).toList();
  }

  void _showDetailDialog(AlatItem alat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailAlatPage(
          alat: alat,
          alatId: int.tryParse(alat.id),
          katalogService: _katalogService,
        ),
      ),
    ).then((_) => _fetchUnreadNotif());
  }

  void _showPinjamDialog(AlatItem alat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FormPengajuanPinjamPage(
          alatId: int.tryParse(alat.id) ?? 0,
          namaAlat: alat.displayName,
          namaUkm: alat.ukm,
          biayaSewa: alat.rentalFee,
          biayaSatuan: alat.biayaPinjam,
          fotoUrl: alat.imageUrl,
          fallbackIcon: alat.fallbackIcon,
          katalogService: _katalogService,
        ),
      ),
    ).then((_) => _fetchUnreadNotif());
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Pencarian',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111C2D),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Status Ketersediaan',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF424752),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children:
                        ['Semua', 'Tersedia', 'Sedang Dipinjam'].map((status) {
                      final isSelected = _statusFilter == status;
                      return ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        selectedColor: const Color(0xFF004D99),
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF424752),
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _statusFilter = status);
                            setModalState(() {});
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF004D99),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Terapkan Filter',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      body: SafeArea(
        child: Column(
          children: [
            // Header Top Bar
            _buildTopBar(),

            // Body content
            Expanded(
              child: _currentTabIndex == 0
                  ? _buildKatalogTab()
                  : _currentTabIndex == 1
                      ? RiwayatPage(
                          isEmbedded: true,
                          katalogService: _katalogService,
                        )
                      : _currentTabIndex == 2
                          ? NotifikasiPage(
                              isEmbedded: true,
                              katalogService: _katalogService,
                              onUnreadChanged: (count) {
                                if (mounted) {
                                  setState(() => _unreadNotifCount = count);
                                }
                              },
                              onOpenRiwayat: () {
                                if (mounted) {
                                  setState(() => _currentTabIndex = 1);
                                }
                              },
                            )
                          : _buildPlaceholderTab(),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  /// Top Bar sesuai rancangan Figma
  Widget _buildTopBar() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF9F9FF),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, 1),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Logo INVENTA
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF004D99), Color(0xFF07549F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F004D99),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.inventory_2_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),

          // Nama aplikasi & Status beranda
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'INVENTA POLINES',
                  style: TextStyle(
                    color: Color(0xFF004D99),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  _currentTabIndex == 1
                      ? 'Riwayat Peminjaman'
                      : _currentTabIndex == 2
                          ? 'Notifikasi'
                          : 'Beranda',
                  style: const TextStyle(
                    color: Color(0xFF111C2D),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),

          // Tombol Notifikasi / Aksi Header
          InkWell(
            onTap: () => setState(() => _currentTabIndex = 2),
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF424752),
                    size: 22,
                  ),
                ),
                if (_unreadNotifCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFFBA1A1A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(minWidth: 18),
                      child: Text(
                        _unreadNotifCount > 99
                            ? '99+'
                            : '$_unreadNotifCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openQrScanner() async {
    final scannedRaw = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const ScanQrAlatPage(),
      ),
    );

    if (scannedRaw == null || scannedRaw.trim().isEmpty || !mounted) return;
    final code = scannedRaw.trim();

    AlatItem? findMatch(List<AlatItem> source) {
      final upper = code.toUpperCase();
      final digitsOnly = code.replaceAll(RegExp(r'[^0-9]'), '');
      final numericId =
          digitsOnly.isNotEmpty ? int.tryParse(digitsOnly)?.toString() : null;

      for (final item in source) {
        final itemAsset = item.assetId.trim().toUpperCase();
        final itemId = item.id.trim().toUpperCase();
        if (itemAsset == upper ||
            itemId == upper ||
            '#$itemId' == upper ||
            (numericId != null && item.id.trim() == numericId) ||
            (itemAsset.isNotEmpty && upper.contains(itemAsset))) {
          return item;
        }
      }
      return null;
    }

    var matched = findMatch(_allAlatList);

    if (matched == null) {
      try {
        final freshRaw = await _katalogService.getAlat();
        final freshList = freshRaw.map(AlatItem.fromApi).toList();
        if (mounted) {
          setState(() => _allAlatList = freshList);
        }
        matched = findMatch(freshList);
      } catch (_) {}
    }

    if (!mounted) return;

    if (matched != null) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailAlatPage(alat: matched!),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Alat dengan kode QR "$code" tidak ditemukan di katalog.'),
          backgroundColor: const Color(0xFFBA1A1A),
        ),
      );
    }
  }

  Widget _buildScanQrBanner() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _openQrScanner,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF00288E), Color(0xFF0D5BB5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2600288E),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: const Icon(
                    Icons.qr_code_scanner_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Scan QR Alat',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Scan QR untuk meminjam dengan cepat jika sudah sampai di lokasi UKM.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Scan',
                        style: TextStyle(
                          color: Color(0xFF00288E),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 11,
                        color: Color(0xFF00288E),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tampilan Tab Katalog (Beranda)
  Widget _buildKatalogTab() {
    final filtered = _filteredAlatList;

    return RefreshIndicator(
      onRefresh: () async {
        await _fetchData();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),

                // Search Bar & Tombol Filter
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      // Search Field
                      Expanded(
                        child: Container(
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x06000000),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF111C2D),
                            ),
                            decoration: InputDecoration(
                              hintText: 'Cari kamera, tripod, sound, sensor...',
                              hintStyle: const TextStyle(
                                color: Color(0xFF727783),
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: Color(0xFF727783),
                                size: 20,
                              ),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                        color: Color(0xFF727783),
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        _debounceTimer?.cancel();
                                        setState(() => _searchQuery = '');
                                        _fetchAlat();
                                      },
                                    )
                                  : null,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              border: InputBorder.none,
                            ),
                            onChanged: _onSearchChanged,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Tombol Filter
                      InkWell(
                        onTap: _showFilterDialog,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _statusFilter != 'Semua'
                                ? const Color(0xFF004D99)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _statusFilter != 'Semua'
                                  ? const Color(0xFF004D99)
                                  : const Color(0xFFE2E8F0),
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x06000000),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            color: _statusFilter != 'Semua'
                                ? Colors.white
                                : const Color(0xFF004D99),
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Kartu Aksi Cepat Scan QR Alat di Lokasi UKM
                _buildScanQrBanner(),

                const SizedBox(height: 14),

                // Category Chips (Horizontal Scroll)
                _buildCategoryChips(),

                const SizedBox(height: 18),

                // Section Header: Alat Populer & Siap Pakai
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 4,
                              height: 16,
                              decoration: BoxDecoration(
                                color: const Color(0xFF004D99),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Flexible(
                              child: Text(
                                'Alat Populer & Siap Pakai',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(0xFF111C2D),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          setState(() {
                            _selectedKategoriId = null;
                            _statusFilter = 'Semua';
                            _searchQuery = '';
                            _searchController.clear();
                          });
                          _fetchAlat();
                        },
                        child: const Row(
                          children: [
                            Text(
                              'Lihat Semua',
                              style: TextStyle(
                                color: Color(0xFF004D99),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: Color(0xFF004D99),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Daftar Alat (Cards / Loading / Error / Empty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildAlatSection(filtered),
                ),

                const SizedBox(height: 18),

                // Card Alur Peminjaman (Sesuai Figma)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildAlurPeminjamanCard(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Section container untuk daftar alat dengan penanganan state Loading, Error, dan Kosong
  Widget _buildAlatSection(List<AlatItem> filtered) {
    if (_isLoading || _isLoadingAlat) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF004D99),
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState(_errorMessage!);
    }

    if (filtered.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: filtered.map((alat) => _buildAlatCard(alat)).toList(),
    );
  }

  /// Tampilan Error State dengan tombol Coba Lagi
  Widget _buildErrorState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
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
            onPressed: () {
              if (_kategoriList.isEmpty) {
                _fetchData();
              } else {
                _fetchAlat();
              }
            },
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

  /// Horizontal category chips dari API backend
  Widget _buildCategoryChips() {
    final List<Map<String, dynamic>> chips = [
      {'id': null, 'nama': 'Semua'},
      ..._kategoriList.map((k) => {
            'id': k['id'] is int ? k['id'] : int.tryParse(k['id']?.toString() ?? ''),
            'nama': (k['nama_kategori'] ?? k['nama'] ?? k['kategori'] ?? 'Kategori').toString(),
          }),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: chips.map((cat) {
          final catId = cat['id'] as int?;
          final catName = cat['nama'] as String;
          final isSelected = _selectedKategoriId == catId;

          final countSource = _allAlatList.isNotEmpty ? _allAlatList : _alatList;
          int count;
          if (catId == null) {
            count = countSource.length;
          } else {
            count = countSource.where((a) {
              if (a.kategoriId != null) {
                return a.kategoriId == catId;
              }
              final aCat = a.category.toLowerCase();
              return aCat == catName.toLowerCase() ||
                  a.tag.toLowerCase() == catName.toLowerCase();
            }).length;
          }

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () {
                if (_selectedKategoriId == catId) return;
                setState(() {
                  _selectedKategoriId = catId;
                });
                _fetchAlat();
              },
              borderRadius: BorderRadius.circular(9999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9999),
                  color: isSelected
                      ? const Color(0xFF004D99)
                      : const Color(0xFFE7EEFF),
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: Color(0x1F004D99),
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      catName,
                      style: TextStyle(
                        color:
                            isSelected ? Colors.white : const Color(0xFF424752),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9999),
                        color: isSelected
                            ? const Color(0x40FFFFFF)
                            : const Color(0xFFD0DCFB),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1,
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF004D99),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Card untuk setiap alat UKM
  Widget _buildAlatCard(AlatItem alat) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0F1F7)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Gambar / Thumbnail dengan Tag Overlay
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 90,
                  height: 90,
                  color: const Color(0xFFF0F2FF),
                  child: Stack(
                    children: [
                      // Image atau Fallback
                      Positioned.fill(
                        child: alat.imageUrl != null
                            ? Image.network(
                                alat.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: const Color(0xFFE7EEFF),
                                    child: Icon(
                                      alat.fallbackIcon,
                                      size: 38,
                                      color: const Color(0xFF004D99),
                                    ),
                                  );
                                },
                              )
                            : Container(
                                color: const Color(0xFFE7EEFF),
                                child: Icon(
                                  alat.fallbackIcon,
                                  size: 38,
                                  color: const Color(0xFF004D99),
                                ),
                              ),
                      ),

                      // Overlay Tag di pojok bawah
                      Positioned(
                        left: 4,
                        bottom: 4,
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xD0111C2D),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          child: Text(
                            alat.tag,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Detail Informasi Alat
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge UKM & Status Ketersediaan
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Badge UKM
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFD6E3FF),
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          child: Text(
                            alat.ukm,
                            style: const TextStyle(
                              color: Color(0xFF00468C),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),

                        // Status dot & text
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: alat.isAvailable
                                    ? const Color(0xFF00875A)
                                    : const Color(0xFFDE350B),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              alat.isAvailable ? 'Tersedia' : 'Tidak Tersedia',
                              style: TextStyle(
                                color: alat.isAvailable
                                    ? const Color(0xFF00875A)
                                    : const Color(0xFFDE350B),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Nama Alat
                    Text(
                      alat.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF111C2D),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Lokasi / Sub-info
                    Text(
                      alat.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF727783),
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 5),

                    // Harga Sewa Barang
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: alat.biayaPinjam > 0
                            ? const Color(0xFFECFDF5)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        alat.biayaPinjam > 0
                            ? 'Sewa: ${alat.rentalFee}'
                            : 'Sewa: Gratis (Rp 0)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: alat.biayaPinjam > 0
                              ? const Color(0xFF006C49)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Tombol Aksi: Detail Spesifikasi & Ajukan Pinjam
          Row(
            children: [
              // Tombol Detail Spesifikasi
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton.icon(
                    onPressed: () => _showDetailDialog(alat),
                    icon: const Icon(
                      Icons.info_outline_rounded,
                      size: 15,
                    ),
                    label: const Text(
                      'Detail Spesifikasi',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF004D99),
                      backgroundColor: const Color(0xFFE7EEFF),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Tombol Ajukan Pinjam
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (alat.isAvailable) {
                        _showPinjamDialog(alat);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${alat.name} sedang dipinjam. Silakan periksa alat lainnya.',
                            ),
                            backgroundColor: InventaColors.error,
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      alat.isAvailable
                          ? Icons.calendar_month_outlined
                          : Icons.lock_clock_rounded,
                      size: 15,
                    ),
                    label: Text(
                      alat.isAvailable ? 'Ajukan Pinjam' : 'Sedang Dipinjam',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: alat.isAvailable
                          ? const Color(0xFFE65100)
                          : const Color(0xFF9E9E9E),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Empty state jika pencarian tidak menemukan hasil
  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48,
            color: Color(0xFF727783),
          ),
          const SizedBox(height: 12),
          const Text(
            'Alat tidak ditemukan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111C2D),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Coba ubah kata kunci pencarian atau ganti filter kategori.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF727783),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              setState(() {
                _searchController.clear();
                _searchQuery = '';
                _selectedKategoriId = null;
                _statusFilter = 'Semua';
              });
              _fetchAlat();
            },
            child: const Text('Reset Semua Filter'),
          ),
        ],
      ),
    );
  }

  /// Card Alur Peminjaman (1 - 2 - 3)
  Widget _buildAlurPeminjamanCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE7EEFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD4E2FC)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.alt_route_rounded,
                color: Color(0xFF004D99),
                size: 18,
              ),
              SizedBox(width: 6),
              Text(
                'Alur Peminjaman',
                style: TextStyle(
                  color: Color(0xFF111C2D),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildStepItem(
                stepNumber: '1',
                stepBgColor: const Color(0xFFD6E3FF),
                stepTextColor: const Color(0xFF004D99),
                title: 'Pilih Alat &\nTanggal',
                desc: 'Tentukan durasi\nmaks 3 hari',
              ),
              const SizedBox(width: 8),
              _buildStepItem(
                stepNumber: '2',
                stepBgColor: const Color(0xFFD9E2FF),
                stepTextColor: const Color(0xFF2B5BB5),
                title: 'Validasi\nPengurus',
                desc: 'Approval via\nsistem cepat',
              ),
              const SizedBox(width: 8),
              _buildStepItem(
                stepNumber: '3',
                stepBgColor: const Color(0xFF6FFBBE),
                stepTextColor: const Color(0xFF002113),
                title: 'Ambil & Scan\nKTM',
                desc: 'Di Sekretariat\nUKM terkait',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepItem({
    required String stepNumber,
    required Color stepBgColor,
    required Color stepTextColor,
    required String title,
    required String desc,
  }) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 4,
              offset: Offset(0, 1),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        child: Column(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: stepBgColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                stepNumber,
                style: TextStyle(
                  color: stepTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF111C2D),
                fontSize: 11,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF424752),
                fontSize: 9.5,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Placeholder untuk Tab Riwayat, Notifikasi, dan Profil
  Widget _buildPlaceholderTab() {
    final titles = [
      '',
      'Riwayat Peminjaman',
      'Notifikasi Akun',
      'Profil Mahasiswa'
    ];
    final title = titles[_currentTabIndex];

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _currentTabIndex == 1
                  ? Icons.receipt_long_rounded
                  : _currentTabIndex == 2
                      ? Icons.notifications_active_rounded
                      : Icons.person_rounded,
              size: 56,
              color: const Color(0xFF004D99),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111C2D),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Fitur ini sedang dalam tahap pengembangan dan akan segera aktif terintegrasi dengan modul peminjaman.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF727783),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF004D99),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: () => setState(() => _currentTabIndex = 0),
              child: const Text('Kembali ke Katalog'),
            ),
          ],
        ),
      ),
    );
  }

  /// Bottom Navigation Bar (Beranda, Riwayat, Notifikasi, Profil)
  Widget _buildBottomNavigation() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF9F9FF),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, -1),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: _currentTabIndex,
        height: 62,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFFD6E3FF),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) async {
          if (index == 3) {
            final selectedTab = await Navigator.push<int>(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilPage(
                  user: widget.user,
                  onLogout: widget.onLogout,
                  authService: widget.authService,
                ),
              ),
            );
            if (selectedTab != null && selectedTab != 3 && mounted) {
              setState(() => _currentTabIndex = selectedTab);
            }
          } else {
            setState(() => _currentTabIndex = index);
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF004D99)),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon:
                Icon(Icons.receipt_long_rounded, color: Color(0xFF004D99)),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: _unreadNotifCount > 0
                ? Badge.count(
                    count: _unreadNotifCount,
                    child: const Icon(Icons.notifications_none_rounded),
                  )
                : const Icon(Icons.notifications_none_rounded),
            selectedIcon: _unreadNotifCount > 0
                ? Badge.count(
                    count: _unreadNotifCount,
                    child: const Icon(Icons.notifications_rounded,
                        color: Color(0xFF004D99)),
                  )
                : const Icon(Icons.notifications_rounded,
                    color: Color(0xFF004D99)),
            label: 'Notifikasi',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: Color(0xFF004D99)),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Sheet Modal untuk Form Pengajuan Peminjaman
class _AjukanPinjamSheet extends StatefulWidget {
  const _AjukanPinjamSheet({required this.alat});

  final AlatItem alat;

  @override
  State<_AjukanPinjamSheet> createState() => _AjukanPinjamSheetState();
}

class _AjukanPinjamSheetState extends State<_AjukanPinjamSheet> {
  DateTime _startDate = DateTime.now();
  int _durationDays = 1;
  final TextEditingController _keperluanController = TextEditingController();
  bool _agreedToTerms = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _keperluanController.dispose();
    super.dispose();
  }

  DateTime get _endDate => _startDate.add(Duration(days: _durationDays));

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  void _submit() async {
    if (_keperluanController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap cantumkan alasan atau kegiatan peminjaman.'),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Anda harus menyetujui ketentuan peminjaman alat.'),
          backgroundColor: InventaColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    await Future.delayed(const Duration(milliseconds: 700));

    if (!mounted) return;
    Navigator.pop(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Color(0xFF00875A)),
            SizedBox(width: 8),
            Text('Pengajuan Terkirim'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengajuan peminjaman untuk ${widget.alat.name} berhasil diajukan.',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Periode: ${_formatDate(_startDate)} s/d ${_formatDate(_endDate)} ($_durationDays Hari)',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Silakan pantau status persetujuan pengurus di tab Riwayat.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF424752)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF004D99),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Form Pengajuan Peminjaman',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111C2D),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Alat: ${widget.alat.name} (${widget.alat.ukm})',
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF004D99),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Divider(height: 24),

              // Pilihan Tanggal Mulai Pinjam
              const Text(
                'Tanggal Mulai Peminjaman',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111C2D),
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(10),
                    color: const Color(0xFFF8F9FD),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDate(_startDate),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: Color(0xFF004D99),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Durasi Peminjaman (Maks 3 hari)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Durasi Pinjam (Maks 3 Hari)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111C2D),
                    ),
                  ),
                  Text(
                    'Hingga ${_formatDate(_endDate)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF004D99),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [1, 2, 3].map((days) {
                  final isSelected = _durationDays == days;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: days < 3 ? 8 : 0),
                      child: ChoiceChip(
                        label: Center(child: Text('$days Hari')),
                        selected: isSelected,
                        selectedColor: const Color(0xFF004D99),
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF424752),
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _durationDays = days);
                          }
                        },
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Keperluan / Alasan
              const Text(
                'Keperluan / Nama Kegiatan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111C2D),
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _keperluanController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Contoh: Liputan Dies Natalis Polines...',
                  hintStyle:
                      const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  filled: true,
                  fillColor: const Color(0xFFF8F9FD),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Checkbox Persetujuan
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _agreedToTerms,
                      activeColor: const Color(0xFF004D99),
                      onChanged: (val) =>
                          setState(() => _agreedToTerms = val ?? false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Saya bersedia menjaga keutuhan alat dan mematuhi ketentuan pengembalian tepat waktu.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF424752)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Tombol Submit
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE65100),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Kirim Pengajuan Peminjaman',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
