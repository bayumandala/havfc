import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models/app_update.dart';

class AppUpdateService {
  static final _latestRelease = Uri.parse(
    'https://api.github.com/repos/bayumandala/havfc/releases/latest',
  );
  static const _timeout = Duration(seconds: 30);
  static const _maxApkBytes = 100000000;
  static const _channel = MethodChannel('com.havlabs.havfc/app_update');

  bool get canInstallApk => Platform.isAndroid;

  Future<String> installedVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  Future<AppUpdateRelease?> check() async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final response = await _get(client, _latestRelease);
      final body = await utf8.decoder.bind(response.timeout(_timeout)).join();
      final release = AppUpdateRelease.fromJson(
        jsonDecode(body) as Map<String, dynamic>,
      );
      if (release == null) return null;
      return compareAppVersions(release.version, await installedVersion()) > 0
          ? release
          : null;
    } finally {
      client.close(force: true);
    }
  }

  Future<Directory> _cacheDirectory() async =>
      Directory(p.join((await getTemporaryDirectory()).path, 'updates'));

  Future<void> cleanCache() async {
    final directory = await _cacheDirectory();
    if (await directory.exists()) await directory.delete(recursive: true);
  }

  Future<String> download(Uri url, ValueNotifier<double?> progress) async {
    await cleanCache();
    final directory = await (await _cacheDirectory()).create();
    final partial = File(p.join(directory.path, 'update.apk.part'));
    final client = HttpClient()
      ..connectionTimeout = _timeout
      ..autoUncompress = false;
    try {
      final response = await _get(client, url);
      final total = response.contentLength;
      if (total > _maxApkBytes) throw AppUpdateError.apkTooLarge;

      final file = await partial.open(mode: FileMode.write);
      try {
        var received = 0;
        var lastPercent = 0;
        progress.value = total > 0 ? 0 : null;
        await for (final chunk in response.timeout(_timeout)) {
          received += chunk.length;
          if (received > _maxApkBytes) throw AppUpdateError.apkTooLarge;
          await file.writeFrom(chunk);
          if (total > 0) {
            final percent = received * 100 ~/ total;
            if (percent > lastPercent) {
              lastPercent = percent;
              progress.value = (received / total).clamp(0.0, 1.0);
            }
          }
        }
        if (received == 0 || (total >= 0 && total != received)) {
          throw const HttpException('Incomplete APK download');
        }
      } finally {
        await file.close();
      }
      return (await partial.rename(p.join(directory.path, 'update.apk'))).path;
    } finally {
      client.close(force: true);
      if (await partial.exists()) await partial.delete();
    }
  }

  Future<void> openRelease(Uri url) async {
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw AppUpdateError.browserUnavailable;
    }
  }

  Future<void> installApk(String path) async {
    final result = await _channel.invokeMethod<String>('installApk', {
      'path': path,
    });
    if (result == 'permissionDenied') {
      throw AppUpdateError.installPermissionDenied;
    }
    if (result != 'launched') throw AppUpdateError.installFailed;
  }

  Future<HttpClientResponse> _get(HttpClient client, Uri uri) async {
    for (var redirects = 0; redirects <= 5; redirects++) {
      if (uri.scheme != 'https' || uri.host.isEmpty) {
        throw HttpException('Expected an HTTPS URL', uri: uri);
      }
      final request = await client.getUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == HttpStatus.ok) return response;
      final location = response.headers.value(HttpHeaders.locationHeader);
      if (!response.isRedirect || location == null || redirects == 5) {
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }
      await response.drain<void>().timeout(_timeout);
      uri = uri.resolve(location);
    }
    throw StateError('Too many redirects');
  }
}
