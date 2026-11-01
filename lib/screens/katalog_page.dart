import 'package:flutter/material.dart';

import '../widgets/inventa_widgets.dart';
import 'detail_alat_page.dart';
import 'form_pengajuan_pinjam_page.dart';
import 'profil_page.dart';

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
  final bool isAvailable;
  final String? imageUrl;
  final List<String> galleryImages;
  final IconData fallbackIcon;
  final String description;
  final String rentalFee;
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
    required this.isAvailable,
    this.imageUrl,
    this.galleryImages = const [],
    required this.fallbackIcon,
    required this.description,
    this.rentalFee = 'Rp 0',
    this.packageItems = const [],
    required this.specifications,
    this.location = 'Gedung PKM Polines Lt. 2',
    this.maxLoanDays = 3,
    this.operationalHours = '09.00 - 16.00 WIB',
  });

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
  });

  final Map<String, dynamic>? user;
  final VoidCallback? onLogout;

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  int _currentTabIndex = 0;
  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  String _statusFilter = 'Semua'; // 'Semua', 'Tersedia', 'Sedang Dipinjam'

  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = const [
    'Semua',
    'UKM Fotografi',
    'UKM Robotika',
    'UKM Musik',
    'UKM Olahraga',
  ];

  final List<AlatItem> _allAlatList = const [
    AlatItem(
      id: 'INV-FT-001',
      assetId: '#CAM-03',
      name: 'Sony Alpha A7 III',
      fullName: 'Sony Alpha A7 III Full-Frame Mirrorless',
      ukm: 'UKM FOTOGRAFI',
      category: 'UKM Fotografi',
      tag: '4K 60FPS',
      isAvailable: true,
      imageUrl:
          'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/giezurw4_expires_30_days.png',
      galleryImages: [
        'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/giezurw4_expires_30_days.png',
        'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1512790182412-b19e6d62bc39?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.camera_alt_rounded,
      description:
          'Perangkat dokumentasi tingkat lanjut untuk keperluan liputan acara, riset, atau kompetisi kreatif mahasiswa.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Bodi Kamera A7 III',
        'Lensa FE 24–70mm GM',
        '2x Baterai NP-FZ100',
        'Dual Battery Charger',
        'SD Card 64GB SanDisk',
        'Tutup Lensa & Sensor',
        'Strap & Tas Khusus Polines',
      ],
      specifications:
          '• Sensor Full-Frame 24.2 MP BSI CMOS\n• Video 4K HDR 60fps & S-Log3\n• 5-Axis In-Body Image Stabilization\n• Termasuk 2x Baterai NP-FZ100 & Charger\n• SD Card Sandisk Extreme Pro 128GB',
      location: 'Gedung PKM Polines Lt. 2',
      maxLoanDays: 3,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-FT-005',
      assetId: '#CAM-01',
      name: 'Sony Alpha A6400 Mirrorless Kit',
      ukm: 'UKM FOTOGRAFI',
      category: 'UKM Fotografi',
      tag: 'AF Real-time',
      isAvailable: true,
      imageUrl:
          'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=500&auto=format&fit=crop&q=80',
      galleryImages: [
        'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1512790182412-b19e6d62bc39?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1495707902641-75cac588d2e9?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.camera_alt_rounded,
      description:
          'Kamera mirrorless APS-C dengan autofokus kilat real-time eye AF, ideal untuk liputan cepat dan wawancara lapangan.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Bodi Kamera Sony A6400',
        'Lensa Kit 16-50mm f/3.5-5.6 OSS',
        '2x Baterai NP-FW50',
        'External Charger',
        'SD Card 64GB Extreme',
        'Tutup Lensa & Body Cap',
        'Strap & Pouch Kamera',
      ],
      specifications:
          '• Sensor APS-C 24.2 MP Exmor CMOS\n• 425 Phase Detection AF Points\n• Layar Sentuh Tilt 180° untuk Selfie/Vlog\n• Perekaman 4K tanpa batasan 30 menit',
      location: 'Gedung PKM Polines Lt. 2',
      maxLoanDays: 3,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-FT-002',
      assetId: '#TRP-01',
      name: 'Tripod Video Manfrotto 500AH',
      ukm: 'UKM FOTOGRAFI',
      category: 'UKM Fotografi',
      tag: 'Max 8KG',
      isAvailable: true,
      imageUrl:
          'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/qcxg383c_expires_30_days.png',
      galleryImages: [
        'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/qcxg383c_expires_30_days.png',
        'https://images.unsplash.com/photo-1517524008697-84bbe3c3fd98?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1583863788434-e58a36330cf0?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1526170375885-4d8ecf77b99f?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.videocam_rounded,
      description:
          'Tripod video profesional dengan fluid drag head untuk pergerakan panning dan tilting yang halus tanpa getaran.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Tripod Kaki 3 Aluminium Manfrotto',
        'Fluid Drag Head 500AH',
        'Quick Release Plate 501PL',
        'Pan Bar Handle Ergonomis',
        'Padded Carrying Bag Manfrotto',
        'Kunci L & Baut Cadangan',
      ],
      specifications:
          '• Beban maksimal: 8 KG\n• Fluid Drag Head 500AH dengan Quick Release Plate\n• Tinggi Maksimal: 154 cm (3 seksi kaki)\n• Bahan Aluminium Alloy kokoh\n• Termasuk Padded Carrying Bag',
      location: 'Gedung PKM Polines Lt. 2',
      maxLoanDays: 3,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-FT-003',
      assetId: '#LGT-02',
      name: 'Lighting Softbox Godox 70x100',
      ukm: 'UKM FOTOGRAFI',
      category: 'UKM Fotografi',
      tag: 'SEDANG DIPINJAM',
      isAvailable: false,
      imageUrl: null,
      galleryImages: [
        'https://images.unsplash.com/photo-1517524008697-84bbe3c3fd98?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1507676184212-d03ab07a01bf?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1492691527719-9d1e07e534b4?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1471341971476-ae15ff5dd4ea?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.wb_incandescent_rounded,
      description:
          'Set pencahayaan studio continuous light lengkap dengan softbox diffuser ganda untuk podcast, wawancara, dan foto produk.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Lampu LED Studio Godox 150W',
        'Softbox Bowens Mount 70x100 cm',
        'Inner & Outer Diffuser Cloth',
        'Light Stand Aluminium 2m',
        'Kabel Daya AC 5 Meter',
        'Wireless Remote Controller',
        'Tas Jinjing Kit Studio',
      ],
      specifications:
          '• Ukuran Softbox: 70 x 100 cm\n• Standard Bowens Mount\n• Light Stand aluminium tinggi max 2 meter\n• Lampu LED 150W 5600K Daylight\n• Remote Control & Diffuser Cloth',
      location: 'Gedung PKM Polines Lt. 2',
      maxLoanDays: 2,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-RB-001',
      assetId: '#ROB-01',
      name: 'Arduino Mega 2560 + Complete Sensor Pack',
      ukm: 'UKM ROBOTIKA',
      category: 'UKM Robotika',
      tag: '37 Sensor',
      isAvailable: true,
      imageUrl:
          'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/v0xxic3q_expires_30_days.png',
      galleryImages: [
        'https://storage.googleapis.com/tagjs-prod.appspot.com/v1/B6VKep8K0B/v0xxic3q_expires_30_days.png',
        'https://images.unsplash.com/photo-1553406830-ef2513450d76?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.memory_rounded,
      description:
          'Kit mikrokontroler Arduino Mega 2560 rev3 dilengkapi modul lengkap 37 sensor untuk riset automasi, robotika, dan project IoT.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Board Arduino Mega 2560 R3',
        'Kabel USB Tipe A-to-B',
        'Sensor Ultrasonik HC-SR04',
        'Sensor Suhu DHT22 & Suhu IR',
        'Modul Gyro & Akselerometer MPU6050',
        'Set Kabel Jumper (40 Pin M-F/M-M)',
        'Breadboard 830 Titik',
        'Hard Box Akrilik Kompartemen',
      ],
      specifications:
          '• Mikrokontroler: ATmega2560 (16 MHz)\n• 54 Digital I/O Pins & 16 Analog Inputs\n• Kabel USB tipe A-to-B & Jumper wires\n• 37 Sensor (Ultrasonik, Gyroscope, DHT22, IR, Flame, Gas, dll)\n• Box kompartemen akrilik rapi',
      location: 'Lab Riset UKM Robotika, Gedung PKM Lt. 1',
      maxLoanDays: 7,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-FT-004',
      assetId: '#DRN-01',
      name: 'Drone DJI Mini 3 Pro Fly More',
      ukm: 'UKM FOTOGRAFI',
      category: 'UKM Fotografi',
      tag: 'Sub 249g',
      isAvailable: true,
      imageUrl: null,
      galleryImages: [
        'https://images.unsplash.com/photo-1527977966376-1c8408f9f108?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1508614589041-895b88991e3e?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1473968512647-3e447244af8f?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1506947411487-a56738267384?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.flight_takeoff_rounded,
      description:
          'Drone aerial kompak dengan sensor visual tri-directional obstacle sensing dan perekaman vertikal sejati untuk konten media sosial.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Unit Drone DJI Mini 3 Pro',
        'Remote DJI RC (Layar Sentuh HD)',
        '3x Intelligent Flight Battery',
        'Two-Way Charging Hub',
        'Gimbal Protector Cover',
        '3 Pasang Baling-Baling Cadangan',
        'Shoulder Bag DJI Original',
      ],
      specifications:
          '• Bobot < 249 gram (bebas regulasi ketat)\n• Video 4K/60fps HDR & True Vertical Shooting\n• Remote DJI RC dengan layar sentuh bawaan\n• 3x Intelligent Flight Battery (durasi ~34 mnt/baterai)\n• Two-way Charging Hub & Tas bahu',
      location: 'Gedung PKM Polines Lt. 2',
      maxLoanDays: 3,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-RB-002',
      assetId: '#PRN-01',
      name: 'Creality Ender 3 V2 (3D Printer)',
      ukm: 'UKM ROBOTIKA',
      category: 'UKM Robotika',
      tag: 'FDM 0.1mm',
      isAvailable: true,
      imageUrl: null,
      galleryImages: [
        'https://images.unsplash.com/photo-1581092160607-ee22621dd758?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1581092335397-9583fe92d232?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1563770660941-20978e870e26?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1518770660439-4636190af475?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.precision_manufacturing_rounded,
      description:
          'Printer 3D FDM presisi untuk mencetak prototipe mekanik robot, chassis komponen lomba, dan housing elektronik.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Unit Utama 3D Printer Ender 3 V2',
        'Carborundum Glass Heated Bed',
        'Spool Holder Dudukan Filamen',
        'MicroSD 8GB + Adaptor USB',
        'Toolset Lengkap (Tang, Spatula, Kunci L)',
        'Sample Filamen PLA 1.75mm (200g)',
        'Kabel Power EU Standard',
      ],
      specifications:
          '• Volume Cetak: 220 x 220 x 250 mm\n• Silent TMC2208 Stepper Drivers\n• Carborundum Glass Bed (daya rekat optimal)\n• Nozzle 0.4mm, Layer thickness 0.1 - 0.4mm\n• Kompatibel filamen PLA, TPU, PETG',
      location: 'Lab Riset UKM Robotika, Gedung PKM Lt. 1',
      maxLoanDays: 5,
      operationalHours: '09.00 - 16.00 WIB',
    ),
    AlatItem(
      id: 'INV-MS-001',
      assetId: '#AUD-01',
      name: 'Audio Interface Focusrite Scarlett 2i2',
      ukm: 'UKM MUSIK',
      category: 'UKM Musik',
      tag: '24-bit 192kHz',
      isAvailable: true,
      imageUrl: null,
      galleryImages: [
        'https://images.unsplash.com/photo-1598488035139-bdbb2231ce04?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?w=500&auto=format&fit=crop&q=80',
        'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?w=500&auto=format&fit=crop&q=80',
      ],
      fallbackIcon: Icons.album_rounded,
      description:
          'Soundcard recording studio 2 channel berdaya rendah dengan mic preamp legendaris untuk rekaman vokal dan instrumen.',
      rentalFee: 'Rp 0',
      packageItems: [
        'Unit Soundcard Focusrite Scarlett 2i2 Gen 3',
        'Kabel USB-C to USB-A High-Speed',
        'Converter Jack 3.5mm ke 6.35mm Gold',
        'Kabel Mikrofon XLR Balanced 3m',
        'Pouch Busa Pelindung Anti-Benturan',
      ],
      specifications:
          '• 2x Preamp Scarlett Gen 3 dengan mode Air\n• Resolusi konversi 24-bit/192kHz\n• 2x Combo input XLR/Jack 1/4 inch\n• Headphone output independen dengan volume knob\n• Konektivitas USB-C bus-powered',
      location: 'Studio Musik UKM, Gedung PKM Lt. 2',
      maxLoanDays: 3,
      operationalHours: '09.00 - 16.00 WIB',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AlatItem> get _filteredAlatList {
    return _allAlatList.where((alat) {
      // Filter kategori
      if (_selectedCategory != 'Semua' && alat.category != _selectedCategory) {
        return false;
      }
      // Filter ketersediaan
      if (_statusFilter == 'Tersedia' && !alat.isAvailable) {
        return false;
      }
      if (_statusFilter == 'Sedang Dipinjam' && alat.isAvailable) {
        return false;
      }
      // Filter kata kunci pencarian
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchName = alat.name.toLowerCase().contains(query);
        final matchUkm = alat.ukm.toLowerCase().contains(query);
        final matchTag = alat.tag.toLowerCase().contains(query);
        final matchDesc = alat.description.toLowerCase().contains(query);
        if (!matchName && !matchUkm && !matchTag && !matchDesc) {
          return false;
        }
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
          onPinjamTap: () {
            if (alat.isAvailable) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FormPengajuanPinjamPage(
                    namaAlat: alat.displayName,
                    namaUkm: alat.ukm,
                    biayaSewa: alat.rentalFee,
                    fotoUrl: alat.imageUrl,
                    fallbackIcon: alat.fallbackIcon,
                  ),
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${alat.name} sedang tidak tersedia untuk dipinjam saat ini.',
                  ),
                  backgroundColor: InventaColors.error,
                ),
              );
            }
          },
        ),
      ),
    );
  }

  void _showPinjamDialog(AlatItem alat) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FormPengajuanPinjamPage(
          namaAlat: alat.displayName,
          namaUkm: alat.ukm,
          biayaSewa: alat.rentalFee,
          fotoUrl: alat.imageUrl,
          fallbackIcon: alat.fallbackIcon,
        ),
      ),
    );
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
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'INVENTA POLINES',
                  style: TextStyle(
                    color: Color(0xFF004D99),
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  'Beranda',
                  style: TextStyle(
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
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tidak ada pemberitahuan baru.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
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
          ),
        ],
      ),
    );
  }

  /// Tampilan Tab Katalog (Beranda)
  Widget _buildKatalogTab() {
    final filtered = _filteredAlatList;

    return RefreshIndicator(
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 600));
        setState(() {});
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
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 18,
                                        color: Color(0xFF727783),
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 12),
                              border: InputBorder.none,
                            ),
                            onChanged: (val) {
                              setState(() => _searchQuery = val.trim());
                            },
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
                            _selectedCategory = 'Semua';
                            _statusFilter = 'Semua';
                            _searchQuery = '';
                            _searchController.clear();
                          });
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

                // Daftar Alat (Cards)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: filtered.isEmpty
                      ? _buildEmptyState()
                      : Column(
                          children: filtered
                              .map(
                                (alat) => _buildAlatCard(alat),
                              )
                              .toList(),
                        ),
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

  /// Horizontal category chips
  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: _categories.map((category) {
          final isSelected = _selectedCategory == category;
          final count = category == 'Semua'
              ? _allAlatList.length
              : _allAlatList.where((a) => a.category == category).length;

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => setState(() => _selectedCategory = category),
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
                      category,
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
                _selectedCategory = 'Semua';
                _statusFilter = 'Semua';
              });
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
        onDestinationSelected: (index) {
          if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilPage(
                  user: widget.user,
                  onLogout: widget.onLogout,
                ),
              ),
            );
          } else {
            setState(() => _currentTabIndex = index);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: Color(0xFF004D99)),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon:
                Icon(Icons.receipt_long_rounded, color: Color(0xFF004D99)),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none_rounded),
            selectedIcon:
                Icon(Icons.notifications_rounded, color: Color(0xFF004D99)),
            label: 'Notifikasi',
          ),
          NavigationDestination(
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
