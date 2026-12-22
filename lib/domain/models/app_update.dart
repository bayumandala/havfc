import 'package:pub_semver/pub_semver.dart';

const _number = r'(?:0|[1-9][0-9]*)';
const _preReleaseId = '(?:$_number|[0-9]*[A-Za-z-][0-9A-Za-z-]*)';
final _semVer = RegExp(
  '^$_number\\.$_number\\.$_number'
  '(?:-$_preReleaseId(?:\\.$_preReleaseId)*)?'
  r'(?:\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$',
);

int compareAppVersions(String left, String right) =>
    _parseVersion(left).compareTo(_parseVersion(right));

Version _parseVersion(String value) {
  final version = value.replaceFirst(RegExp(r'^[vV]'), '');
  if (!_semVer.hasMatch(version)) {
    throw FormatException('Invalid app version', value);
  }
  final parsed = Version.parse(version);
  return Version(
    parsed.major,
    parsed.minor,
    parsed.patch,
    pre: parsed.preRelease.isEmpty ? null : parsed.preRelease.join('.'),
  );
}

class AppUpdateRelease {
  const AppUpdateRelease({
    required this.version,
    required this.releaseUrl,
    this.apkUrl,
    this.notes,
  });

  final String version;
  final Uri releaseUrl;
  final Uri? apkUrl;
  final String? notes;

  static AppUpdateRelease? fromJson(Map<String, dynamic> json) {
    if (json['draft'] == true || json['prerelease'] == true) return null;

    final tag = json['tag_name'];
    final releaseUrl = _httpsUri(json['html_url']);
    if (tag is! String || releaseUrl == null) {
      throw const FormatException('Invalid GitHub release');
    }
    final version = tag.replaceFirst(RegExp(r'^[vV]'), '');
    _parseVersion(tag);

    Uri? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = asset['name'];
        if (name is String && name.toLowerCase().endsWith('.apk')) {
          apkUrl = _httpsUri(asset['browser_download_url']);
          break;
        }
      }
    }

    final notes = json['body'];
    return AppUpdateRelease(
      version: version,
      releaseUrl: releaseUrl,
      apkUrl: apkUrl,
      notes: notes is String && notes.trim().isNotEmpty ? notes : null,
    );
  }

  static Uri? _httpsUri(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }
}

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  readyToInstall,
  installing,
  error,
}

enum AppUpdateError {
  checkFailed,
  downloadFailed,
  apkTooLarge,
  browserUnavailable,
  installPermissionDenied,
  installFailed,
}

class AppUpdateState {
  const AppUpdateState(this.status, {this.release, this.progress, this.error});

  final AppUpdateStatus status;
  final AppUpdateRelease? release;
  final double? progress;
  final AppUpdateError? error;
}
