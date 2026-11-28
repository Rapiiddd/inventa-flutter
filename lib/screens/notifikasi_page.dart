import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/katalog_service.dart';

class NotifikasiPage extends StatefulWidget {
  const NotifikasiPage({
    super.key,
    this.isEmbedded = true,
    this.katalogService,
    this.onUnreadChanged,
    this.onOpenRiwayat,
  });

  final bool isEmbedded;
  final KatalogService? katalogService;
  final ValueChanged<int>? onUnreadChanged;
  final VoidCallback? onOpenRiwayat;

  @override
  State<NotifikasiPage> createState() => _NotifikasiPageState();
}

class _NotifikasiPageState extends State<NotifikasiPage> {
  late final KatalogService _service;
  late final bool _ownsService;

  bool _isLoading = true;
  bool _isMarkingAll = false;
  String? _errorMessage;
  String _filter = 'all'; // 'all' | 'unread'
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _ownsService = widget.katalogService == null;
    _service = widget.katalogService ?? KatalogService();
    _fetchNotifikasi();
  }

  @override
  void dispose() {
    if (_ownsService) {
      _service.close();
    }
    super.dispose();
  }

  int get _unreadCount =>
      _items.where((item) => item['dibaca'] != true).length;

  List<Map<String, dynamic>> get _filteredItems {
    if (_filter == 'unread') {
      return _items.where((item) => item['dibaca'] != true).toList();
    }
    return _items;
  }

  Future<void> _fetchNotifikasi() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.getNotifikasi();
      if (!mounted) return;
      final list = List<Map<String, dynamic>>.from(result['data'] as List);
      final unread = (result['unread_count'] as int?) ??
          list.where((e) => e['dibaca'] != true).length;

      setState(() {
        _items = list;
        _isLoading = false;
      });
      widget.onUnreadChanged?.call(unread);
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.message.contains('Sesi telah berakhir')) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }
      setState(() {
        _errorMessage = e.toString().replaceFirst('AuthException: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _handleTapItem(Map<String, dynamic> item) async {
    final id = int.tryParse(item['id']?.toString() ?? '') ?? 0;
    final alreadyRead = item['dibaca'] == true;

    if (!alreadyRead && id > 0) {
      setState(() {
        item['dibaca'] = true;
      });
      widget.onUnreadChanged?.call(_unreadCount);
      try {
        final serverUnread = await _service.markNotifikasiRead(id);
        if (mounted) {
          widget.onUnreadChanged?.call(serverUnread);
        }
      } catch (_) {
        // Abaikan error sinkronisasi ringan
      }
    }

    if (item['peminjaman_id'] != null && widget.onOpenRiwayat != null) {
      widget.onOpenRiwayat!();
    }
  }

  Future<void> _handleMarkAllRead() async {
    if (_unreadCount == 0 || _isMarkingAll) return;

    setState(() => _isMarkingAll = true);
    try {
      await _service.markAllNotifikasiRead();
      if (!mounted) return;
      setState(() {
        for (final item in _items) {
          item['dibaca'] = true;
        }
        _isMarkingAll = false;
      });
      widget.onUnreadChanged?.call(0);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Semua notifikasi ditandai sudah dibaca.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isMarkingAll = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal: $e')),
      );
    }
  }

  String _formatWaktu(dynamic raw) {
    if (raw == null) return '';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return raw.toString();

    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';

    const months = [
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
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  _NotifVisual _visualForType(String tipe) {
    switch (tipe) {
      case 'pengajuan_disetujui':
        return const _NotifVisual(
          icon: Icons.check_circle_rounded,
          color: Color(0xFF007A43),
          bgColor: Color(0xFFE6F4ED),
        );
      case 'pengajuan_ditolak':
      case 'pengembalian_ditolak':
        return const _NotifVisual(
          icon: Icons.cancel_rounded,
          color: Color(0xFFBA1A1A),
          bgColor: Color(0xFFFFDAD6),
        );
      case 'barang_diambil':
        return const _NotifVisual(
          icon: Icons.inventory_2_rounded,
          color: Color(0xFF004D99),
          bgColor: Color(0xFFE2E7FF),
        );
      case 'barang_dikembalikan':
        return const _NotifVisual(
          icon: Icons.task_alt_rounded,
          color: Color(0xFF08745A),
          bgColor: Color(0xFFD8F3EA),
        );
      default:
        return const _NotifVisual(
          icon: Icons.notifications_rounded,
          color: Color(0xFF004D99),
          bgColor: Color(0xFFE8F1FC),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = Column(
      children: [
        _buildFilterHeader(),
        Expanded(child: _buildBody()),
      ],
    );

    if (widget.isEmbedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FF),
      appBar: AppBar(
        title: const Text(
          'Notifikasi',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111C2D),
        elevation: 0,
      ),
      body: content,
    );
  }

  Widget _buildFilterHeader() {
    final unread = _unreadCount;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: const BoxDecoration(
        color: Color(0xFFF9F9FF),
      ),
      child: Row(
        children: [
          _buildChip('Semua (${_items.length})', 'all'),
          const SizedBox(width: 8),
          _buildChip('Belum Dibaca ($unread)', 'unread'),
          const Spacer(),
          if (unread > 0)
            TextButton(
              onPressed: _isMarkingAll ? null : _handleMarkAllRead,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _isMarkingAll ? 'Memproses...' : 'Tandai dibaca',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF004D99),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, String value) {
    final active = _filter == value;
    return InkWell(
      onTap: () => setState(() => _filter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF004D99) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? const Color(0xFF004D99) : const Color(0xFFE2E8F0),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF475569),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF004D99)),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 46, color: Color(0xFFBA1A1A)),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: _fetchNotifikasi,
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
        ),
      );
    }

    final list = _filteredItems;
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchNotifikasi,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 90),
            Icon(
              _filter == 'unread'
                  ? Icons.mark_email_read_outlined
                  : Icons.notifications_off_outlined,
              size: 56,
              color: const Color(0xFF94A3B8),
            ),
            const SizedBox(height: 14),
            Text(
              _filter == 'unread'
                  ? 'Semua notifikasi sudah dibaca'
                  : 'Belum ada notifikasi',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111C2D),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pemberitahuan status pengajuan, pengambilan, dan pengembalian alat akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF727783)),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchNotifikasi,
      color: const Color(0xFF004D99),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = list[index];
          final unread = item['dibaca'] != true;
          final visual = _visualForType((item['tipe'] ?? '').toString());
          final judul = (item['judul'] ?? 'Notifikasi').toString();
          final pesan = (item['pesan'] ?? '').toString();
          final waktu = _formatWaktu(item['created_at']);

          return Material(
            color: unread ? const Color(0xFFF0F5FF) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => _handleTapItem(item),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: unread
                        ? const Color(0xFFBDD4FA)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: visual.bgColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(visual.icon, color: visual.color, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  judul,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: unread
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: const Color(0xFF111C2D),
                                  ),
                                ),
                              ),
                              if (unread)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF004D99),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          if (pesan.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              pesan,
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                          if (waktu.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              waktu,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotifVisual {
  const _NotifVisual({
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final Color color;
  final Color bgColor;
}
