import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventa_flutter/screens/register_page.dart';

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
      'RegisterPage menampilkan field Program Studi & Jurusan sebagai teks dan memvalidasi',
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

    // Field Program Studi & Jurusan hadir dengan hint yang sesuai
    expect(find.text('Program Studi & Jurusan'), findsOneWidget);
    expect(find.text('Contoh: D3 Teknik Informatika - Teknik Elektro'), findsOneWidget);

    // Ketuk kirim tanpa mengisi
    final submitBtn = find.text('Kirim Kode OTP');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Program studi & jurusan wajib diisi.'), findsOneWidget);

    // Masukkan teks valid
    final prodiField = find.byWidgetPredicate((widget) =>
        widget is TextField &&
        widget.decoration?.hintText ==
            'Contoh: D3 Teknik Informatika - Teknik Elektro');
    await tester.ensureVisible(prodiField);
    await tester.enterText(prodiField, 'D3 Teknik Informatika - Teknik Elektro');
    await tester.pumpAndSettle();

    // Pastikan tombol kirim terlihat sebelum ditap
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Pesan error prodi hilang setelah validasi ulang
    expect(find.text('Program studi & jurusan wajib diisi.'), findsNothing);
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
