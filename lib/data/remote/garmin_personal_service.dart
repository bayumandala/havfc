import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models/garmin_sync.dart';

class GarminPersonalService {
  GarminPersonalService({Uri? baseUri, this.allowInsecureLocalhost = false})
    : _baseUri = baseUri ?? Uri.parse('https://personal.connectapi.garmin.com');

  static final Uri keySettingsUrl = Uri.parse(
    'https://connect.garmin.com/modern/settings/accountInformation',
  );
  static const _timeout = Duration(seconds: 30);
  static const _maxDownloadBytes = 25000000;

  final Uri _baseUri;
  final bool allowInsecureLocalhost;

  String? _cachedToken;
  String? _cachedKey;

  void clearToken() {
    _cachedToken = null;
    _cachedKey = null;
  }

  Future<void> openKeyPage() async {
    if (!await launchUrl(
      keySettingsUrl,
      mode: LaunchMode.externalApplication,
    )) {
      throw const GarminSyncException(GarminSyncError.browserUnavailable);
    }
  }

  Future<String> exchangeToken(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      throw const GarminSyncException(GarminSyncError.invalidKey);
    }
    final uri = _resolve(
      '/personalapitoken-service/personal-api/personal-api-key/token',
    );
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.postUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.contentLength = 0;
      request.headers.set(HttpHeaders.authorizationHeader, 'ApiKey $trimmed');
      // Garmin token endpoint returns text/plain JWT and rejects Accept: application/json with 406.
      request.headers.set(
        HttpHeaders.acceptHeader,
        'text/plain, application/json, */*',
      );
      final response = await request.close().timeout(_timeout);
      final body = await utf8.decoder.bind(response.timeout(_timeout)).join();
      if (response.statusCode == HttpStatus.unauthorized ||
          response.statusCode == HttpStatus.forbidden) {
        clearToken();
        throw const GarminSyncException(GarminSyncError.invalidKey);
      }
      if (response.statusCode == HttpStatus.tooManyRequests) {
        throw const GarminSyncException(GarminSyncError.rateLimited);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const GarminSyncException(GarminSyncError.networkFailed);
      }
      final token = _parseTokenBody(body);
      if (token == null || token.isEmpty) {
        throw const GarminSyncException(GarminSyncError.invalidKey);
      }
      _cachedToken = token;
      _cachedKey = trimmed;
      return token;
    } on GarminSyncException {
      rethrow;
    } catch (_) {
      throw const GarminSyncException(GarminSyncError.networkFailed);
    } finally {
      client.close(force: true);
    }
  }

  Future<List<GarminActivitySummary>> fetchActivities(
    String apiKey, {
    int start = 0,
    int limit = 30,
  }) async {
    final uri = _resolve(
      '/activitylist-service/activities/search/activities',
      queryParameters: {'start': '$start', 'limit': '$limit'},
    );
    final bytes = await _authorizedGetBytes(apiKey, uri);
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      final rawList = switch (decoded) {
        final List<dynamic> list => list,
        final Map<String, dynamic> map when map['activities'] is List =>
          map['activities'] as List<dynamic>,
        _ => throw const FormatException('Unexpected activities payload'),
      };
      final items = <GarminActivitySummary>[];
      for (final entry in rawList) {
        if (entry is Map) {
          final parsed = GarminActivitySummary.fromJson(
            Map<String, dynamic>.from(entry),
          );
          if (parsed != null) items.add(parsed);
        }
      }
      return items;
    } on GarminSyncException {
      rethrow;
    } catch (_) {
      throw const GarminSyncException(GarminSyncError.parseFailed);
    }
  }

  Future<Uint8List> downloadActivityFit(
    String apiKey,
    String activityId,
  ) async {
    final encodedId = Uri.encodeComponent(activityId.trim());
    final uri = _resolve('/download-service/files/activity/$encodedId');
    final bytes = await _authorizedGetBytes(apiKey, uri);
    return extractFitBytes(bytes);
  }

  static Uint8List extractFitBytes(Uint8List rawBytes) {
    if (rawBytes.isEmpty) {
      throw const GarminSyncException(GarminSyncError.emptyArchive);
    }
    // ZIP magic bytes: "PK"
    if (rawBytes.length >= 2 && rawBytes[0] == 0x50 && rawBytes[1] == 0x4B) {
      try {
        final archive = ZipDecoder().decodeBytes(rawBytes);
        for (final entry in archive) {
          if (entry.isFile &&
              entry.name.toLowerCase().endsWith('.fit') &&
              entry.size > 0) {
            final content = entry.content;
            if (content.isNotEmpty) return Uint8List.fromList(content);
          }
        }
      } catch (_) {
        throw const GarminSyncException(GarminSyncError.emptyArchive);
      }
      throw const GarminSyncException(GarminSyncError.emptyArchive);
    }
    return rawBytes;
  }

  Future<Uint8List> _authorizedGetBytes(String apiKey, Uri uri) async {
    final trimmed = apiKey.trim();
    var token = _cachedKey == trimmed ? _cachedToken : null;
    token ??= await exchangeToken(trimmed);
    try {
      return await _getBytesWithBearer(uri, token);
    } on _UnauthorizedResponse {
      clearToken();
      final refreshed = await exchangeToken(trimmed);
      try {
        return await _getBytesWithBearer(uri, refreshed);
      } on _UnauthorizedResponse {
        clearToken();
        throw const GarminSyncException(GarminSyncError.invalidKey);
      }
    }
  }

  Future<Uint8List> _getBytesWithBearer(Uri uri, String token) async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == HttpStatus.unauthorized) {
        await response.drain<void>().timeout(_timeout);
        throw const _UnauthorizedResponse();
      }
      if (response.statusCode == HttpStatus.forbidden) {
        await response.drain<void>().timeout(_timeout);
        throw const GarminSyncException(GarminSyncError.invalidKey);
      }
      if (response.statusCode == HttpStatus.tooManyRequests) {
        await response.drain<void>().timeout(_timeout);
        throw const GarminSyncException(GarminSyncError.rateLimited);
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().timeout(_timeout);
        throw const GarminSyncException(GarminSyncError.networkFailed);
      }
      if (response.contentLength > _maxDownloadBytes) {
        await response.drain<void>().timeout(_timeout);
        throw const GarminSyncException(GarminSyncError.networkFailed);
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(_timeout)) {
        if (builder.length + chunk.length > _maxDownloadBytes) {
          throw const GarminSyncException(GarminSyncError.networkFailed);
        }
        builder.add(chunk);
      }
      return builder.takeBytes();
    } on _UnauthorizedResponse {
      rethrow;
    } on GarminSyncException {
      rethrow;
    } catch (_) {
      throw const GarminSyncException(GarminSyncError.networkFailed);
    } finally {
      client.close(force: true);
    }
  }

  Uri _resolve(String path, {Map<String, String>? queryParameters}) {
    final resolved = _baseUri.replace(
      path: path,
      queryParameters: queryParameters,
    );
    final isLocalHttp =
        allowInsecureLocalhost &&
        resolved.scheme == 'http' &&
        (resolved.host == '127.0.0.1' || resolved.host == 'localhost');
    if (resolved.scheme != 'https' && !isLocalHttp) {
      throw const GarminSyncException(GarminSyncError.networkFailed);
    }
    return resolved;
  }

  static String? _parseTokenBody(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final raw =
              decoded['access_token'] ??
              decoded['accessToken'] ??
              decoded['token'];
          if (raw is String && raw.trim().isNotEmpty) return raw.trim();
        }
      } catch (_) {
        return null;
      }
      return null;
    }
    return trimmed;
  }
}

class _UnauthorizedResponse implements Exception {
  const _UnauthorizedResponse();
}
