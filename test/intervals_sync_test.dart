import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/data/local/database.dart';
import 'package:havfc/data/local/match_store.dart';
import 'package:havfc/data/remote/intervals_service.dart';
import 'package:havfc/data/repository.dart';
import 'package:havfc/domain/models/match_metrics.dart';
import 'package:havfc/domain/services/analytics_engine.dart';
import 'package:havfc/features/intervals_sync/intervals_activities_screen.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _zipWithFile(String name, List<int> content) {
  final archive = Archive()
    ..addFile(ArchiveFile(name, content.length, content));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

class _StubIntervalsService extends IntervalsService {
  _StubIntervalsService(this._windows);

  final List<List<IntervalsActivitySummary>> _windows;
  int _windowIndex = 0;
  bool rejectKey = false;

  @override
  Future<void> validateKey(String apiKey) async {
    if (rejectKey || apiKey.trim().isEmpty) {
      throw const IntervalsSyncException(IntervalsSyncError.invalidKey);
    }
  }

  @override
  Future<List<IntervalsActivitySummary>> fetchActivities(
    String apiKey, {
    required DateTime oldestUtc,
    required DateTime newestUtc,
  }) async {
    if (_windowIndex >= _windows.length) return const [];
    return _windows[_windowIndex++];
  }
}

class _FakeIntervalsSyncNotifier extends IntervalsSyncNotifier {
  _FakeIntervalsSyncNotifier(this._initial);

  final IntervalsSyncState _initial;

  @override
  IntervalsSyncState build() => _initial;

  @override
  Future<void> refreshActivities() async {}
}

