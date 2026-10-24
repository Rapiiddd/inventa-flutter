import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventa_flutter/screens/katalog_page.dart';

void main() {
  testWidgets('KatalogPage menampilkan header, search bar, dan daftar alat', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: KatalogPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verifikasi Header & Branding
    expect(find.text('INVENTA POLINES'), findsOneWidget);
    expect(find.text('Beranda'), findsAtLeastNWidgets(1));

    // Verifikasi Search bar dan Chip Kategori
    expect(find.text('Cari kamera, tripod, sound, sensor...'), findsOneWidget);
    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('UKM Fotografi'), findsOneWidget);
    expect(find.text('UKM Robotika'), findsOneWidget);

    // Verifikasi Bagian Alat Populer
    expect(find.text('Alat Populer & Siap Pakai'), findsOneWidget);
    expect(find.text('Sony Alpha A7 III'), findsOneWidget);
    expect(find.text('Tripod Video Manfrotto 500AH'), findsOneWidget);

    // Verifikasi Alur Peminjaman
    expect(find.text('Alur Peminjaman'), findsOneWidget);
  });

  testWidgets('Filter chip UKM menyaring daftar alat', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: KatalogPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Ketuk chip UKM Robotika
    await tester.tap(find.text('UKM Robotika'));
    await tester.pumpAndSettle();

    // Sony Alpha A7 III adalah milik UKM Fotografi, seharusnya tidak muncul saat filter Robotika
    expect(find.text('Sony Alpha A7 III'), findsNothing);
    expect(find.text('Arduino Mega 2560 + Complete Sensor Pack'), findsOneWidget);
  });

  testWidgets('Membuka modal detail spesifikasi saat tombol Detail ditekan', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: KatalogPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Cari tombol 'Detail Spesifikasi' pertama dan ketuk
    final detailButton = find.text('Detail Spesifikasi').first;
    await tester.tap(detailButton);
    await tester.pumpAndSettle();

    // Periksa bahwa halaman Detail Alat terbuka sesuai desain baru
    expect(find.text('Detail Alat'), findsOneWidget);
    expect(find.text('Sony Alpha A7 III Full-Frame Mirrorless'), findsOneWidget);
    expect(find.text('Asset ID: #CAM-03'), findsOneWidget);
    expect(find.text('Isi Barang Yang Dipinjamkan'), findsOneWidget);
    expect(find.text('Bodi Kamera A7 III'), findsOneWidget);
    expect(find.text('Ketentuan Peminjaman'), findsOneWidget);
    expect(find.text('Ajukan Peminjaman'), findsOneWidget);
    expect(find.text('Tanya'), findsOneWidget);

    // Ketuk tombol Tanya untuk membuka dialog bantuan
    await tester.tap(find.text('Tanya'));
    await tester.pumpAndSettle();
    expect(find.text('Pusat Bantuan & Pertanyaan Alat'), findsOneWidget);

    // Tutup dialog tanya
    await tester.tap(find.text('Tutup & Hubungi Sekretariat'));
    await tester.pumpAndSettle();

    // Ketuk tombol Ajukan Peminjaman
    await tester.tap(find.text('Ajukan Peminjaman'));
    await tester.pumpAndSettle();
    expect(find.text('Form Pengajuan Pinjam'), findsOneWidget);
    expect(find.text('Data Pemohon'), findsOneWidget);
    expect(find.text('Jadwal & Rencana Peminjaman'), findsOneWidget);
    expect(find.text('Kirim Pengajuan Peminjaman'), findsOneWidget);
  });
}

