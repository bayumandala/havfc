import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/domain/models/app_update.dart';
import 'package:havfc/providers.dart' show installedAppVersionProvider;
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  test(
    'exposes the installed version independently of release checks',
    () async {
      PackageInfo.setMockInitialValues(
        appName: 'Havfc',
        packageName: 'com.havlabs.havfc',
        version: '1.2.3',
        buildNumber: '45',
        buildSignature: '',
      );
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(await container.read(installedAppVersionProvider.future), '1.2.3');
    },
  );

  group('compareAppVersions', () {
    test('handles tag prefixes and numeric ordering', () {
      expect(compareAppVersions('V1.10.0', 'v1.9.9'), greaterThan(0));
      expect(compareAppVersions('v1.2.9', 'V1.3.0'), lessThan(0));
    });

    test('orders prereleases and ignores build metadata', () {
      expect(compareAppVersions('1.0.0-rc.2', '1.0.0-rc.10'), lessThan(0));
      expect(compareAppVersions('1.0.0-rc.10', '1.0.0'), lessThan(0));
      expect(compareAppVersions('v1.0.0+1', '1.0.0+100'), 0);
    });

    test('rejects malformed versions', () {
      for (final version in ['latest', '1.02.0', '1.0.0-rc.01']) {
        expect(
          () => compareAppVersions(version, '1.0.0'),
          throwsFormatException,
        );
      }
    });
  });

  group('AppUpdateRelease.fromJson', () {
    const releaseUrl =
        'https://github.com/bayumandala/havfc/releases/tag/v2.0.0';
    const apkUrl =
        'https://github.com/bayumandala/havfc/releases/download/v2.0.0/havfc.apk';
    final json = <String, dynamic>{
      'tag_name': 'v2.0.0',
      'html_url': releaseUrl,
      'body': 'Release notes',
      'draft': false,
      'prerelease': false,
    };

    test('selects the first APK and preserves the release page and notes', () {
      final release = AppUpdateRelease.fromJson({
        ...json,
        'assets': [
          {
            'name': 'source.zip',
            'browser_download_url': 'https://example.com/source.zip',
          },
          {'name': 'havfc.APK', 'browser_download_url': apkUrl},
          {
            'name': 'havfc-alt.apk',
            'browser_download_url': 'https://example.com/alt.apk',
          },
        ],
      })!;
      expect(release.version, '2.0.0');
      expect(release.apkUrl, Uri.parse(apkUrl));
      expect(release.releaseUrl, Uri.parse(releaseUrl));
      expect(release.notes, 'Release notes');
    });

    test('ignores draft and prerelease entries', () {
      expect(AppUpdateRelease.fromJson({...json, 'draft': true}), isNull);
      expect(AppUpdateRelease.fromJson({...json, 'prerelease': true}), isNull);
    });

    test('falls back to the release page without an HTTPS APK', () {
      final release = AppUpdateRelease.fromJson({
        ...json,
        'body': '',
        'assets': [
          {
            'name': 'havfc.apk',
            'browser_download_url': 'http://example.com/havfc.apk',
          },
        ],
      })!;
      expect(release.apkUrl, isNull);
      expect(release.releaseUrl, Uri.parse(releaseUrl));
      expect(release.notes, isNull);
      expect(AppUpdateRelease.fromJson(json)!.apkUrl, isNull);
    });

    test('rejects malformed release metadata', () {
      expect(
        () => AppUpdateRelease.fromJson({...json, 'tag_name': null}),
        throwsFormatException,
      );
      expect(
        () => AppUpdateRelease.fromJson({...json, 'html_url': 'invalid'}),
        throwsFormatException,
      );
    });
  });
}
