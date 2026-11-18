import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventa_flutter/screens/register_page.dart';
import 'package:inventa_flutter/services/auth_service.dart';

void main() {
  testWidgets('RegisterPage menampilkan field Unggah KTM dan validasi wajib',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          onOtpSent: (_) {},
          onTermsTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Pastikan label dan area kosong Unggah KTM tampil
    expect(find.text('Unggah KTM'), findsOneWidget);
    expect(find.text('Ketuk untuk memilih foto KTM'), findsOneWidget);
    expect(
      find.text('Format JPG/PNG, maks. 2 MB. Pastikan NIM dan foto terlihat jelas.'),
      findsOneWidget,
    );

    // Ketuk tombol Kirim Kode OTP tanpa upload KTM
    final submitBtn = find.text('Kirim Kode OTP');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Verifikasi pesan error KTM wajib diunggah
    expect(find.text('KTM wajib diunggah.'), findsOneWidget);
  });

  testWidgets(
      'RegisterPage menampilkan dropdown Program Studi & Jurusan, pencarian modal, dan validasi wajib',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    const dummyProdi = [
      ProdiItem(id: 1, nama: 'D3 Konstruksi Gedung'),
      ProdiItem(id: 8, nama: 'D3 Teknik Informatika'),
      ProdiItem(id: 7, nama: 'D3 Teknik Telekomunikasi'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          initialProdiList: dummyProdi,
          onOtpSent: (_) {},
          onTermsTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Field Program Studi & Jurusan hadir dengan placeholder dropdown
    expect(find.text('Program Studi & Jurusan'), findsOneWidget);
    expect(find.text('Pilih Program Studi'), findsOneWidget);

    // Ketuk kirim tanpa memilih prodi
    final submitBtn = find.text('Kirim Kode OTP');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Program studi wajib dipilih.'), findsOneWidget);

    // Buka bottom sheet / dropdown prodi picker
    final pickerTrigger = find.text('Pilih Program Studi');
    await tester.ensureVisible(pickerTrigger);
    await tester.tap(pickerTrigger);
    await tester.pumpAndSettle();

    // Verifikasi modal terbuka dengan search field
    expect(find.text('Cari program studi...'), findsOneWidget);
    expect(find.text('D3 Konstruksi Gedung'), findsOneWidget);
    expect(find.text('D3 Teknik Informatika'), findsOneWidget);
    expect(find.text('D3 Teknik Telekomunikasi'), findsOneWidget);

    // Cari dengan keyword 'Informatika'
    await tester.enterText(find.byType(TextField).last, 'Informatika');
    await tester.pumpAndSettle();

    expect(find.text('D3 Teknik Informatika'), findsOneWidget);
    expect(find.text('D3 Konstruksi Gedung'), findsNothing);

    // Pilih 'D3 Teknik Informatika'
    await tester.tap(find.text('D3 Teknik Informatika'));
    await tester.pumpAndSettle();

    // Modal tertutup dan nilai terpilih ditampilkan di form
    expect(find.text('D3 Teknik Informatika'), findsOneWidget);

    // Validasi ulang dengan menekan tombol kirim
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Error program studi wajib dipilih sudah hilang
    expect(find.text('Program studi wajib dipilih.'), findsNothing);
  });

  testWidgets(
      'RegisterPage memvalidasi Email Mahasiswa Polines wajib berakhiran @mhs.polines.ac.id',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: RegisterPage(
          onOtpSent: (_) {},
          onTermsTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Hint text email mahasiswa polines
    final emailField = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.hintText == 'nama@mhs.polines.ac.id');
    expect(emailField, findsOneWidget);

    final submitBtn = find.text('Kirim Kode OTP');

    // Masukkan email @polines.ac.id (lama, tanpa mhs)
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'haqqqiyyyy@polines.ac.id');
    await tester.pumpAndSettle();

    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(
      find.text('Gunakan email mahasiswa @mhs.polines.ac.id.'),
      findsOneWidget,
    );

    // Masukkan email valid @mhs.polines.ac.id (campuran huruf besar/kecil)
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'HaqqqiYyyy@MHS.POLINES.AC.ID');
    await tester.pumpAndSettle();

    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(
      find.text('Gunakan email mahasiswa @mhs.polines.ac.id.'),
      findsNothing,
    );
  });
}
