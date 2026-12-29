import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/data/local/database.dart';
import 'package:havfc/features/home/home_screen.dart';
import 'package:havfc/features/matches/matches_screen.dart';
import 'package:havfc/features/match_detail/match_recap_export_screen.dart';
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
  attackDirection: 'right',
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
    child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
  );
}

void main() {
  testWidgets(
    'journal stays usable at 360dp with large text and reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final games = [
        for (var i = 0; i < 3; i++)
          _match(
            id: 'game$i',
            title: 'Fun Football Senayan $i',
            playedAt: DateTime.now(),
            venueId: null,
          ),
      ];
      for (final screen in [
        const HomeScreen(),
        const MatchesScreen(),
        MatchRecapExportScreen(
          match: games.first,
          metrics: null,
          cache: null,
          venue: null,
        ),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              matchesProvider.overrideWith((ref) => Stream.value(games)),
              venuesProvider.overrideWith(
                (ref) => Stream.value(const <Venue>[]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.charcoal(),
              home: MediaQuery(
                data: const MediaQueryData(
                  size: Size(360, 800),
                  textScaler: TextScaler.linear(1.6),
                  disableAnimations: true,
                ),
                child: screen,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(screen.runtimeType), findsOneWidget);
        final list = find.byType(ListView).first;
        for (var i = 0; i < 4; i++) {
          await tester.drag(list, const Offset(0, -440));
          await tester.pumpAndSettle();
          expect(find.byType(screen.runtimeType), findsOneWidget);
        }
      }
    },
  );
  test('distinguishes an unrecorded result from a confirmed goalless draw', () {
    final old = _match(
      id: 'old',
      title: 'Laga',
      playedAt: DateTime(2026),
      scoreFor: 0,
      scoreAgainst: 0,
    );
    expect(old.hasScore, isFalse);
    final confirmed = old.copyWith(metricsJson: '{"scoreRecorded":true}');
    expect(confirmed.result, 'Seri');
    expect(confirmed.scoreLabel, '0 – 0');
  });
  testWidgets('renders empty state with onboarding guide and single hero CTA', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_pumpHome(const []));
    await tester.pumpAndSettle();

    expect(find.text('Havfc'), findsOneWidget);
    expect(find.text('Impor pertandingan'), findsOneWidget);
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

    await tester.pumpWidget(
      _pumpHome([oldMatch1, oldMatch2], venues: [_venue()]),
    );
    await tester.pumpAndSettle();

    // Auto-falls back past the empty current month (year, then all-time);
    // either way both October 2026 matches are in scope here.
    expect(
      find.bySemanticsLabel(RegExp(r'^(Tahun \d{4}|Semua waktu)$')),
      findsOneWidget,
    );
    expect(find.text('2 laga'), findsOneWidget);
    // Toggle to current month shows explicit zero-state copy.
    await tester.tap(find.text('Bulan ini'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada laga bulan ini'), findsOneWidget);
    expect(find.text('0 laga'), findsOneWidget);
    // Year tab hinges in the current-year label; both matches count only
    // when the test runs inside 2026.
    await tester.tap(find.text('Tahun ini'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Tahun ${DateTime.now().year}'),
      findsOneWidget,
    );
    expect(
      find.text(DateTime.now().year == 2026 ? '2 laga' : '0 laga'),
      findsOneWidget,
    );
    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Semua waktu'), findsOneWidget);
    expect(find.text('2 laga'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Derby Sabtu'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MENANG'), findsOneWidget);
    expect(find.text('Pertandingan Terakhir'), findsOneWidget);
    expect(find.text('Derby Sabtu'), findsOneWidget);
    // Scroll down to verify trend chart and previous match history.
    await tester.scrollUntilVisible(
      find.text('Tren performa'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tren performa'), findsOneWidget);
    expect(find.text('+12.2'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sparring Rabu'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sparring Rabu'), findsOneWidget);
  });
}
