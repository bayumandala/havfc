import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/account_state.dart';

class SupabaseService {
  final SupabaseClient client;
  Future<void>? _googleInitialization;
  Future<void> Function()? logout;

  SupabaseService(this.client);

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  static bool get hasConfig =>
      (Platform.isAndroid || Platform.isIOS) &&
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      googleWebClientId.isNotEmpty;

  static Future<SupabaseService?> init() async {
    if (!hasConfig) return null;
    await Supabase.initialize(url: url, publishableKey: anonKey);
    return SupabaseService(Supabase.instance.client);
  }

  User? get currentUser {
    final user = client.auth.currentUser;
    return user?.appMetadata['provider'] == 'google' ? user : null;
  }

  String get userId => currentUser?.id ?? 'local';
  bool get isSignedIn => currentUser != null;

  Future<User?> signInWithGoogle() async {
    final google = GoogleSignIn.instance;
    try {
      await (_googleInitialization ??= google.initialize(
        clientId: Platform.isIOS && googleIosClientId.isNotEmpty
            ? googleIosClientId
            : null,
        serverClientId: googleWebClientId,
      ));
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const AccountFailure(AccountFailureCode.authentication);
      }
      const scopes = ['openid', 'email', 'profile'];
      final authorization =
          await account.authorizationClient.authorizationForScopes(scopes) ??
          await account.authorizationClient.authorizeScopes(scopes);
      final response = await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: token,
        accessToken: authorization.accessToken,
      );
      final user = response.user;
      if (user == null || currentUser?.id != user.id) {
        throw const AccountFailure(AccountFailureCode.authentication);
      }
      return user;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  // Compatibility for the existing profile screen until it adopts accountProvider.
  Future<void> signIn(String email, String password) async =>
      throw const AccountFailure(AccountFailureCode.unavailable);

  Future<void> signUp(String email, String password) async =>
      throw const AccountFailure(AccountFailureCode.unavailable);

  Future<void> signOut() async {
    final action = logout;
    if (action == null) {
      throw const AccountFailure(AccountFailureCode.unavailable);
    }
    await action();
  }

  Future<void> clearSession() async {
    try {
      await client.auth
          .signOut(scope: SignOutScope.local)
          .timeout(const Duration(seconds: 10));
    } on AuthRetryableFetchException {
      // GoTrue removes the local session before contacting the server.
      if (client.auth.currentSession != null) rethrow;
    } on TimeoutException {
      if (client.auth.currentSession != null) rethrow;
    }
    if (_googleInitialization != null) await GoogleSignIn.instance.signOut();
  }

  Future<void> upsertRows(String table, List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return;
    await client.from(table).upsert(rows);
  }

  Future<Map<String, dynamic>?> fetchRow(String table, String key, String id) =>
      client.from(table).select().eq(key, id).maybeSingle();

  Stream<Map<String, dynamic>> fetchSince(
    String table,
    String key,
    String userId,
    DateTime? since,
  ) async* {
    const batchSize = 100;
    String? timestamp;
    String? lastId;
    while (true) {
      var query = client.from(table).select().eq('user_id', userId);
      if (timestamp != null) {
        query = query.or(
          'updated_at.gt.$timestamp,and(updated_at.eq.$timestamp,$key.gt.$lastId)',
        );
      } else if (since != null) {
        query = query.gte('updated_at', since.toUtc().toIso8601String());
      }
      final rows = await query
          .order('updated_at', ascending: true)
          .order(key, ascending: true)
          .limit(batchSize);
      for (final row in rows) {
        yield row;
      }
      if (rows.length < batchSize) return;
      timestamp = rows.last['updated_at'] as String;
      lastId = rows.last[key] as String;
    }
  }

  Future<void> uploadStorage(
    String bucket,
    String path,
    Uint8List bytes,
  ) async {
    await client.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'application/gzip',
          ),
        );
  }

  Future<Uint8List?> downloadStorage(String bucket, String path) async =>
      client.storage.from(bucket).download(path);
}

String matchStoragePath(String userId, String matchId, String path) {
  final ext = path.toLowerCase().endsWith('.gpx.gz') ? 'gpx' : 'fit';
  return '$userId/matches/$matchId/$matchId.$ext.gz';
}
