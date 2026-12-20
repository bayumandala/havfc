import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/data/local/database.dart';
import 'package:havfc/data/local/match_store.dart';
import 'package:havfc/data/repository.dart';
import 'package:havfc/features/match_detail/match_detail_screen.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';

class _FakeMatchStore extends MatchStore {
  _FakeMatchStore() : super(Directory.systemTemp);

  @override
  Future<TrackCache?> loadTrackCache(String matchId) async => null;
}

class _FakeRepo implements HavfcRepository {
  @override
  final MatchStore store = _FakeMatchStore();

  MatchFormData? saved;

  @override
  Future<void> updateMatchMetadata(String id, MatchFormData form) async {
    saved = form;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('edit match scores saves without controller disposal error', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 10, 19, 0).toUtc();
    final match = Match(
      id: 'm1',
      userId: 'local',
      attackDirection: 'right',
      playedAt: now,
      title: 'Fun Football',
      position: 'CM',
      scoreFor: 0,
      scoreAgainst: 0,
      goals: 0,
      assists: 0,
      notes: '',
      durationSec: 3600,
      totalDistanceM: 5000,
      topSpeedKmh: 26,
      sprintCount: 5,
      workRateMpm: 83,
      metricsJson: '{}',
      syncStatus: 'pending_upload',
      updatedAt: now,
    );
    final repo = _FakeRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(repo),
          matchesProvider.overrideWith((ref) => Stream.value([match])),
          venuesProvider.overrideWith((ref) => Stream.value(const <Venue>[])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const MatchDetailScreen(matchId: 'm1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit metadata'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Skor tim'), '3');
    await tester.enterText(find.widgetWithText(TextField, 'Skor lawan'), '1');
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(repo.saved?.scoreFor, 3);
    expect(repo.saved?.scoreAgainst, 1);
  });
}
