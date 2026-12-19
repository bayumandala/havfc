import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase credentials come from --dart-define at build time:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class SupabaseService {
  final SupabaseClient client;

  SupabaseService(this.client);

  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get hasConfig => url.isNotEmpty && anonKey.isNotEmpty;

  static Future<SupabaseService?> init() async {
    if (!hasConfig) return null;
    await Supabase.initialize(url: url, publishableKey: anonKey);
    return SupabaseService(Supabase.instance.client);
  }

  User? get currentUser => client.auth.currentUser;
  String get userId => currentUser?.id ?? 'local';
  bool get isSignedIn => currentUser != null;

  Future<void> signIn(String email, String password) async {
    await client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUp(String email, String password) async {
    await client.auth.signUp(email: email, password: password);
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Future<void> upsertRows(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    await client.from(table).upsert(rows);
  }

  Future<List<Map<String, dynamic>>> fetchSince(
    String table,
    DateTime? since,
  ) async {
    var query = client.from(table).select();
    if (since != null) {
      query = query.gt('updated_at', since.toUtc().toIso8601String());
    }
    final rows = await query;
    return [for (final r in rows) Map<String, dynamic>.from(r as Map)];
  }

  Future<void> uploadStorage(String bucket, String path, List<int> bytes) async {
    await client.storage.from(bucket).uploadBinary(
          path,
          Uint8List.fromList(bytes),
          fileOptions: const FileOptions(upsert: true),
        );
  }

  Future<Uint8List?> downloadStorage(String bucket, String path) async {
    try {
      return await client.storage.from(bucket).download(path);
    } catch (_) {
      return null;
    }
  }
}
