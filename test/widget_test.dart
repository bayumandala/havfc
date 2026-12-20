import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/constants/palette.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/core/theme/widgets.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('theme palette and MetricCard render', (tester) async {
    final theme = AppTheme.light();
    expect(theme.scaffoldBackgroundColor, HavColors.background);
    expect(theme.textTheme.titleLarge?.fontFamily, 'Plus Jakarta Sans');

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Column(
            children: [
              MetricCard(label: 'JARAK', value: '5.2 km', sub: 'total'),
              MetricCard(label: 'SPRINT', value: '7x'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('JARAK'), findsOneWidget);
    expect(find.text('5.2 km'), findsOneWidget);
    expect(find.text('7x'), findsOneWidget);
  });

  testWidgets('ZoneBar clamps value and shows trailing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: ZoneBar(
            label: 'Sprint',
            value: 1.4,
            trailing: '1.2 km',
            color: HavColors.heatPeak,
          ),
        ),
      ),
    );
    expect(find.text('Sprint'), findsOneWidget);
    expect(find.text('1.2 km'), findsOneWidget);
    final bar = tester.widget<HavAnimatedBar>(find.byType(HavAnimatedBar));
    expect(bar.value, 1.0);
  });

  testWidgets(
    'HavActionPill handles tap and meets touch target inside EmptyState',
    (tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: EmptyState(
              icon: Icons.stadium_outlined,
              title: 'Kosong',
              message: 'Belum ada data',
              action: HavActionPill(
                icon: Icons.add_rounded,
                label: 'Tambah Venue',
                onTap: () => tapped++,
              ),
            ),
          ),
        ),
      );

      final pillFinder = find.byType(HavActionPill);
      expect(pillFinder, findsOneWidget);
      expect(find.text('Tambah Venue'), findsOneWidget);
      expect(tester.getSize(pillFinder).height, greaterThanOrEqualTo(44));

      await tester.tap(pillFinder);
      await tester.pumpAndSettle();
      expect(tapped, 1);
    },
  );
}
