import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/database.dart';
import 'core_providers.dart';
import '../data/local/match_store.dart';
import '../data/repository.dart';
import '../domain/models/match_metrics.dart';
import '../domain/services/analytics_engine.dart';
import '../domain/services/pitch_calibrator.dart';
import '../domain/services/pitch_display.dart';
import '../domain/services/track_interpolation.dart';

/// Recomputes metrics after split/config changes and returns fresh metrics.
Future<MatchMetrics?> recomputeMatchInPlace(
  HavfcRepository repo,
  Match match, {
  required SplitConfig splits,
  required AnalyticsConfig config,
}) async {
  final cache = await loadCache(repo, match.id);
  if (cache == null) return null;
  Venue? venue;
  if (match.venueId != null) {
    venue = await repo.venueById(match.venueId!);
  }
  await repo.recomputeMatch(
    match,
    cache,
    venue,
    splits: splits,
    config: config,
  );
  final fresh = await repo.matchById(match.id);
  if (fresh == null) return null;
  return metricsFromMatch(fresh);
}

MatchMetrics? metricsFromMatch(Match m) {
  try {
    return MatchMetrics.fromJson(
      Map<String, dynamic>.from(jsonDecode(m.metricsJson) as Map),
    );
  } catch (_) {
    return null;
  }
}

/// Persisted half split for [match], falling back to a no-gap midpoint.
SplitConfig splitForMatch(Match match, double maxT) {
  if (match.halfSplitJson != null) {
    try {
      return SplitConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(match.halfSplitJson!) as Map),
      );
    } catch (_) {
      // Fall through to the default split.
    }
  }
  return SplitConfig.noGap(maxT);
}

/// Loads parsed points + KDE grid cache for a match.
Future<TrackCache?> loadCache(HavfcRepository repo, String matchId) =>
    repo.store.loadTrackCache(matchId);

/// Derived positions for the GPS map, including estimated positions.
final gpsPlotPointsProvider = Provider.autoDispose
    .family<List<DisplayTrackPoint>, TrackCache>((ref, cache) {
      return interpolateTrackForDisplay(cache.points);
    });

/// Derived positions for 2D replay, using only sources with pitch coordinates.
final replayPointsProvider = Provider.autoDispose
    .family<List<DisplayTrackPoint>, TrackCache>((ref, cache) {
      final projected = cache.points
          .where((point) => point.x != null && point.y != null)
          .toList();
      return interpolateTrackForDisplay(projected);
    });

/// One set of in-pitch display data shared by the screen and PNG export.
final pitchDisplayProvider = Provider.autoDispose
    .family<PitchDisplayData?, ({TrackCache cache, Venue venue})>((ref, input) {
      final projection = VenueCorners.fromVenue(input.venue).homography;
      if (projection == null) return null;
      final points = ref.watch(gpsPlotPointsProvider(input.cache));
      return buildPitchDisplay(points, projection);
    });

final replayTelemetryProvider = Provider.autoDispose
    .family<ReplayTelemetry, TrackCache>((ref, cache) {
      return ReplayTelemetry(cache.points);
    });

final thumbnailProvider = FutureProvider.autoDispose.family<TrackCache?, Match>(
  (ref, match) async {
    if (match.venueId == null) return null;
    return loadCache(ref.watch(repositoryProvider), match.id);
  },
);

/// Keep projection and KDE work independent of paint mode and editor rebuilds.
final periodPitchProvider = Provider.autoDispose
    .family<
      PitchDisplayData?,
      ({TrackCache cache, Venue venue, Match match, PitchPeriod period})
    >((ref, input) {
      if (input.cache.points.isEmpty) return null;
      final pitch = ref.watch(
        pitchDisplayProvider((cache: input.cache, venue: input.venue)),
      );
      if (pitch == null) return null;
      final split = splitForMatch(input.match, input.cache.points.last.t);
      if (input.period == PitchPeriod.all &&
          split.firstHalfEndSec == split.secondHalfStartSec) {
        return pitch;
      }
      return pitch.during(split, input.period);
    });
