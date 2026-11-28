import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventa_flutter/screens/profil_page.dart';
import 'package:inventa_flutter/screens/edit_profil_page.dart';
import 'package:inventa_flutter/screens/ganti_kata_sandi_page.dart';
import 'package:inventa_flutter/screens/kata_sandi_berhasil_page.dart';
import 'package:inventa_flutter/services/auth_service.dart';
import 'package:inventa_flutter/services/foto_profil_service.dart';
import 'package:inventa_flutter/services/session_service.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ProfilPage menampilkan data profil, statistik, dan menu akun',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilPage(
          user: {
            'nama': 'Achmad Hanafi Vega S.',
            'nim': '3.34.21.1.01',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profil Mahasiswa'), findsOneWidget);
    expect(find.text('Achmad Hanafi Vega S.'), findsOneWidget);
    expect(find.text('REKAM JEJAK PEMINJAMAN'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Rp 0'), findsOneWidget);
    expect(find.text('Ganti Kata Sandi'), findsOneWidget);
    expect(find.text('Keluar dari Akun'), findsOneWidget);
  });

  testWidgets('Dialog KTM Digital terbuka dan menampilkan opsi upload/ubah foto',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilPage(
          user: {
            'nama': 'Achmad Hanafi Vega S.',
            'nim': '3.34.21.1.01',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Ketuk tombol KTM Digital
    final ktmButton = find.text('KTM Digital');
    expect(ktmButton, findsOneWidget);
    await tester.tap(ktmButton);
    await tester.pumpAndSettle();

    // Verifikasi dialog muncul
    expect(find.text('KTM DIGITAL POLINES'), findsOneWidget);
    expect(find.textContaining('STATUS: MAHASISWA AKTIF'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);
    expect(find.text('Upload Foto'), findsOneWidget);

    // Tutup dialog
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(find.text('KTM DIGITAL POLINES'), findsNothing);
  });

  test('FotoProfilService validasi ukuran dan format berkas', () {
    final validJpgBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
    expect(
      FotoProfilService.validateImage(validJpgBytes, fileName: 'foto.jpg'),
      isTrue,
    );
    expect(
      FotoProfilService.validateImage(validJpgBytes, fileName: 'foto.png'),
      isTrue,
    );

    // Format tidak diizinkan (.pdf)
    expect(
      FotoProfilService.validateImage(validJpgBytes, fileName: 'dokumen.pdf'),
      isFalse,
    );

    // Ukuran melebihi 2MB
    final oversizedBytes = Uint8List(2 * 1024 * 1024 + 1);
    expect(
      FotoProfilService.validateImage(oversizedBytes, fileName: 'besar.jpg'),
      isFalse,
    );
  });

  test('FotoProfilService load, save, dan clear data foto secara lokal', () async {
    final service = FotoProfilService.instance;
    const userId = 'user_test_123';
    final sampleBytes = Uint8List.fromList([1, 2, 3, 4, 5]);

    await service.save(userId, sampleBytes);
    expect(service.fotoNotifier.value, equals(sampleBytes));

    final loaded = await service.load(userId);
    expect(loaded, equals(sampleBytes));

    await service.clear(userId);
    expect(service.fotoNotifier.value, isNull);
  });

  testWidgets('EditProfilPage menampilkan field data akademik dan formulir kontak',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: EditProfilPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.textContaining('Data Akademik'), findsOneWidget);
    expect(find.text('Informasi Kontak & Diri'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
  });

  testWidgets('GantiKataSandiPage menampilkan formulir ubah kata sandi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: GantiKataSandiPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan Kata Sandi'), findsOneWidget);
    expect(find.text('Perbarui Kata Sandi Anda'), findsOneWidget);
    expect(find.text('Ubah Password'), findsOneWidget);
  });

  testWidgets('KataSandiBerhasilPage menampilkan ringkasan keamanan dan konfirmasi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: KataSandiBerhasilPage(),
      ),
    );
    await tester.pump();

    expect(find.text('Kata Sandi Berhasil Direset!'), findsOneWidget);
    expect(find.text('RINCIAN KEAMANAN AKUN'), findsOneWidget);
    expect(find.text('Masuk ke Akun Sekarang'), findsOneWidget);
  });

  testWidgets('ProfilPage membaca data pengguna dari SessionService & SharedPreferences',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await SessionService.instance.saveSession(const AuthSession(
      accessToken: 'test_token',
      user: {
        'nama': 'Siti Rahmawati',
        'nim': '3.34.22.0.05',
        'email': 'siti@mhs.polines.ac.id',
        'no_hp': '+62 812-3456-7890',
      },
    ));
    await SessionService.instance.saveAcademicData(
      userId: 'siti@mhs.polines.ac.id',
      email: 'siti@mhs.polines.ac.id',
      nim: '3.34.22.0.05',
      prodi: 'D3 Teknik Listrik',
      jurusan: 'Teknik Elektro',
    );
    await SessionService.instance.init();

    await tester.pumpWidget(
      const MaterialApp(
        home: ProfilPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Siti Rahmawati'), findsOneWidget);
    expect(find.text('NIM 3.34.22.0.05'), findsOneWidget);
    expect(find.text('siti@mhs.polines.ac.id'), findsOneWidget);
    expect(find.text('+62 812-3456-7890'), findsOneWidget);
    // Initial avatar "SR"
    expect(find.text('SR'), findsOneWidget);
    // Tidak ada Semester 6 bawaan
    expect(find.text('Semester 6'), findsNothing);
  });
}
