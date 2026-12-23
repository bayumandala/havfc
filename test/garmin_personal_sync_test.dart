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
import 'package:havfc/data/remote/garmin_personal_service.dart';
import 'package:havfc/data/repository.dart';
import 'package:havfc/domain/models/match_metrics.dart';
import 'package:havfc/domain/services/analytics_engine.dart';
import 'package:havfc/features/garmin_sync/garmin_activities_screen.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _zipWithFile(String name, List<int> content) {
  final archive = Archive()
    ..addFile(ArchiveFile(name, content.length, content));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

class _StubGarminService extends GarminPersonalService {
  _StubGarminService(this._activities);

  final List<GarminActivitySummary> _activities;
  bool rejectKey = false;

  @override
  Future<String> exchangeToken(String apiKey) async {
    if (rejectKey || apiKey.trim().isEmpty) {
      throw const GarminSyncException(GarminSyncError.invalidKey);
    }
    return 'stub-token';
  }

  @override
  Future<List<GarminActivitySummary>> fetchActivities(
    String apiKey, {
    int start = 0,
    int limit = 30,
  }) async {
    if (start >= _activities.length) return const [];
    final end = (start + limit).clamp(0, _activities.length);
    return _activities.sublist(start, end);
  }
}

class _FakeGarminSyncNotifier extends GarminSyncNotifier {
  _FakeGarminSyncNotifier(this._initial);

  final GarminSyncState _initial;

  @override
  GarminSyncState build() => _initial;

  @override
  Future<void> refreshActivities({int limit = 30}) async {}
}

