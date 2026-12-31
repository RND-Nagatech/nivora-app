import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/shared/widgets/app_multi_select_dropdown.dart';

void main() {
  testWidgets('selects multiple searchable options and applies them', (
    tester,
  ) async {
    List<String> selected = const [];
    const labels = {
      'store-a': 'Toko A',
      'store-b': 'Toko B',
      'store-c': 'Toko C',
    };

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: AppMultiSelectDropdown<String>(
              items: labels.keys.toList(),
              selected: selected,
              label: (id) => labels[id]!,
              title: 'Pilih Toko',
              searchHint: 'Cari nama toko...',
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Semua pilihan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Toko'), findsOneWidget);

    await tester.tap(find.text('Toko A'));
    await tester.pump();
    await tester.tap(find.text('Toko B'));
    await tester.pumpAndSettle();
    expect(find.text('2 dipilih'), findsOneWidget);

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(selected, ['store-a', 'store-b']);
    expect(find.text('2 dipilih'), findsOneWidget);
  });

  testWidgets('filters multi-select options by search text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppMultiSelectDropdown<String>(
            items: const ['store-a', 'store-b'],
            selected: const [],
            label: (id) => id == 'store-a' ? 'Toko A' : 'Pasar B',
            title: 'Pilih Toko',
            searchHint: 'Cari nama toko...',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('Semua pilihan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'pasar');
    await tester.pumpAndSettle();

    expect(find.text('Pasar B'), findsOneWidget);
    expect(find.text('Toko A'), findsNothing);
  });
}
