import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/services/analytics_engine.dart';
import 'core_providers.dart';

class AppSettings {
  final double sprintThresholdKmh;
  final double maxHr;

  const AppSettings({this.sprintThresholdKmh = 25.2, this.maxHr = 190});

  AnalyticsConfig get analytics =>
      AnalyticsConfig(sprintThresholdKmh: sprintThresholdKmh, maxHr: maxHr);

  AppSettings copyWith({double? sprintThresholdKmh, double? maxHr}) =>
      AppSettings(
        sprintThresholdKmh: sprintThresholdKmh ?? this.sprintThresholdKmh,
        maxHr: maxHr ?? this.maxHr,
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _kSprint = 'sprint_threshold_kmh';
  static const _kMaxHr = 'max_hr';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      sprintThresholdKmh:
          prefs.getDouble(_kSprint) ?? const AppSettings().sprintThresholdKmh,
      maxHr: prefs.getDouble(_kMaxHr) ?? const AppSettings().maxHr,
    );
  }

  void setSprintThreshold(double kmh) {
    ref.read(sharedPreferencesProvider).setDouble(_kSprint, kmh);
    state = state.copyWith(sprintThresholdKmh: kmh);
  }

  void setMaxHr(double bpm) {
    ref.read(sharedPreferencesProvider).setDouble(_kMaxHr, bpm);
    state = state.copyWith(maxHr: bpm);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
