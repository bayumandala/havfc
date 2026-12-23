import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models/intervals_sync.dart';

class IntervalsService {
  IntervalsService({Uri? baseUri, this.allowInsecureLocalhost = false})
    : _baseUri = baseUri ?? Uri.parse('https://intervals.icu');

  static final Uri settingsUrl = Uri.parse('https://intervals.icu/settings');
  static const _timeout = Duration(seconds: 30);
  static const _maxDownloadBytes = 25000000;
  static const _activityFields =
      'id,name,type,start_date,start_date_local,moving_time,elapsed_time,'
      'distance,average_heartrate,source';

  final Uri _baseUri;
  final bool allowInsecureLocalhost;

  Future<void> openSettingsPage() async {
    if (!await launchUrl(settingsUrl, mode: LaunchMode.externalApplication)) {
      throw const IntervalsSyncException(IntervalsSyncError.browserUnavailable);
    }
  }

  Future<void> validateKey(String apiKey) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      throw const IntervalsSyncException(IntervalsSyncError.invalidKey);
    }
    final uri = _resolve('/api/v1/athlete/0');
    await _authorizedGetBytes(trimmed, uri);
  }

  Future<List<IntervalsActivitySummary>> fetchActivities(
    String apiKey, {
    required DateTime oldestUtc,
    required DateTime newestUtc,
  }) async {
    final uri = _resolve(
      '/api/v1/athlete/0/activities',
      queryParameters: {
        'oldest': formatDateParam(oldestUtc),
        'newest': formatDateParam(newestUtc),
        'fields': _activityFields,
      },
    );
    final bytes = await _authorizedGetBytes(apiKey, uri);
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! List) {
        throw const FormatException('Unexpected activities payload');
      }
      final items = <IntervalsActivitySummary>[];
      for (final entry in decoded) {
        if (entry is Map) {
          final parsed = IntervalsActivitySummary.fromJson(
            Map<String, dynamic>.from(entry),
          );
          if (parsed != null) items.add(parsed);
        }
      }
      items.sort((a, b) => b.startTimeUtc.compareTo(a.startTimeUtc));
      return items;
    } on IntervalsSyncException {
      rethrow;
    } catch (_) {
      throw const IntervalsSyncException(IntervalsSyncError.parseFailed);
    }
  }

  Future<Uint8List> downloadActivityFit(
    String apiKey,
    String activityId,
  ) async {
    final encodedId = Uri.encodeComponent(activityId.trim());
    final uri = _resolve('/api/v1/activity/$encodedId/fit-file');
    final bytes = await _authorizedGetBytes(apiKey, uri);
    return extractFitBytes(bytes);
  }

  static String formatDateParam(DateTime utcDate) {
    final d = utcDate.toUtc();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static Uint8List extractFitBytes(Uint8List rawBytes) {
    if (rawBytes.isEmpty) {
      throw const IntervalsSyncException(IntervalsSyncError.emptyFile);
    }
    // GZip magic bytes: 0x1F 0x8B
    if (rawBytes.length >= 2 && rawBytes[0] == 0x1F && rawBytes[1] == 0x8B) {
      try {
        final decoded = GZipDecoder().decodeBytes(rawBytes);
        if (decoded.isEmpty) {
          throw const IntervalsSyncException(IntervalsSyncError.emptyFile);
        }
        return Uint8List.fromList(decoded);
      } on IntervalsSyncException {
        rethrow;
      } catch (_) {
        throw const IntervalsSyncException(IntervalsSyncError.emptyFile);
      }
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
        throw const IntervalsSyncException(IntervalsSyncError.emptyFile);
      }
      throw const IntervalsSyncException(IntervalsSyncError.emptyFile);
    }
    return rawBytes;
  }

  Future<Uint8List> _authorizedGetBytes(String apiKey, Uri uri) async {
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      throw const IntervalsSyncException(IntervalsSyncError.invalidKey);
    }
    final basicAuth = 'Basic ${base64Encode(utf8.encode('API_KEY:$trimmed'))}';
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.authorizationHeader, basicAuth);
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == HttpStatus.unauthorized ||
          response.statusCode == HttpStatus.forbidden) {
        await response.drain<void>().timeout(_timeout);
        throw const IntervalsSyncException(IntervalsSyncError.invalidKey);
      }
      if (response.statusCode == HttpStatus.tooManyRequests) {
        await response.drain<void>().timeout(_timeout);
        throw const IntervalsSyncException(IntervalsSyncError.rateLimited);
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().timeout(_timeout);
        throw const IntervalsSyncException(IntervalsSyncError.networkFailed);
      }
      if (response.contentLength > _maxDownloadBytes) {
        await response.drain<void>().timeout(_timeout);
        throw const IntervalsSyncException(IntervalsSyncError.networkFailed);
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(_timeout)) {
        if (builder.length + chunk.length > _maxDownloadBytes) {
          throw const IntervalsSyncException(IntervalsSyncError.networkFailed);
        }
        builder.add(chunk);
      }
      return builder.takeBytes();
    } on IntervalsSyncException {
      rethrow;
    } catch (_) {
      throw const IntervalsSyncException(IntervalsSyncError.networkFailed);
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
      throw const IntervalsSyncException(IntervalsSyncError.networkFailed);
    }
    return resolved;
  }
}
