import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Halaman konfirmasi sukses setelah kata sandi berhasil diperbarui.
/// Menampilkan kanvas animasi partikel selebrasi konfeti interaktif,
/// rincian log keamanan sesi akun, serta tombol kembali ke halaman login.
class KataSandiBerhasilPage extends StatefulWidget {
  const KataSandiBerhasilPage({
    super.key,
    this.user,
  });

  final Map<String, dynamic>? user;

  @override
  State<KataSandiBerhasilPage> createState() => _KataSandiBerhasilPageState();
}

class _KataSandiBerhasilPageState extends State<KataSandiBerhasilPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;
  late final String _currentTimeString;

  String get _nama =>
      widget.user?['nama']?.toString() ?? 'Achmad Hanafi Vega S.';
  String get _nim => widget.user?['nim']?.toString() ?? '3.34.21.1.01';
  String get _noHp =>
      widget.user?['no_hp']?.toString() ?? '+62 813-2549-8810';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    _currentTimeString = 'Hari ini, $hour:$minute WIB';

    final random = math.Random();
    _particles = List.generate(45, (index) {
      return _ConfettiParticle(
        x: random.nextDouble(),
        y: random.nextDouble() * -0.5,
        size: 5.0 + random.nextDouble() * 7.0,
        color: _confettiColors[random.nextInt(_confettiColors.length)],
        speed: 0.25 + random.nextDouble() * 0.45,
        rotation: random.nextDouble() * math.pi * 2,
        rotationSpeed: (random.nextDouble() - 0.5) * 3,
        isCircle: random.nextBool(),
      );
    });

    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..forward();
  }

  static const List<Color> _confettiColors = [
    Color(0xFF0D5BB5),
    Color(0xFF08745A),
    Color(0xFFE58A00),
    Color(0xFFEF520A),
    Color(0xFF2563EB),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
  ];

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  String _maskPhoneNumber(String raw) {
    final clean = raw.trim();
    if (clean.length < 8) return clean;
    // Format standar: WhatsApp +62 812-****-8821
    if (clean.startsWith('+62')) {
      final parts = clean.split(' ');
      if (parts.length >= 2) {
        final number = parts[1];
        final segments = number.split('-');
        if (segments.length >= 3) {
          return 'WhatsApp +62 ${segments[0]}-****-${segments[2]}';
        }
      }
      return 'WhatsApp +62 812-****-8821';
    }
    return 'WhatsApp +62 812-****-8821';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),
      body: SafeArea(
        child: Stack(
          children: [
            // Kanvas Partikel Konfeti Selebrasi
            AnimatedBuilder(
              animation: _confettiController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _ConfettiPainter(
                    particles: _particles,
                    progress: _confettiController.value,
                  ),
                  size: Size.infinite,
                );
              },
            ),

            // Konten Utama
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),

                  // Lingkaran Centang Besar & Badge Perisai
                  Center(
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        // Halo Hijau Transparan di Belakang
                        Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF10B981).withValues(alpha: 0.16),
                          ),
                        ),

                        // Lingkaran Hijau Utama
                        Container(
                          width: 82,
                          height: 82,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF08745A),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x3308745A),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 46,
                            color: Colors.white,
                          ),
                        ),

                        // Lencana Perisai Biru di Pojok Kanan Bawah
                        Positioned(
                          right: -2,
                          bottom: 2,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF0D5BB5),
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x220D5BB5),
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.shield_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Chip "KREDENSIAL DIPERBARUI"
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FADF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFA6F4C5),
                          width: 0.8,
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 14,
                            color: Color(0xFF08745A),
                          ),
                          SizedBox(width: 5),
                          Text(
                            'KREDENSIAL DIPERBARUI',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF08745A),
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Judul & Deskripsi
                  const Text(
                    'Kata Sandi Berhasil Direset!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111C2D),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Akun INVENTA Anda kini dapat diakses kembali dengan kata sandi baru. Akses peminjaman alat UKM Polines sudah aktif kembali.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF475569),
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Kartu Rincian Keamanan Akun
                  _buildRincianKeamananCard(),
                  const SizedBox(height: 26),

                  // Tombol Masuk ke Akun Sekarang
                  _buildMasukButton(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRincianKeamananCard() {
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
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: Color(0xFF0D5BB5),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'RINCIAN KEAMANAN AKUN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0D5BB5),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF4FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Log #SEC-4891',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 1. Mahasiswa Terdaftar
          _buildItemTile(
            icon: Icons.badge_outlined,
            iconBg: const Color(0xFFE0EDFF),
            iconColor: const Color(0xFF0D5BB5),
            label: 'Mahasiswa Terdaftar',
            title: _nama,
            subtitle: 'NIM $_nim',
          ),
          const SizedBox(height: 8),

          // 2. Waktu Penyelesaian
          _buildItemTile(
            icon: Icons.access_time_rounded,
            iconBg: const Color(0xFFE0EDFF),
            iconColor: const Color(0xFF0D5BB5),
            label: 'Waktu Penyelesaian',
            title: _currentTimeString,
          ),
          const SizedBox(height: 8),

          // 3. Tindakan Sesi Aktif
          _buildItemTile(
            icon: Icons.phonelink_erase_rounded,
            iconBg: const Color(0xFFD1FADF),
            iconColor: const Color(0xFF08745A),
            label: 'Tindakan Sesi Aktif',
            title: 'Semua perangkat lain telah dikeluarkan',
            titleColor: const Color(0xFF08745A),
            trailing: const Icon(
              Icons.check_rounded,
              size: 16,
              color: Color(0xFF08745A),
            ),
          ),
          const SizedBox(height: 8),

          // 4. Konfirmasi Keamanan
          _buildItemTile(
            icon: Icons.chat_bubble_outline_rounded,
            iconBg: const Color(0xFFE0EDFF),
            iconColor: const Color(0xFF0D5BB5),
            label: 'Konfirmasi Keamanan',
            title: _maskPhoneNumber(_noHp),
          ),
        ],
      ),
    );
  }

  Widget _buildItemTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required String title,
    String? subtitle,
    Color? titleColor,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4FE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor ?? const Color(0xFF111C2D),
                  ),
                ),
                if (subtitle != null) ...[
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildMasukButton(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: const LinearGradient(
          colors: [Color(0xFFE58A00), Color(0xFFEF520A)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33EF520A),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: () {
          Navigator.popUntil(context, (route) => route.isFirst);
        },
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Masuk ke Akun Sekarang',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 6),
            Icon(Icons.arrow_forward_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Model data partikel konfeti
class _ConfettiParticle {
  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    required this.speed,
    required this.rotation,
    required this.rotationSpeed,
    required this.isCircle,
  });

  final double x;
  final double y;
  final double size;
  final Color color;
  final double speed;
  final double rotation;
  final double rotationSpeed;
  final bool isCircle;
}

/// CustomPainter partikel selebrasi konfeti interaktif
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1.0) return; // Berhenti otomatis setelah selesai

    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      final currentY = (p.y + progress * p.speed * 2.2) * size.height;
      final currentX =
          (p.x * size.width) + math.sin(progress * 6 + p.x * 10) * 18;

      if (currentY < 0 || currentY > size.height) continue;

      paint.color = p.color.withValues(alpha: opacity * 0.85);

      canvas.save();
      canvas.translate(currentX, currentY);
      canvas.rotate(p.rotation + progress * p.rotationSpeed * 4);

      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.55,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

