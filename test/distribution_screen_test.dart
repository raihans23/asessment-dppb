import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:asessment2/screens/distribution_screen.dart';
import 'package:asessment2/screens/dashboard_screen.dart';

void main() {
  testWidgets('Halaman distribusi menampilkan form dan riwayat',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: DistributionScreen()),
    );

    // Biarkan request API (gagal di lingkungan test) selesai.
    await tester.pumpAndSettle();

    expect(find.text('Distribusi Stok'), findsOneWidget);
    expect(find.text('Form Distribusi Stok'), findsOneWidget);
    expect(find.text('Pilih Manager'), findsOneWidget);
    expect(find.text('Pilih Kasir'), findsOneWidget);
    expect(find.text('Pilih Produk'), findsOneWidget);
    expect(find.text('Riwayat Distribusi'), findsOneWidget);
    expect(find.text('Halaman Distribusi Stok'), findsNothing);
  });

  testWidgets('Menu dashboard membuka halaman distribusi stok',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: const DashboardScreen(),
        routes: {
          '/distribution': (context) => const DistributionScreen(),
        },
      ),
    );

    await tester.tap(find.text('Distribusi Stok'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Form Distribusi Stok'), findsOneWidget);
    expect(find.text('Riwayat Distribusi'), findsOneWidget);
  });
}
