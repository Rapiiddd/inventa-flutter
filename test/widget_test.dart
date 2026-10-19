import 'package:flutter_test/flutter_test.dart';
import 'package:inventa_flutter/main.dart';

void main() {
  testWidgets('Halaman login INVENTA tampil', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const InventaApp());

    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
    expect(find.text('Masuk Sekarang'), findsOneWidget);
  });
}
