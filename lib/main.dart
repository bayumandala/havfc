import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/local/match_store.dart';
import 'data/remote/supabase_service.dart';
import 'providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = await MatchStore.open();
  final supabase = await SupabaseService.init();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        matchStoreProvider.overrideWithValue(store),
        supabaseProvider.overrideWithValue(supabase),
      ],
      child: Consumer(
        builder: (context, ref, child) {
          ref.watch(accountProvider);
          ref.watch(appUpdateProvider.notifier);
          return child!;
        },
        child: const HavfcApp(),
      ),
    ),
  );
}