void main() {
  group('GarminActivitySummary', () {
    test('parses Garmin activity JSON with space-separated GMT time', () {
      final parsed = GarminActivitySummary.fromJson({
        'activityId': 987654321,
        'activityName': 'Fun Football Malam',
        'activityType': {'typeKey': 'soccer'},
        'startTimeGMT': '2026-12-20 13:30:00',
        'duration': 3612.4,
        'distance': 6420.5,
        'averageHR': 158.6,
      });

      expect(parsed, isNotNull);
      expect(parsed!.activityId, '987654321');
      expect(parsed.externalId, 'garmin:987654321');
      expect(parsed.name, 'Fun Football Malam');
      expect(parsed.sportType, 'soccer');
      expect(parsed.isFootball, isTrue);
      expect(parsed.startTimeUtc, DateTime.utc(2026, 12, 20, 13, 30, 0));
      expect(parsed.durationSec, 3612);
      expect(parsed.distanceM, closeTo(6420.5, 0.01));
      expect(parsed.avgHr, 159);
    });
  });

  group('GarminPersonalService.extractFitBytes', () {
    test('extracts .fit entry from ZIP archive', () {
      final fitPayload = Uint8List.fromList([
        0x0E,
        0x10,
        0x2E,
        0x46,
        0x49,
        0x54,
      ]);
      final zipBytes = _zipWithFile('12345_ACTIVITY.fit', fitPayload);

      final extracted = GarminPersonalService.extractFitBytes(zipBytes);
      expect(extracted, equals(fitPayload));
    });

    test('throws emptyArchive when ZIP has no .fit entry', () {
      final zipBytes = _zipWithFile('readme.txt', utf8.encode('no fit here'));

      expect(
        () => GarminPersonalService.extractFitBytes(zipBytes),
        throwsA(
          isA<GarminSyncException>().having(
            (e) => e.code,
            'code',
            GarminSyncError.emptyArchive,
          ),
        ),
      );
    });

    test('passes through non-ZIP raw bytes', () {
      final raw = Uint8List.fromList([0x0E, 0x10, 0x01, 0x02]);
      expect(GarminPersonalService.extractFitBytes(raw), equals(raw));
    });
  });

  group('GarminPersonalService HTTP flow', () {
    late HttpServer server;
    HttpOverrides? previousOverrides;
    var tokenCalls = 0;
    var failFirstActivityWith401 = false;

    setUp(() async {
      previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      tokenCalls = 0;
      failFirstActivityWith401 = false;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        final path = request.uri.path;
        final auth = request.headers.value(HttpHeaders.authorizationHeader);
        if (path ==
            '/personalapitoken-service/personal-api/personal-api-key/token') {
          tokenCalls++;
          final accept = request.headers.value(HttpHeaders.acceptHeader) ?? '';
          if (accept.isNotEmpty &&
              !accept.contains('text/plain') &&
              !accept.contains('*/*')) {
            request.response.statusCode = HttpStatus.notAcceptable;
            await request.response.close();
            return;
          }
          if (auth != 'ApiKey valid-key') {
            request.response.statusCode = HttpStatus.unauthorized;
            await request.response.close();
            return;
          }
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.text
            ..write('bearer-$tokenCalls');
          await request.response.close();
          return;
        }
        if (path == '/activitylist-service/activities/search/activities') {
          if (failFirstActivityWith401 && auth == 'Bearer bearer-1') {
            request.response.statusCode = HttpStatus.unauthorized;
            await request.response.close();
            return;
          }
          request.response
            ..statusCode = HttpStatus.ok
            ..write(
              jsonEncode([
                {
                  'activityId': 42,
                  'activityName': 'Mini Soccer',
                  'activityType': {'typeKey': 'soccer'},
                  'startTimeGMT': '2026-12-21 12:00:00',
                  'duration': 3600,
                  'distance': 5200,
                  'averageHR': 152,
                },
              ]),
            );
          await request.response.close();
          return;
        }
        if (path == '/download-service/files/activity/42') {
          final zip = _zipWithFile('42.fit', [1, 2, 3, 4]);
          request.response
            ..statusCode = HttpStatus.ok
            ..add(zip);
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

    test('exchanges key, refreshes on 401, lists and downloads .fit', () async {
      failFirstActivityWith401 = true;
      final service = GarminPersonalService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        allowInsecureLocalhost: true,
      );

      final items = await service.fetchActivities('valid-key');
      expect(items, hasLength(1));
      expect(items.first.activityId, '42');
      expect(tokenCalls, 2);

      final fit = await service.downloadActivityFit('valid-key', '42');
      expect(fit, equals(Uint8List.fromList([1, 2, 3, 4])));
    });

    test('maps 401 on token exchange to invalidKey', () async {
      final service = GarminPersonalService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        allowInsecureLocalhost: true,
      );

      expect(
        () => service.exchangeToken('wrong-key'),
        throwsA(
          isA<GarminSyncException>().having(
            (e) => e.code,
            'code',
            GarminSyncError.invalidKey,
          ),
        ),
      );
    });
  });

  group('GarminSyncNotifier with Drift', () {
    late AppDatabase db;
    late Directory tempDir;
    late HavfcRepository repo;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('havfc_garmin_test_');
      repo = HavfcRepository(db, MatchStore(tempDir));
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'connect stores key, marks imported activities, and disconnects',
      () async {
        await repo.saveImportedMatch(
          userId: 'local',
          fileName: 'garmin_100.fit',
          rawBytes: Uint8List.fromList([1, 2, 3]),
          playedAt: DateTime.utc(2026, 12, 18, 12),
          points: const [],
          venue: null,
          metrics: AnalyticsEngine.compute(const [], SplitConfig.noGap(3600)),
          splits: SplitConfig.noGap(3600),
          form: const MatchFormData(title: 'Match Lama'),
          externalId: 'garmin:100',
        );

        final stub = _StubGarminService([
          GarminActivitySummary(
            activityId: '100',
            name: 'Match Lama',
            sportType: 'soccer',
            startTimeUtc: DateTime.utc(2026, 12, 18, 12),
            durationSec: 3600,
            distanceM: 6000,
            avgHr: 155,
          ),
          GarminActivitySummary(
            activityId: '200',
            name: 'Sparring Minggu',
            sportType: 'soccer',
            startTimeUtc: DateTime.utc(2026, 12, 20, 16),
            durationSec: 4200,
            distanceM: 7100,
            avgHr: 162,
          ),
        ]);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            repositoryProvider.overrideWithValue(repo),
            garminPersonalServiceProvider.overrideWithValue(stub),
          ],
        );
        addTearDown(container.dispose);

        final notifier = container.read(garminSyncProvider.notifier);
        final ok = await notifier.connect('my-personal-key');
        expect(ok, isTrue);
        expect(
          prefs.getString(GarminSyncNotifier.apiKeyPrefKey),
          'my-personal-key',
        );

        final state = container.read(garminSyncProvider);
        expect(state.activities, hasLength(2));
        expect(state.activities[0].alreadyImported, isTrue);
        expect(state.activities[1].alreadyImported, isFalse);

        // Cannot select already-imported activity; can select new one.
        notifier.toggleSelection('100');
        expect(container.read(garminSyncProvider).selectedIds, isEmpty);
        notifier.toggleSelection('200');
        expect(container.read(garminSyncProvider).selectedIds, {'200'});

        await notifier.disconnect();
        expect(prefs.getString(GarminSyncNotifier.apiKeyPrefKey), isNull);
        expect(
          container.read(garminSyncProvider).status,
          GarminSyncStatus.disconnected,
        );
      },
    );
  });

  group('GarminActivitiesScreen widget', () {
    testWidgets('shows imported badge and updates Import button on selection', (
      tester,
    ) async {
      final initial = GarminSyncState(
        status: GarminSyncStatus.idle,
        hasApiKey: true,
        activities: [
          GarminActivitySummary(
            activityId: '100',
            name: 'Match Lama',
            sportType: 'soccer',
            startTimeUtc: DateTime.utc(2026, 12, 18, 12),
            durationSec: 3600,
            distanceM: 6000,
            avgHr: 155,
            alreadyImported: true,
          ),
          GarminActivitySummary(
            activityId: '200',
            name: 'Lari Pagi',
            sportType: 'running',
            startTimeUtc: DateTime.utc(2026, 12, 19, 6),
            durationSec: 1800,
            distanceM: 5000,
            avgHr: 148,
          ),
          GarminActivitySummary(
            activityId: '300',
            name: 'Sparring Minggu',
            sportType: 'soccer',
            startTimeUtc: DateTime.utc(2026, 12, 20, 16),
            durationSec: 4200,
            distanceM: 7100,
            avgHr: 162,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            garminSyncProvider.overrideWith(
              () => _FakeGarminSyncNotifier(initial),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const GarminActivitiesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Match Lama'), findsOneWidget);
      expect(find.text('Sudah diimport'), findsOneWidget);
      expect(find.text('Lari Pagi'), findsOneWidget);
      expect(find.text('Sparring Minggu'), findsOneWidget);
      expect(find.text('Import'), findsOneWidget);

      await tester.tap(find.text('Match Lama'));
      await tester.pump();
      expect(find.text('Import'), findsOneWidget);

      await tester.tap(find.text('Sparring Minggu'));
      await tester.pump();
      expect(find.text('Import (1)'), findsOneWidget);
    });
  });
}