void main() {
  group('IntervalsActivitySummary', () {
    test('parses Huawei activity JSON from Intervals.icu', () {
      final parsed = IntervalsActivitySummary.fromJson({
        'id': 'i99887766',
        'name': 'Fun Football Huawei',
        'type': 'Soccer',
        'start_date': '2026-12-20T13:30:00Z',
        'moving_time': 3612,
        'distance': 6420.5,
        'average_heartrate': 158.6,
        'source': 'HUAWEI',
      });

      expect(parsed, isNotNull);
      expect(parsed!.activityId, 'i99887766');
      expect(parsed.externalId, 'intervals:i99887766');
      expect(parsed.name, 'Fun Football Huawei');
      expect(parsed.sportType, 'Soccer');
      expect(parsed.sourceLabel, 'Huawei');
      expect(parsed.apiRestricted, isFalse);
      expect(parsed.selectable, isTrue);
      expect(parsed.startTimeUtc, DateTime.utc(2026, 12, 20, 13, 30, 0));
      expect(parsed.durationSec, 3612);
      expect(parsed.distanceM, closeTo(6420.5, 0.01));
      expect(parsed.avgHr, 159);
    });

    test('marks Strava activity as apiRestricted and skips empty stubs', () {
      final stravaWithMeta = IntervalsActivitySummary.fromJson({
        'id': 's123',
        'name': 'Strava Run',
        'type': 'Run',
        'start_date': '2026-12-19T06:00:00Z',
        'source': 'STRAVA',
      });
      expect(stravaWithMeta, isNotNull);
      expect(stravaWithMeta!.apiRestricted, isTrue);
      expect(stravaWithMeta.selectable, isFalse);

      final emptyStub = IntervalsActivitySummary.fromJson({
        'id': 's999',
        'source': 'STRAVA',
        '_note': 'STRAVA activities are not available via the API',
      });
      expect(emptyStub, isNull);
    });
  });

  group('IntervalsService.extractFitBytes', () {
    test('decompresses GZip-wrapped .fit bytes', () {
      final fitPayload = Uint8List.fromList([
        0x0E,
        0x10,
        0x2E,
        0x46,
        0x49,
        0x54,
      ]);
      final gzBytes = Uint8List.fromList(GZipEncoder().encode(fitPayload));

      expect(IntervalsService.extractFitBytes(gzBytes), equals(fitPayload));
    });

    test('extracts .fit entry from ZIP archive', () {
      final fitPayload = Uint8List.fromList([
        0x0E,
        0x10,
        0x2E,
        0x46,
        0x49,
        0x54,
      ]);
      final zipBytes = _zipWithFile('i42.fit', fitPayload);

      expect(IntervalsService.extractFitBytes(zipBytes), equals(fitPayload));
    });

    test('throws emptyFile on empty bytes', () {
      expect(
        () => IntervalsService.extractFitBytes(Uint8List(0)),
        throwsA(
          isA<IntervalsSyncException>().having(
            (e) => e.code,
            'code',
            IntervalsSyncError.emptyFile,
          ),
        ),
      );
    });
  });

  group('IntervalsService HTTP flow', () {
    late HttpServer server;
    HttpOverrides? previousOverrides;
    final expectedAuth = 'Basic ${base64Encode(utf8.encode('API_KEY:good'))}';

    setUp(() async {
      previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final auth = request.headers.value(HttpHeaders.authorizationHeader);
        if (auth != expectedAuth) {
          request.response.statusCode = HttpStatus.unauthorized;
          await request.response.close();
          return;
        }
        final path = request.uri.path;
        if (path == '/api/v1/athlete/0') {
          request.response
            ..statusCode = HttpStatus.ok
            ..write(jsonEncode({'id': 'i12345'}));
          await request.response.close();
          return;
        }
        if (path == '/api/v1/athlete/0/activities') {
          request.response
            ..statusCode = HttpStatus.ok
            ..write(
              jsonEncode([
                {
                  'id': 'i1',
                  'name': 'Older Match',
                  'type': 'Soccer',
                  'start_date': '2026-12-01T10:00:00Z',
                  'moving_time': 3600,
                  'distance': 5500,
                  'source': 'HUAWEI',
                },
                {
                  'id': 'i2',
                  'name': 'Newer Match',
                  'type': 'Soccer',
                  'start_date': '2026-12-20T10:00:00Z',
                  'moving_time': 4200,
                  'distance': 6800,
                  'average_heartrate': 161,
                  'source': 'HUAWEI',
                },
              ]),
            );
          await request.response.close();
          return;
        }
        if (path == '/api/v1/activity/i2/fit-file') {
          request.response
            ..statusCode = HttpStatus.ok
            ..add(GZipEncoder().encode([1, 2, 3, 4]));
          await request.response.close();
          return;
        }
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      HttpOverrides.global = previousOverrides;
    });

    test('validates key, fetches sorted activities, downloads .fit', () async {
      final service = IntervalsService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        allowInsecureLocalhost: true,
      );

      await service.validateKey('good');
      final items = await service.fetchActivities(
        'good',
        oldestUtc: DateTime.utc(2026, 9, 25),
        newestUtc: DateTime.utc(2026, 12, 23),
      );
      expect(items, hasLength(2));
      expect(items.first.activityId, 'i2');
      expect(items.last.activityId, 'i1');

      final fit = await service.downloadActivityFit('good', 'i2');
      expect(fit, equals(Uint8List.fromList([1, 2, 3, 4])));
    });

    test('maps 401 to invalidKey', () async {
      final service = IntervalsService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        allowInsecureLocalhost: true,
      );

      expect(
        () => service.validateKey('bad'),
        throwsA(
          isA<IntervalsSyncException>().having(
            (e) => e.code,
            'code',
            IntervalsSyncError.invalidKey,
          ),
        ),
      );
    });
  });

  group('IntervalsSyncNotifier with Drift', () {
    late AppDatabase db;
    late Directory tempDir;
    late HavfcRepository repo;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('havfc_intervals_test_');
      repo = HavfcRepository(db, MatchStore(tempDir));
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('connect stores key, marks imported & restricted items, loads older window, disconnects', () async {
      await repo.saveImportedMatch(
        userId: 'local',
        fileName: 'intervals_i100.fit',
        rawBytes: Uint8List.fromList([1, 2, 3]),
        playedAt: DateTime.utc(2026, 12, 18, 12),
        points: const [],
        venue: null,
        metrics: AnalyticsEngine.compute(const [], SplitConfig.noGap(3600)),
        splits: SplitConfig.noGap(3600),
        form: const MatchFormData(title: 'Match Lama'),
        externalId: 'intervals:i100',
      );

      final stub = _StubIntervalsService([
        [
          IntervalsActivitySummary(
            activityId: 'i100',
            name: 'Match Lama',
            sportType: 'Soccer',
            startTimeUtc: DateTime.utc(2026, 12, 18, 12),
            durationSec: 3600,
            distanceM: 6000,
            avgHr: 155,
            source: 'HUAWEI',
          ),
          IntervalsActivitySummary(
            activityId: 'i200',
            name: 'Sparring Huawei',
            sportType: 'Soccer',
            startTimeUtc: DateTime.utc(2026, 12, 20, 16),
            durationSec: 4200,
            distanceM: 7100,
            avgHr: 162,
            source: 'HUAWEI',
          ),
          IntervalsActivitySummary(
            activityId: 's300',
            name: 'Strava Session',
            sportType: 'Run',
            startTimeUtc: DateTime.utc(2026, 12, 15, 7),
            durationSec: 1800,
            distanceM: 5000,
            source: 'STRAVA',
            apiRestricted: true,
          ),
        ],
        [
          IntervalsActivitySummary(
            activityId: 'i050',
            name: 'Match 4 Bulan Lalu',
            sportType: 'Soccer',
            startTimeUtc: DateTime.utc(2026, 8, 10, 15),
            durationSec: 3900,
            distanceM: 6300,
            source: 'HUAWEI',
          ),
        ],
      ]);

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          repositoryProvider.overrideWithValue(repo),
          intervalsServiceProvider.overrideWithValue(stub),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(intervalsSyncProvider.notifier);
      final ok = await notifier.connect('intervals-secret-key');
      expect(ok, isTrue);
      expect(
        prefs.getString(IntervalsSyncNotifier.apiKeyPrefKey),
        'intervals-secret-key',
      );

      final state = container.read(intervalsSyncProvider);
      expect(state.activities, hasLength(3));
      expect(state.activities[0].alreadyImported, isTrue);
      expect(state.activities[1].selectable, isTrue);
      expect(state.activities[2].apiRestricted, isTrue);

      // Cannot select already-imported or Strava-restricted activity.
      notifier.toggleSelection('i100');
      notifier.toggleSelection('s300');
      expect(container.read(intervalsSyncProvider).selectedIds, isEmpty);

      notifier.toggleSelection('i200');
      expect(container.read(intervalsSyncProvider).selectedIds, {'i200'});

      await notifier.loadMore();
      expect(container.read(intervalsSyncProvider).activities, hasLength(4));

      await notifier.disconnect();
      expect(prefs.getString(IntervalsSyncNotifier.apiKeyPrefKey), isNull);
      expect(
        container.read(intervalsSyncProvider).status,
        IntervalsSyncStatus.disconnected,
      );
    });
  });

  group('IntervalsActivitiesScreen widget', () {
    testWidgets(
      'shows imported & Strava badges and updates Import button on selection',
      (tester) async {
        final initial = IntervalsSyncState(
          status: IntervalsSyncStatus.idle,
          hasApiKey: true,
          hasMore: true,
          activities: [
            IntervalsActivitySummary(
              activityId: 'i100',
              name: 'Match Lama',
              sportType: 'Soccer',
              startTimeUtc: DateTime.utc(2026, 12, 18, 12),
              durationSec: 3600,
              distanceM: 6000,
              avgHr: 155,
              source: 'HUAWEI',
              alreadyImported: true,
            ),
            IntervalsActivitySummary(
              activityId: 's200',
              name: 'Lari Strava',
              sportType: 'Run',
              startTimeUtc: DateTime.utc(2026, 12, 19, 6),
              durationSec: 1800,
              distanceM: 5000,
              source: 'STRAVA',
              apiRestricted: true,
            ),
            IntervalsActivitySummary(
              activityId: 'i300',
              name: 'Sparring Huawei',
              sportType: 'Soccer',
              startTimeUtc: DateTime.utc(2026, 12, 20, 16),
              durationSec: 4200,
              distanceM: 7100,
              avgHr: 162,
              source: 'HUAWEI',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              intervalsSyncProvider.overrideWith(
                () => _FakeIntervalsSyncNotifier(initial),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const IntervalsActivitiesScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sudah diimport'), findsOneWidget);
        expect(find.text('Diblokir Strava'), findsOneWidget);
        expect(find.text('Muat 90 hari sebelumnya'), findsOneWidget);
        expect(find.text('Import'), findsOneWidget);

        await tester.tap(find.text('Match Lama'));
        await tester.tap(find.text('Lari Strava'));
        await tester.pump();
        expect(find.text('Import'), findsOneWidget);

        await tester.tap(find.text('Sparring Huawei'));
        await tester.pump();
        expect(find.text('Import (1)'), findsOneWidget);
      },
    );
  });
}
