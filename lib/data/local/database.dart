import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

@DataClassName('Venue')
class Venues extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant('local'))();
  TextColumn get name => text()();
  TextColumn get format => text()();
  RealColumn get lengthM => real()();
  RealColumn get widthM => real()();

  /// JSON: [[lat, lon] x4] in order TL, TR, BR, BL.
  TextColumn get cornersJson => text()();
  RealColumn get centerLat => real()();
  RealColumn get centerLon => real()();
  TextColumn get syncStatus =>
      text().nullable().withDefault(const Constant('pending_upload'))();
  TextColumn get editTimestamp => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('Match')
class Matches extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().withDefault(const Constant('local'))();
  TextColumn get venueId => text().nullable()();
  TextColumn get attackDirection =>
      text().withDefault(const Constant('right'))();
  DateTimeColumn get playedAt => dateTime()();
  TextColumn get title => text()();
  TextColumn get position => text().withDefault(const Constant(''))();
  IntColumn get scoreFor => integer().withDefault(const Constant(0))();
  IntColumn get scoreAgainst => integer().withDefault(const Constant(0))();
  IntColumn get goals => integer().withDefault(const Constant(0))();
  IntColumn get assists => integer().withDefault(const Constant(0))();
  RealColumn get rating => real().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  IntColumn get durationSec => integer().withDefault(const Constant(0))();
  TextColumn get halfSplitJson => text().nullable()();
  RealColumn get totalDistanceM => real().withDefault(const Constant(0))();
  RealColumn get topSpeedKmh => real().withDefault(const Constant(0))();
  IntColumn get sprintCount => integer().withDefault(const Constant(0))();
  IntColumn get avgHr => integer().nullable()();
  IntColumn get maxHr => integer().nullable()();
  RealColumn get workRateMpm => real().withDefault(const Constant(0))();
  TextColumn get metricsJson => text().withDefault(const Constant('{}'))();
  TextColumn get rawFilePath => text().nullable()();
  TextColumn get externalId => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('pending_upload'))();
  TextColumn get editTimestamp => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class UserProfiles extends Table {
  TextColumn get userId => text()();
  TextColumn get email => text().nullable()();
  TextColumn get displayName => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get syncStatus =>
      text().withDefault(const Constant('pending_upload'))();
  TextColumn get editTimestamp => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

@DriftDatabase(tables: [Venues, Matches, UserProfiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'havfc'));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(matches, matches.attackDirection);
      }
      if (from < 3) {
        await m.addColumn(venues, venues.syncStatus);
        await m.addColumn(venues, venues.editTimestamp);
        await m.addColumn(matches, matches.editTimestamp);
        await m.createTable(userProfiles);
      }
      if (from < 4) {
        await m.addColumn(matches, matches.externalId);
      }
    },
  );
}
