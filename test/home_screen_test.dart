import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/data/local/database.dart';
import 'package:havfc/features/home/home_screen.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';

Match _match({
  required String id,
  required String title,
  required DateTime playedAt,
  double distanceM = 6400,
  double topSpeedKmh = 27.4,
  int sprintCount = 8,
  double workRateMpm = 96.5,
  int scoreFor = 3,
  int scoreAgainst = 1,
  double? rating = 7.8,
  int goals = 1,
  int assists = 0,
  String? venueId = 'v1',
}) => Match(
  id: id,
  userId: 'local',
  venueId: venueId,
  playedAt: playedAt,
  title: title,
  position: 'CM',
  scoreFor: scoreFor,
  scoreAgainst: scoreAgainst,
  goals: goals,
  assists: assists,
  rating: rating,
  notes: '',
  durationSec: 3600,
  totalDistanceM: distanceM,
  topSpeedKmh: topSpeedKmh,
  sprintCount: sprintCount,
  workRateMpm: workRateMpm,
  metricsJson: '{}',
  syncStatus: 'pending_upload',
  updatedAt: playedAt,
);

Venue _venue() => Venue(
  id: 'v1',
  userId: 'local',
  name: 'Lapangan Senayan Mini Soccer Arena Sangat Panjang',
  format: 'mini_soccer',
  lengthM: 50,
  widthM: 30,
  cornersJson: '[]',
  centerLat: -6.2,
  centerLon: 106.8,
  updatedAt: DateTime(2026, 12, 1),
);

Widget _pumpHome(List<Match> matches, {List<Venue> venues = const []}) {
  return ProviderScope(
    overrides: [
      matchesProvider.overrideWith((ref) => Stream.value(matches)),
      venuesProvider.overrideWith((ref) => Stream.value(venues)),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: const HomeScreen(),
    ),
  );
}

void main() {
  testWidgets('renders empty state with onboarding guide and single hero CTA', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_pumpHome(const []));
    await tester.pumpAndSettle();

    expect(find.text('Havfc'), findsOneWidget);
    expect(find.text('Import File .FIT / .GPX'), findsOneWidget);
    expect(find.text('Cara Mulai'), findsOneWidget);
    expect(find.text('Pertandingan Terakhir'), findsNothing);
  });

  testWidgets('renders matches, preserves featured card, toggles scope', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final oldMatch1 = _match(
      id: 'm1',
      title: 'Derby Sabtu',
      playedAt: DateTime(2026, 10, 10, 19, 30),
      distanceM: 7200,
      workRateMpm: 104.2,
      scoreFor: 4,
      scoreAgainst: 2,
    );
    final oldMatch2 = _match(
      id: 'm2',
      title: 'Sparring Rabu',
      playedAt: DateTime(2026, 10, 3, 20, 0),
      distanceM: 5800,
      workRateMpm: 92.0,
      scoreFor: 1,
      scoreAgainst: 2,
    );

    await tester.pumpWidget(_pumpHome([oldMatch1, oldMatch2], venues: [_venue()]));
    await tester.pumpAndSettle();

    // Auto-falls back to all-time when current month is empty.
    expect(find.text('Ringkasan Semua Waktu'), findsOneWidget);
    expect(find.text('MENANG'), findsOneWidget);
    expect(find.text('Pertandingan Terakhir'), findsOneWidget);
    expect(find.text('Derby Sabtu'), findsOneWidget);
    // Toggle to current month shows explicit zero-state copy.
    await tester.tap(find.text('Bulan ini'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada laga bulan ini'), findsOneWidget);
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    // Scroll down to verify trend chart and previous match history.
    await tester.scrollUntilVisible(
      find.text('Tren Work Rate'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tren Work Rate'), findsOneWidget);
    expect(find.text('+12.2'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sparring Rabu'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sparring Rabu'), findsOneWidget);
  });
}
