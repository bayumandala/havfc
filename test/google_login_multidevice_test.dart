import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/data/remote/supabase_service.dart';
import 'package:havfc/data/remote/sync_engine.dart';
import 'package:havfc/domain/models/account_state.dart';
import 'package:havfc/features/profile/profile_screen.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAccountController extends AccountController {
  _FakeAccountController(this._initial, {this.pendingCount = 0});

  final AsyncValue<AccountState> _initial;
  int pendingCount;
  int signInCalls = 0;
  final List<bool> signOutCalls = [];

  @override
  Future<AccountState> build() async {
    return switch (_initial) {
      AsyncData(:final value) => value,
      AsyncError(:final error) => throw error,
      _ => const AccountState(googleAvailable: false),
    };
  }

  @override
  Future<void> signInWithGoogle() async {
    signInCalls++;
    state = const AsyncData(
      AccountState(
        googleAvailable: true,
        userId: 'user-123',
        email: 'player@example.com',
        displayName: 'Budi',
      ),
    );
  }

  @override
  Future<int> pendingChanges() async => pendingCount;

  @override
  Future<void> signOut({bool discardPending = false}) async {
    signOutCalls.add(discardPending);
    if (!discardPending && pendingCount > 0) {
      throw const AccountFailure(AccountFailureCode.pendingChanges);
    }
    state = const AsyncData(AccountState(googleAvailable: true));
  }
}

class _FakeSyncController extends SyncController {
  _FakeSyncController(this._initial);

  final AsyncValue<SyncReport?> _initial;
  int syncNowCalls = 0;

  @override
  SyncReport? build() {
    if (_initial case AsyncData(:final value)) return value;
    return null;
  }

  void setTestState(AsyncValue<SyncReport?> next) {
    state = next;
  }

  @override
  Future<void> syncNow() async {
    syncNowCalls++;
    state = const AsyncData(SyncReport(pushed: 2, pulled: 3));
  }
}

Future<ProviderContainer> _pumpProfile(
  WidgetTester tester, {
  required _FakeAccountController accountController,
  _FakeSyncController? syncController,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final sync = syncController ?? _FakeSyncController(const AsyncData(null));
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      matchesProvider.overrideWith((ref) => Stream.value(const [])),
      venuesProvider.overrideWith((ref) => Stream.value(const [])),
      accountProvider.overrideWith(() => accountController),
      syncControllerProvider.overrideWith(() => sync),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light(), home: const ProfileScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('AccountState & Storage Path contracts', () {
    test('AccountState defaults to local offline account', () {
      const local = AccountState(googleAvailable: false);
      expect(local.userId, 'local');
      expect(local.isSignedIn, isFalse);

      const signedIn = AccountState(
        googleAvailable: true,
        userId: 'uid-1',
        email: 'a@b.com',
        displayName: 'Pemain',
      );
      expect(signedIn.isSignedIn, isTrue);
    });

    test('matchStoragePath formats .fit.gz and .gpx.gz per spec', () {
      expect(
        matchStoragePath('uid-1', 'match-1', 'fit/match-1.fit.gz'),
        'uid-1/matches/match-1/match-1.fit.gz',
      );
      expect(
        matchStoragePath('uid-1', 'match-2', r'fit\match-2.gpx.gz'),
        'uid-1/matches/match-2/match-2.gpx.gz',
      );
    });
  });

  group('ProfileScreen Google Login & Sync UI', () {
    testWidgets('offline-only hides Google CTA and email/password fields', (
      tester,
    ) async {
      await _pumpProfile(
        tester,
        accountController: _FakeAccountController(
          const AsyncData(AccountState(googleAvailable: false)),
        ),
      );

      expect(find.text('Masuk dengan Google'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(
        find.textContaining('Login Google tidak tersedia'),
        findsOneWidget,
      );
      expect(find.text('Lokal'), findsOneWidget);
    });

    testWidgets('signed-out mobile shows Google sign-in CTA and signs in', (
      tester,
    ) async {
      final account = _FakeAccountController(
        const AsyncData(AccountState(googleAvailable: true)),
      );
      await _pumpProfile(tester, accountController: account);

      final signInBtn = find.widgetWithText(
        FilledButton,
        'Masuk dengan Google',
      );
      expect(signInBtn, findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.getSize(signInBtn).height, greaterThanOrEqualTo(48));

      await tester.tap(signInBtn);
      await tester.pumpAndSettle();

      expect(account.signInCalls, 1);
      expect(find.text('Budi'), findsOneWidget);
      expect(find.text('player@example.com'), findsOneWidget);
      expect(find.text('Google'), findsOneWidget);
    });

    testWidgets(
      'signed-in with pending changes confirms before discard signOut',
      (tester) async {
        final account = _FakeAccountController(
          const AsyncData(
            AccountState(
              googleAvailable: true,
              userId: 'user-123',
              email: 'player@example.com',
              displayName: 'Budi',
            ),
          ),
          pendingCount: 3,
        );
        await _pumpProfile(tester, accountController: account);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Buang perubahan dan keluar?'), findsOneWidget);
        expect(
          find.textContaining('3 perubahan belum tersinkron'),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'Batal'));
        await tester.pumpAndSettle();
        expect(account.signOutCalls, isEmpty);

        await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.widgetWithText(FilledButton, 'Buang dan keluar'));
        await tester.pumpAndSettle();

        expect(account.signOutCalls, [true]);
        expect(find.text('Masuk dengan Google'), findsOneWidget);
      },
    );

    testWidgets('syncNow triggers sync and displays SyncReport', (
      tester,
    ) async {
      final sync = _FakeSyncController(const AsyncData(null));
      await _pumpProfile(
        tester,
        accountController: _FakeAccountController(
          const AsyncData(
            AccountState(
              googleAvailable: true,
              userId: 'user-123',
              email: 'player@example.com',
              displayName: 'Budi',
            ),
          ),
        ),
        syncController: sync,
      );

      final syncBtn = find.text('Sinkronkan Sekarang');
      expect(syncBtn, findsOneWidget);
      await tester.tap(syncBtn);
      await tester.pumpAndSettle();

      expect(sync.syncNowCalls, 1);
      expect(
        find.text('Sinkronisasi selesai. 2 diunggah, 3 diunduh.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'account authentication error shows localized banner and retry',
      (tester) async {
        final account = _FakeAccountController(
          AsyncError(
            const AccountFailure(AccountFailureCode.authentication),
            StackTrace.empty,
          ),
        );
        await _pumpProfile(tester, accountController: account);

        expect(
          find.text('Gagal masuk dengan Google. Coba lagi.'),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(OutlinedButton, 'Coba lagi'),
          findsOneWidget,
        );
      },
    );
  });
}
