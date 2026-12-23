// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $VenuesTable extends Venues with TableInfo<$VenuesTable, Venue> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VenuesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('local'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lengthMMeta = const VerificationMeta(
    'lengthM',
  );
  @override
  late final GeneratedColumn<double> lengthM = GeneratedColumn<double>(
    'length_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _widthMMeta = const VerificationMeta('widthM');
  @override
  late final GeneratedColumn<double> widthM = GeneratedColumn<double>(
    'width_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cornersJsonMeta = const VerificationMeta(
    'cornersJson',
  );
  @override
  late final GeneratedColumn<String> cornersJson = GeneratedColumn<String>(
    'corners_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centerLatMeta = const VerificationMeta(
    'centerLat',
  );
  @override
  late final GeneratedColumn<double> centerLat = GeneratedColumn<double>(
    'center_lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centerLonMeta = const VerificationMeta(
    'centerLon',
  );
  @override
  late final GeneratedColumn<double> centerLon = GeneratedColumn<double>(
    'center_lon',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending_upload'),
  );
  static const VerificationMeta _editTimestampMeta = const VerificationMeta(
    'editTimestamp',
  );
  @override
  late final GeneratedColumn<String> editTimestamp = GeneratedColumn<String>(
    'edit_timestamp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    name,
    format,
    lengthM,
    widthM,
    cornersJson,
    centerLat,
    centerLon,
    syncStatus,
    editTimestamp,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'venues';
  @override
  VerificationContext validateIntegrity(
    Insertable<Venue> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('length_m')) {
      context.handle(
        _lengthMMeta,
        lengthM.isAcceptableOrUnknown(data['length_m']!, _lengthMMeta),
      );
    } else if (isInserting) {
      context.missing(_lengthMMeta);
    }
    if (data.containsKey('width_m')) {
      context.handle(
        _widthMMeta,
        widthM.isAcceptableOrUnknown(data['width_m']!, _widthMMeta),
      );
    } else if (isInserting) {
      context.missing(_widthMMeta);
    }
    if (data.containsKey('corners_json')) {
      context.handle(
        _cornersJsonMeta,
        cornersJson.isAcceptableOrUnknown(
          data['corners_json']!,
          _cornersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cornersJsonMeta);
    }
    if (data.containsKey('center_lat')) {
      context.handle(
        _centerLatMeta,
        centerLat.isAcceptableOrUnknown(data['center_lat']!, _centerLatMeta),
      );
    } else if (isInserting) {
      context.missing(_centerLatMeta);
    }
    if (data.containsKey('center_lon')) {
      context.handle(
        _centerLonMeta,
        centerLon.isAcceptableOrUnknown(data['center_lon']!, _centerLonMeta),
      );
    } else if (isInserting) {
      context.missing(_centerLonMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('edit_timestamp')) {
      context.handle(
        _editTimestampMeta,
        editTimestamp.isAcceptableOrUnknown(
          data['edit_timestamp']!,
          _editTimestampMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Venue map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Venue(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      lengthM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}length_m'],
      )!,
      widthM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width_m'],
      )!,
      cornersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}corners_json'],
      )!,
      centerLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_lat'],
      )!,
      centerLon: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}center_lon'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      ),
      editTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edit_timestamp'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $VenuesTable createAlias(String alias) {
    return $VenuesTable(attachedDatabase, alias);
  }
}

class Venue extends DataClass implements Insertable<Venue> {
  final String id;
  final String userId;
  final String name;
  final String format;
  final double lengthM;
  final double widthM;

  /// JSON: [[lat, lon] x4] in order TL, TR, BR, BL.
  final String cornersJson;
  final double centerLat;
  final double centerLon;
  final String? syncStatus;
  final String? editTimestamp;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const Venue({
    required this.id,
    required this.userId,
    required this.name,
    required this.format,
    required this.lengthM,
    required this.widthM,
    required this.cornersJson,
    required this.centerLat,
    required this.centerLon,
    this.syncStatus,
    this.editTimestamp,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    map['name'] = Variable<String>(name);
    map['format'] = Variable<String>(format);
    map['length_m'] = Variable<double>(lengthM);
    map['width_m'] = Variable<double>(widthM);
    map['corners_json'] = Variable<String>(cornersJson);
    map['center_lat'] = Variable<double>(centerLat);
    map['center_lon'] = Variable<double>(centerLon);
    if (!nullToAbsent || syncStatus != null) {
      map['sync_status'] = Variable<String>(syncStatus);
    }
    if (!nullToAbsent || editTimestamp != null) {
      map['edit_timestamp'] = Variable<String>(editTimestamp);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  VenuesCompanion toCompanion(bool nullToAbsent) {
    return VenuesCompanion(
      id: Value(id),
      userId: Value(userId),
      name: Value(name),
      format: Value(format),
      lengthM: Value(lengthM),
      widthM: Value(widthM),
      cornersJson: Value(cornersJson),
      centerLat: Value(centerLat),
      centerLon: Value(centerLon),
      syncStatus: syncStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(syncStatus),
      editTimestamp: editTimestamp == null && nullToAbsent
          ? const Value.absent()
          : Value(editTimestamp),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Venue.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Venue(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      name: serializer.fromJson<String>(json['name']),
      format: serializer.fromJson<String>(json['format']),
      lengthM: serializer.fromJson<double>(json['lengthM']),
      widthM: serializer.fromJson<double>(json['widthM']),
      cornersJson: serializer.fromJson<String>(json['cornersJson']),
      centerLat: serializer.fromJson<double>(json['centerLat']),
      centerLon: serializer.fromJson<double>(json['centerLon']),
      syncStatus: serializer.fromJson<String?>(json['syncStatus']),
      editTimestamp: serializer.fromJson<String?>(json['editTimestamp']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'name': serializer.toJson<String>(name),
      'format': serializer.toJson<String>(format),
      'lengthM': serializer.toJson<double>(lengthM),
      'widthM': serializer.toJson<double>(widthM),
      'cornersJson': serializer.toJson<String>(cornersJson),
      'centerLat': serializer.toJson<double>(centerLat),
      'centerLon': serializer.toJson<double>(centerLon),
      'syncStatus': serializer.toJson<String?>(syncStatus),
      'editTimestamp': serializer.toJson<String?>(editTimestamp),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  Venue copyWith({
    String? id,
    String? userId,
    String? name,
    String? format,
    double? lengthM,
    double? widthM,
    String? cornersJson,
    double? centerLat,
    double? centerLon,
    Value<String?> syncStatus = const Value.absent(),
    Value<String?> editTimestamp = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => Venue(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    name: name ?? this.name,
    format: format ?? this.format,
    lengthM: lengthM ?? this.lengthM,
    widthM: widthM ?? this.widthM,
    cornersJson: cornersJson ?? this.cornersJson,
    centerLat: centerLat ?? this.centerLat,
    centerLon: centerLon ?? this.centerLon,
    syncStatus: syncStatus.present ? syncStatus.value : this.syncStatus,
    editTimestamp: editTimestamp.present
        ? editTimestamp.value
        : this.editTimestamp,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  Venue copyWithCompanion(VenuesCompanion data) {
    return Venue(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      name: data.name.present ? data.name.value : this.name,
      format: data.format.present ? data.format.value : this.format,
      lengthM: data.lengthM.present ? data.lengthM.value : this.lengthM,
      widthM: data.widthM.present ? data.widthM.value : this.widthM,
      cornersJson: data.cornersJson.present
          ? data.cornersJson.value
          : this.cornersJson,
      centerLat: data.centerLat.present ? data.centerLat.value : this.centerLat,
      centerLon: data.centerLon.present ? data.centerLon.value : this.centerLon,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      editTimestamp: data.editTimestamp.present
          ? data.editTimestamp.value
          : this.editTimestamp,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Venue(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('format: $format, ')
          ..write('lengthM: $lengthM, ')
          ..write('widthM: $widthM, ')
          ..write('cornersJson: $cornersJson, ')
          ..write('centerLat: $centerLat, ')
          ..write('centerLon: $centerLon, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    name,
    format,
    lengthM,
    widthM,
    cornersJson,
    centerLat,
    centerLon,
    syncStatus,
    editTimestamp,
    updatedAt,
    deletedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Venue &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.name == this.name &&
          other.format == this.format &&
          other.lengthM == this.lengthM &&
          other.widthM == this.widthM &&
          other.cornersJson == this.cornersJson &&
          other.centerLat == this.centerLat &&
          other.centerLon == this.centerLon &&
          other.syncStatus == this.syncStatus &&
          other.editTimestamp == this.editTimestamp &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class VenuesCompanion extends UpdateCompanion<Venue> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String> name;
  final Value<String> format;
  final Value<double> lengthM;
  final Value<double> widthM;
  final Value<String> cornersJson;
  final Value<double> centerLat;
  final Value<double> centerLon;
  final Value<String?> syncStatus;
  final Value<String?> editTimestamp;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const VenuesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.name = const Value.absent(),
    this.format = const Value.absent(),
    this.lengthM = const Value.absent(),
    this.widthM = const Value.absent(),
    this.cornersJson = const Value.absent(),
    this.centerLat = const Value.absent(),
    this.centerLon = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VenuesCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    required String name,
    required String format,
    required double lengthM,
    required double widthM,
    required String cornersJson,
    required double centerLat,
    required double centerLon,
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       format = Value(format),
       lengthM = Value(lengthM),
       widthM = Value(widthM),
       cornersJson = Value(cornersJson),
       centerLat = Value(centerLat),
       centerLon = Value(centerLon),
       updatedAt = Value(updatedAt);
  static Insertable<Venue> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? name,
    Expression<String>? format,
    Expression<double>? lengthM,
    Expression<double>? widthM,
    Expression<String>? cornersJson,
    Expression<double>? centerLat,
    Expression<double>? centerLon,
    Expression<String>? syncStatus,
    Expression<String>? editTimestamp,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (name != null) 'name': name,
      if (format != null) 'format': format,
      if (lengthM != null) 'length_m': lengthM,
      if (widthM != null) 'width_m': widthM,
      if (cornersJson != null) 'corners_json': cornersJson,
      if (centerLat != null) 'center_lat': centerLat,
      if (centerLon != null) 'center_lon': centerLon,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (editTimestamp != null) 'edit_timestamp': editTimestamp,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VenuesCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String>? name,
    Value<String>? format,
    Value<double>? lengthM,
    Value<double>? widthM,
    Value<String>? cornersJson,
    Value<double>? centerLat,
    Value<double>? centerLon,
    Value<String?>? syncStatus,
    Value<String?>? editTimestamp,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return VenuesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      format: format ?? this.format,
      lengthM: lengthM ?? this.lengthM,
      widthM: widthM ?? this.widthM,
      cornersJson: cornersJson ?? this.cornersJson,
      centerLat: centerLat ?? this.centerLat,
      centerLon: centerLon ?? this.centerLon,
      syncStatus: syncStatus ?? this.syncStatus,
      editTimestamp: editTimestamp ?? this.editTimestamp,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (lengthM.present) {
      map['length_m'] = Variable<double>(lengthM.value);
    }
    if (widthM.present) {
      map['width_m'] = Variable<double>(widthM.value);
    }
    if (cornersJson.present) {
      map['corners_json'] = Variable<String>(cornersJson.value);
    }
    if (centerLat.present) {
      map['center_lat'] = Variable<double>(centerLat.value);
    }
    if (centerLon.present) {
      map['center_lon'] = Variable<double>(centerLon.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (editTimestamp.present) {
      map['edit_timestamp'] = Variable<String>(editTimestamp.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VenuesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('name: $name, ')
          ..write('format: $format, ')
          ..write('lengthM: $lengthM, ')
          ..write('widthM: $widthM, ')
          ..write('cornersJson: $cornersJson, ')
          ..write('centerLat: $centerLat, ')
          ..write('centerLon: $centerLon, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MatchesTable extends Matches with TableInfo<$MatchesTable, Match> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('local'),
  );
  static const VerificationMeta _venueIdMeta = const VerificationMeta(
    'venueId',
  );
  @override
  late final GeneratedColumn<String> venueId = GeneratedColumn<String>(
    'venue_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attackDirectionMeta = const VerificationMeta(
    'attackDirection',
  );
  @override
  late final GeneratedColumn<String> attackDirection = GeneratedColumn<String>(
    'attack_direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('right'),
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<DateTime> playedAt = GeneratedColumn<DateTime>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<String> position = GeneratedColumn<String>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scoreForMeta = const VerificationMeta(
    'scoreFor',
  );
  @override
  late final GeneratedColumn<int> scoreFor = GeneratedColumn<int>(
    'score_for',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoreAgainstMeta = const VerificationMeta(
    'scoreAgainst',
  );
  @override
  late final GeneratedColumn<int> scoreAgainst = GeneratedColumn<int>(
    'score_against',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _goalsMeta = const VerificationMeta('goals');
  @override
  late final GeneratedColumn<int> goals = GeneratedColumn<int>(
    'goals',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _assistsMeta = const VerificationMeta(
    'assists',
  );
  @override
  late final GeneratedColumn<int> assists = GeneratedColumn<int>(
    'assists',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _durationSecMeta = const VerificationMeta(
    'durationSec',
  );
  @override
  late final GeneratedColumn<int> durationSec = GeneratedColumn<int>(
    'duration_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _halfSplitJsonMeta = const VerificationMeta(
    'halfSplitJson',
  );
  @override
  late final GeneratedColumn<String> halfSplitJson = GeneratedColumn<String>(
    'half_split_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalDistanceMMeta = const VerificationMeta(
    'totalDistanceM',
  );
  @override
  late final GeneratedColumn<double> totalDistanceM = GeneratedColumn<double>(
    'total_distance_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _topSpeedKmhMeta = const VerificationMeta(
    'topSpeedKmh',
  );
  @override
  late final GeneratedColumn<double> topSpeedKmh = GeneratedColumn<double>(
    'top_speed_kmh',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _sprintCountMeta = const VerificationMeta(
    'sprintCount',
  );
  @override
  late final GeneratedColumn<int> sprintCount = GeneratedColumn<int>(
    'sprint_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _avgHrMeta = const VerificationMeta('avgHr');
  @override
  late final GeneratedColumn<int> avgHr = GeneratedColumn<int>(
    'avg_hr',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxHrMeta = const VerificationMeta('maxHr');
  @override
  late final GeneratedColumn<int> maxHr = GeneratedColumn<int>(
    'max_hr',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workRateMpmMeta = const VerificationMeta(
    'workRateMpm',
  );
  @override
  late final GeneratedColumn<double> workRateMpm = GeneratedColumn<double>(
    'work_rate_mpm',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _metricsJsonMeta = const VerificationMeta(
    'metricsJson',
  );
  @override
  late final GeneratedColumn<String> metricsJson = GeneratedColumn<String>(
    'metrics_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _rawFilePathMeta = const VerificationMeta(
    'rawFilePath',
  );
  @override
  late final GeneratedColumn<String> rawFilePath = GeneratedColumn<String>(
    'raw_file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _externalIdMeta = const VerificationMeta(
    'externalId',
  );
  @override
  late final GeneratedColumn<String> externalId = GeneratedColumn<String>(
    'external_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending_upload'),
  );
  static const VerificationMeta _editTimestampMeta = const VerificationMeta(
    'editTimestamp',
  );
  @override
  late final GeneratedColumn<String> editTimestamp = GeneratedColumn<String>(
    'edit_timestamp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    venueId,
    attackDirection,
    playedAt,
    title,
    position,
    scoreFor,
    scoreAgainst,
    goals,
    assists,
    rating,
    notes,
    durationSec,
    halfSplitJson,
    totalDistanceM,
    topSpeedKmh,
    sprintCount,
    avgHr,
    maxHr,
    workRateMpm,
    metricsJson,
    rawFilePath,
    externalId,
    syncStatus,
    editTimestamp,
    updatedAt,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'matches';
  @override
  VerificationContext validateIntegrity(
    Insertable<Match> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('venue_id')) {
      context.handle(
        _venueIdMeta,
        venueId.isAcceptableOrUnknown(data['venue_id']!, _venueIdMeta),
      );
    }
    if (data.containsKey('attack_direction')) {
      context.handle(
        _attackDirectionMeta,
        attackDirection.isAcceptableOrUnknown(
          data['attack_direction']!,
          _attackDirectionMeta,
        ),
      );
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('score_for')) {
      context.handle(
        _scoreForMeta,
        scoreFor.isAcceptableOrUnknown(data['score_for']!, _scoreForMeta),
      );
    }
    if (data.containsKey('score_against')) {
      context.handle(
        _scoreAgainstMeta,
        scoreAgainst.isAcceptableOrUnknown(
          data['score_against']!,
          _scoreAgainstMeta,
        ),
      );
    }
    if (data.containsKey('goals')) {
      context.handle(
        _goalsMeta,
        goals.isAcceptableOrUnknown(data['goals']!, _goalsMeta),
      );
    }
    if (data.containsKey('assists')) {
      context.handle(
        _assistsMeta,
        assists.isAcceptableOrUnknown(data['assists']!, _assistsMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('duration_sec')) {
      context.handle(
        _durationSecMeta,
        durationSec.isAcceptableOrUnknown(
          data['duration_sec']!,
          _durationSecMeta,
        ),
      );
    }
    if (data.containsKey('half_split_json')) {
      context.handle(
        _halfSplitJsonMeta,
        halfSplitJson.isAcceptableOrUnknown(
          data['half_split_json']!,
          _halfSplitJsonMeta,
        ),
      );
    }
    if (data.containsKey('total_distance_m')) {
      context.handle(
        _totalDistanceMMeta,
        totalDistanceM.isAcceptableOrUnknown(
          data['total_distance_m']!,
          _totalDistanceMMeta,
        ),
      );
    }
    if (data.containsKey('top_speed_kmh')) {
      context.handle(
        _topSpeedKmhMeta,
        topSpeedKmh.isAcceptableOrUnknown(
          data['top_speed_kmh']!,
          _topSpeedKmhMeta,
        ),
      );
    }
    if (data.containsKey('sprint_count')) {
      context.handle(
        _sprintCountMeta,
        sprintCount.isAcceptableOrUnknown(
          data['sprint_count']!,
          _sprintCountMeta,
        ),
      );
    }
    if (data.containsKey('avg_hr')) {
      context.handle(
        _avgHrMeta,
        avgHr.isAcceptableOrUnknown(data['avg_hr']!, _avgHrMeta),
      );
    }
    if (data.containsKey('max_hr')) {
      context.handle(
        _maxHrMeta,
        maxHr.isAcceptableOrUnknown(data['max_hr']!, _maxHrMeta),
      );
    }
    if (data.containsKey('work_rate_mpm')) {
      context.handle(
        _workRateMpmMeta,
        workRateMpm.isAcceptableOrUnknown(
          data['work_rate_mpm']!,
          _workRateMpmMeta,
        ),
      );
    }
    if (data.containsKey('metrics_json')) {
      context.handle(
        _metricsJsonMeta,
        metricsJson.isAcceptableOrUnknown(
          data['metrics_json']!,
          _metricsJsonMeta,
        ),
      );
    }
    if (data.containsKey('raw_file_path')) {
      context.handle(
        _rawFilePathMeta,
        rawFilePath.isAcceptableOrUnknown(
          data['raw_file_path']!,
          _rawFilePathMeta,
        ),
      );
    }
    if (data.containsKey('external_id')) {
      context.handle(
        _externalIdMeta,
        externalId.isAcceptableOrUnknown(data['external_id']!, _externalIdMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('edit_timestamp')) {
      context.handle(
        _editTimestampMeta,
        editTimestamp.isAcceptableOrUnknown(
          data['edit_timestamp']!,
          _editTimestampMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Match map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Match(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      venueId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}venue_id'],
      ),
      attackDirection: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attack_direction'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}played_at'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}position'],
      )!,
      scoreFor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_for'],
      )!,
      scoreAgainst: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_against'],
      )!,
      goals: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goals'],
      )!,
      assists: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}assists'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      )!,
      durationSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_sec'],
      )!,
      halfSplitJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}half_split_json'],
      ),
      totalDistanceM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_distance_m'],
      )!,
      topSpeedKmh: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}top_speed_kmh'],
      )!,
      sprintCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sprint_count'],
      )!,
      avgHr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}avg_hr'],
      ),
      maxHr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_hr'],
      ),
      workRateMpm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}work_rate_mpm'],
      )!,
      metricsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metrics_json'],
      )!,
      rawFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_file_path'],
      ),
      externalId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}external_id'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      editTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edit_timestamp'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
    );
  }

  @override
  $MatchesTable createAlias(String alias) {
    return $MatchesTable(attachedDatabase, alias);
  }
}

class Match extends DataClass implements Insertable<Match> {
  final String id;
  final String userId;
  final String? venueId;
  final String attackDirection;
  final DateTime playedAt;
  final String title;
  final String position;
  final int scoreFor;
  final int scoreAgainst;
  final int goals;
  final int assists;
  final double? rating;
  final String notes;
  final int durationSec;
  final String? halfSplitJson;
  final double totalDistanceM;
  final double topSpeedKmh;
  final int sprintCount;
  final int? avgHr;
  final int? maxHr;
  final double workRateMpm;
  final String metricsJson;
  final String? rawFilePath;
  final String? externalId;
  final String syncStatus;
  final String? editTimestamp;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  const Match({
    required this.id,
    required this.userId,
    this.venueId,
    required this.attackDirection,
    required this.playedAt,
    required this.title,
    required this.position,
    required this.scoreFor,
    required this.scoreAgainst,
    required this.goals,
    required this.assists,
    this.rating,
    required this.notes,
    required this.durationSec,
    this.halfSplitJson,
    required this.totalDistanceM,
    required this.topSpeedKmh,
    required this.sprintCount,
    this.avgHr,
    this.maxHr,
    required this.workRateMpm,
    required this.metricsJson,
    this.rawFilePath,
    this.externalId,
    required this.syncStatus,
    this.editTimestamp,
    required this.updatedAt,
    this.deletedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || venueId != null) {
      map['venue_id'] = Variable<String>(venueId);
    }
    map['attack_direction'] = Variable<String>(attackDirection);
    map['played_at'] = Variable<DateTime>(playedAt);
    map['title'] = Variable<String>(title);
    map['position'] = Variable<String>(position);
    map['score_for'] = Variable<int>(scoreFor);
    map['score_against'] = Variable<int>(scoreAgainst);
    map['goals'] = Variable<int>(goals);
    map['assists'] = Variable<int>(assists);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<double>(rating);
    }
    map['notes'] = Variable<String>(notes);
    map['duration_sec'] = Variable<int>(durationSec);
    if (!nullToAbsent || halfSplitJson != null) {
      map['half_split_json'] = Variable<String>(halfSplitJson);
    }
    map['total_distance_m'] = Variable<double>(totalDistanceM);
    map['top_speed_kmh'] = Variable<double>(topSpeedKmh);
    map['sprint_count'] = Variable<int>(sprintCount);
    if (!nullToAbsent || avgHr != null) {
      map['avg_hr'] = Variable<int>(avgHr);
    }
    if (!nullToAbsent || maxHr != null) {
      map['max_hr'] = Variable<int>(maxHr);
    }
    map['work_rate_mpm'] = Variable<double>(workRateMpm);
    map['metrics_json'] = Variable<String>(metricsJson);
    if (!nullToAbsent || rawFilePath != null) {
      map['raw_file_path'] = Variable<String>(rawFilePath);
    }
    if (!nullToAbsent || externalId != null) {
      map['external_id'] = Variable<String>(externalId);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || editTimestamp != null) {
      map['edit_timestamp'] = Variable<String>(editTimestamp);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    return map;
  }

  MatchesCompanion toCompanion(bool nullToAbsent) {
    return MatchesCompanion(
      id: Value(id),
      userId: Value(userId),
      venueId: venueId == null && nullToAbsent
          ? const Value.absent()
          : Value(venueId),
      attackDirection: Value(attackDirection),
      playedAt: Value(playedAt),
      title: Value(title),
      position: Value(position),
      scoreFor: Value(scoreFor),
      scoreAgainst: Value(scoreAgainst),
      goals: Value(goals),
      assists: Value(assists),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      notes: Value(notes),
      durationSec: Value(durationSec),
      halfSplitJson: halfSplitJson == null && nullToAbsent
          ? const Value.absent()
          : Value(halfSplitJson),
      totalDistanceM: Value(totalDistanceM),
      topSpeedKmh: Value(topSpeedKmh),
      sprintCount: Value(sprintCount),
      avgHr: avgHr == null && nullToAbsent
          ? const Value.absent()
          : Value(avgHr),
      maxHr: maxHr == null && nullToAbsent
          ? const Value.absent()
          : Value(maxHr),
      workRateMpm: Value(workRateMpm),
      metricsJson: Value(metricsJson),
      rawFilePath: rawFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(rawFilePath),
      externalId: externalId == null && nullToAbsent
          ? const Value.absent()
          : Value(externalId),
      syncStatus: Value(syncStatus),
      editTimestamp: editTimestamp == null && nullToAbsent
          ? const Value.absent()
          : Value(editTimestamp),
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
    );
  }

  factory Match.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Match(
      id: serializer.fromJson<String>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      venueId: serializer.fromJson<String?>(json['venueId']),
      attackDirection: serializer.fromJson<String>(json['attackDirection']),
      playedAt: serializer.fromJson<DateTime>(json['playedAt']),
      title: serializer.fromJson<String>(json['title']),
      position: serializer.fromJson<String>(json['position']),
      scoreFor: serializer.fromJson<int>(json['scoreFor']),
      scoreAgainst: serializer.fromJson<int>(json['scoreAgainst']),
      goals: serializer.fromJson<int>(json['goals']),
      assists: serializer.fromJson<int>(json['assists']),
      rating: serializer.fromJson<double?>(json['rating']),
      notes: serializer.fromJson<String>(json['notes']),
      durationSec: serializer.fromJson<int>(json['durationSec']),
      halfSplitJson: serializer.fromJson<String?>(json['halfSplitJson']),
      totalDistanceM: serializer.fromJson<double>(json['totalDistanceM']),
      topSpeedKmh: serializer.fromJson<double>(json['topSpeedKmh']),
      sprintCount: serializer.fromJson<int>(json['sprintCount']),
      avgHr: serializer.fromJson<int?>(json['avgHr']),
      maxHr: serializer.fromJson<int?>(json['maxHr']),
      workRateMpm: serializer.fromJson<double>(json['workRateMpm']),
      metricsJson: serializer.fromJson<String>(json['metricsJson']),
      rawFilePath: serializer.fromJson<String?>(json['rawFilePath']),
      externalId: serializer.fromJson<String?>(json['externalId']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      editTimestamp: serializer.fromJson<String?>(json['editTimestamp']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'userId': serializer.toJson<String>(userId),
      'venueId': serializer.toJson<String?>(venueId),
      'attackDirection': serializer.toJson<String>(attackDirection),
      'playedAt': serializer.toJson<DateTime>(playedAt),
      'title': serializer.toJson<String>(title),
      'position': serializer.toJson<String>(position),
      'scoreFor': serializer.toJson<int>(scoreFor),
      'scoreAgainst': serializer.toJson<int>(scoreAgainst),
      'goals': serializer.toJson<int>(goals),
      'assists': serializer.toJson<int>(assists),
      'rating': serializer.toJson<double?>(rating),
      'notes': serializer.toJson<String>(notes),
      'durationSec': serializer.toJson<int>(durationSec),
      'halfSplitJson': serializer.toJson<String?>(halfSplitJson),
      'totalDistanceM': serializer.toJson<double>(totalDistanceM),
      'topSpeedKmh': serializer.toJson<double>(topSpeedKmh),
      'sprintCount': serializer.toJson<int>(sprintCount),
      'avgHr': serializer.toJson<int?>(avgHr),
      'maxHr': serializer.toJson<int?>(maxHr),
      'workRateMpm': serializer.toJson<double>(workRateMpm),
      'metricsJson': serializer.toJson<String>(metricsJson),
      'rawFilePath': serializer.toJson<String?>(rawFilePath),
      'externalId': serializer.toJson<String?>(externalId),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'editTimestamp': serializer.toJson<String?>(editTimestamp),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
    };
  }

  Match copyWith({
    String? id,
    String? userId,
    Value<String?> venueId = const Value.absent(),
    String? attackDirection,
    DateTime? playedAt,
    String? title,
    String? position,
    int? scoreFor,
    int? scoreAgainst,
    int? goals,
    int? assists,
    Value<double?> rating = const Value.absent(),
    String? notes,
    int? durationSec,
    Value<String?> halfSplitJson = const Value.absent(),
    double? totalDistanceM,
    double? topSpeedKmh,
    int? sprintCount,
    Value<int?> avgHr = const Value.absent(),
    Value<int?> maxHr = const Value.absent(),
    double? workRateMpm,
    String? metricsJson,
    Value<String?> rawFilePath = const Value.absent(),
    Value<String?> externalId = const Value.absent(),
    String? syncStatus,
    Value<String?> editTimestamp = const Value.absent(),
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
  }) => Match(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    venueId: venueId.present ? venueId.value : this.venueId,
    attackDirection: attackDirection ?? this.attackDirection,
    playedAt: playedAt ?? this.playedAt,
    title: title ?? this.title,
    position: position ?? this.position,
    scoreFor: scoreFor ?? this.scoreFor,
    scoreAgainst: scoreAgainst ?? this.scoreAgainst,
    goals: goals ?? this.goals,
    assists: assists ?? this.assists,
    rating: rating.present ? rating.value : this.rating,
    notes: notes ?? this.notes,
    durationSec: durationSec ?? this.durationSec,
    halfSplitJson: halfSplitJson.present
        ? halfSplitJson.value
        : this.halfSplitJson,
    totalDistanceM: totalDistanceM ?? this.totalDistanceM,
    topSpeedKmh: topSpeedKmh ?? this.topSpeedKmh,
    sprintCount: sprintCount ?? this.sprintCount,
    avgHr: avgHr.present ? avgHr.value : this.avgHr,
    maxHr: maxHr.present ? maxHr.value : this.maxHr,
    workRateMpm: workRateMpm ?? this.workRateMpm,
    metricsJson: metricsJson ?? this.metricsJson,
    rawFilePath: rawFilePath.present ? rawFilePath.value : this.rawFilePath,
    externalId: externalId.present ? externalId.value : this.externalId,
    syncStatus: syncStatus ?? this.syncStatus,
    editTimestamp: editTimestamp.present
        ? editTimestamp.value
        : this.editTimestamp,
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
  );
  Match copyWithCompanion(MatchesCompanion data) {
    return Match(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      venueId: data.venueId.present ? data.venueId.value : this.venueId,
      attackDirection: data.attackDirection.present
          ? data.attackDirection.value
          : this.attackDirection,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      title: data.title.present ? data.title.value : this.title,
      position: data.position.present ? data.position.value : this.position,
      scoreFor: data.scoreFor.present ? data.scoreFor.value : this.scoreFor,
      scoreAgainst: data.scoreAgainst.present
          ? data.scoreAgainst.value
          : this.scoreAgainst,
      goals: data.goals.present ? data.goals.value : this.goals,
      assists: data.assists.present ? data.assists.value : this.assists,
      rating: data.rating.present ? data.rating.value : this.rating,
      notes: data.notes.present ? data.notes.value : this.notes,
      durationSec: data.durationSec.present
          ? data.durationSec.value
          : this.durationSec,
      halfSplitJson: data.halfSplitJson.present
          ? data.halfSplitJson.value
          : this.halfSplitJson,
      totalDistanceM: data.totalDistanceM.present
          ? data.totalDistanceM.value
          : this.totalDistanceM,
      topSpeedKmh: data.topSpeedKmh.present
          ? data.topSpeedKmh.value
          : this.topSpeedKmh,
      sprintCount: data.sprintCount.present
          ? data.sprintCount.value
          : this.sprintCount,
      avgHr: data.avgHr.present ? data.avgHr.value : this.avgHr,
      maxHr: data.maxHr.present ? data.maxHr.value : this.maxHr,
      workRateMpm: data.workRateMpm.present
          ? data.workRateMpm.value
          : this.workRateMpm,
      metricsJson: data.metricsJson.present
          ? data.metricsJson.value
          : this.metricsJson,
      rawFilePath: data.rawFilePath.present
          ? data.rawFilePath.value
          : this.rawFilePath,
      externalId: data.externalId.present
          ? data.externalId.value
          : this.externalId,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      editTimestamp: data.editTimestamp.present
          ? data.editTimestamp.value
          : this.editTimestamp,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Match(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('venueId: $venueId, ')
          ..write('attackDirection: $attackDirection, ')
          ..write('playedAt: $playedAt, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('scoreFor: $scoreFor, ')
          ..write('scoreAgainst: $scoreAgainst, ')
          ..write('goals: $goals, ')
          ..write('assists: $assists, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('durationSec: $durationSec, ')
          ..write('halfSplitJson: $halfSplitJson, ')
          ..write('totalDistanceM: $totalDistanceM, ')
          ..write('topSpeedKmh: $topSpeedKmh, ')
          ..write('sprintCount: $sprintCount, ')
          ..write('avgHr: $avgHr, ')
          ..write('maxHr: $maxHr, ')
          ..write('workRateMpm: $workRateMpm, ')
          ..write('metricsJson: $metricsJson, ')
          ..write('rawFilePath: $rawFilePath, ')
          ..write('externalId: $externalId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    userId,
    venueId,
    attackDirection,
    playedAt,
    title,
    position,
    scoreFor,
    scoreAgainst,
    goals,
    assists,
    rating,
    notes,
    durationSec,
    halfSplitJson,
    totalDistanceM,
    topSpeedKmh,
    sprintCount,
    avgHr,
    maxHr,
    workRateMpm,
    metricsJson,
    rawFilePath,
    externalId,
    syncStatus,
    editTimestamp,
    updatedAt,
    deletedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Match &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.venueId == this.venueId &&
          other.attackDirection == this.attackDirection &&
          other.playedAt == this.playedAt &&
          other.title == this.title &&
          other.position == this.position &&
          other.scoreFor == this.scoreFor &&
          other.scoreAgainst == this.scoreAgainst &&
          other.goals == this.goals &&
          other.assists == this.assists &&
          other.rating == this.rating &&
          other.notes == this.notes &&
          other.durationSec == this.durationSec &&
          other.halfSplitJson == this.halfSplitJson &&
          other.totalDistanceM == this.totalDistanceM &&
          other.topSpeedKmh == this.topSpeedKmh &&
          other.sprintCount == this.sprintCount &&
          other.avgHr == this.avgHr &&
          other.maxHr == this.maxHr &&
          other.workRateMpm == this.workRateMpm &&
          other.metricsJson == this.metricsJson &&
          other.rawFilePath == this.rawFilePath &&
          other.externalId == this.externalId &&
          other.syncStatus == this.syncStatus &&
          other.editTimestamp == this.editTimestamp &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt);
}

class MatchesCompanion extends UpdateCompanion<Match> {
  final Value<String> id;
  final Value<String> userId;
  final Value<String?> venueId;
  final Value<String> attackDirection;
  final Value<DateTime> playedAt;
  final Value<String> title;
  final Value<String> position;
  final Value<int> scoreFor;
  final Value<int> scoreAgainst;
  final Value<int> goals;
  final Value<int> assists;
  final Value<double?> rating;
  final Value<String> notes;
  final Value<int> durationSec;
  final Value<String?> halfSplitJson;
  final Value<double> totalDistanceM;
  final Value<double> topSpeedKmh;
  final Value<int> sprintCount;
  final Value<int?> avgHr;
  final Value<int?> maxHr;
  final Value<double> workRateMpm;
  final Value<String> metricsJson;
  final Value<String?> rawFilePath;
  final Value<String?> externalId;
  final Value<String> syncStatus;
  final Value<String?> editTimestamp;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> rowid;
  const MatchesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.venueId = const Value.absent(),
    this.attackDirection = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.title = const Value.absent(),
    this.position = const Value.absent(),
    this.scoreFor = const Value.absent(),
    this.scoreAgainst = const Value.absent(),
    this.goals = const Value.absent(),
    this.assists = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.halfSplitJson = const Value.absent(),
    this.totalDistanceM = const Value.absent(),
    this.topSpeedKmh = const Value.absent(),
    this.sprintCount = const Value.absent(),
    this.avgHr = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.workRateMpm = const Value.absent(),
    this.metricsJson = const Value.absent(),
    this.rawFilePath = const Value.absent(),
    this.externalId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MatchesCompanion.insert({
    required String id,
    this.userId = const Value.absent(),
    this.venueId = const Value.absent(),
    this.attackDirection = const Value.absent(),
    required DateTime playedAt,
    required String title,
    this.position = const Value.absent(),
    this.scoreFor = const Value.absent(),
    this.scoreAgainst = const Value.absent(),
    this.goals = const Value.absent(),
    this.assists = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.durationSec = const Value.absent(),
    this.halfSplitJson = const Value.absent(),
    this.totalDistanceM = const Value.absent(),
    this.topSpeedKmh = const Value.absent(),
    this.sprintCount = const Value.absent(),
    this.avgHr = const Value.absent(),
    this.maxHr = const Value.absent(),
    this.workRateMpm = const Value.absent(),
    this.metricsJson = const Value.absent(),
    this.rawFilePath = const Value.absent(),
    this.externalId = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       playedAt = Value(playedAt),
       title = Value(title),
       updatedAt = Value(updatedAt);
  static Insertable<Match> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? venueId,
    Expression<String>? attackDirection,
    Expression<DateTime>? playedAt,
    Expression<String>? title,
    Expression<String>? position,
    Expression<int>? scoreFor,
    Expression<int>? scoreAgainst,
    Expression<int>? goals,
    Expression<int>? assists,
    Expression<double>? rating,
    Expression<String>? notes,
    Expression<int>? durationSec,
    Expression<String>? halfSplitJson,
    Expression<double>? totalDistanceM,
    Expression<double>? topSpeedKmh,
    Expression<int>? sprintCount,
    Expression<int>? avgHr,
    Expression<int>? maxHr,
    Expression<double>? workRateMpm,
    Expression<String>? metricsJson,
    Expression<String>? rawFilePath,
    Expression<String>? externalId,
    Expression<String>? syncStatus,
    Expression<String>? editTimestamp,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (venueId != null) 'venue_id': venueId,
      if (attackDirection != null) 'attack_direction': attackDirection,
      if (playedAt != null) 'played_at': playedAt,
      if (title != null) 'title': title,
      if (position != null) 'position': position,
      if (scoreFor != null) 'score_for': scoreFor,
      if (scoreAgainst != null) 'score_against': scoreAgainst,
      if (goals != null) 'goals': goals,
      if (assists != null) 'assists': assists,
      if (rating != null) 'rating': rating,
      if (notes != null) 'notes': notes,
      if (durationSec != null) 'duration_sec': durationSec,
      if (halfSplitJson != null) 'half_split_json': halfSplitJson,
      if (totalDistanceM != null) 'total_distance_m': totalDistanceM,
      if (topSpeedKmh != null) 'top_speed_kmh': topSpeedKmh,
      if (sprintCount != null) 'sprint_count': sprintCount,
      if (avgHr != null) 'avg_hr': avgHr,
      if (maxHr != null) 'max_hr': maxHr,
      if (workRateMpm != null) 'work_rate_mpm': workRateMpm,
      if (metricsJson != null) 'metrics_json': metricsJson,
      if (rawFilePath != null) 'raw_file_path': rawFilePath,
      if (externalId != null) 'external_id': externalId,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (editTimestamp != null) 'edit_timestamp': editTimestamp,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? userId,
    Value<String?>? venueId,
    Value<String>? attackDirection,
    Value<DateTime>? playedAt,
    Value<String>? title,
    Value<String>? position,
    Value<int>? scoreFor,
    Value<int>? scoreAgainst,
    Value<int>? goals,
    Value<int>? assists,
    Value<double?>? rating,
    Value<String>? notes,
    Value<int>? durationSec,
    Value<String?>? halfSplitJson,
    Value<double>? totalDistanceM,
    Value<double>? topSpeedKmh,
    Value<int>? sprintCount,
    Value<int?>? avgHr,
    Value<int?>? maxHr,
    Value<double>? workRateMpm,
    Value<String>? metricsJson,
    Value<String?>? rawFilePath,
    Value<String?>? externalId,
    Value<String>? syncStatus,
    Value<String?>? editTimestamp,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? rowid,
  }) {
    return MatchesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      venueId: venueId ?? this.venueId,
      attackDirection: attackDirection ?? this.attackDirection,
      playedAt: playedAt ?? this.playedAt,
      title: title ?? this.title,
      position: position ?? this.position,
      scoreFor: scoreFor ?? this.scoreFor,
      scoreAgainst: scoreAgainst ?? this.scoreAgainst,
      goals: goals ?? this.goals,
      assists: assists ?? this.assists,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      durationSec: durationSec ?? this.durationSec,
      halfSplitJson: halfSplitJson ?? this.halfSplitJson,
      totalDistanceM: totalDistanceM ?? this.totalDistanceM,
      topSpeedKmh: topSpeedKmh ?? this.topSpeedKmh,
      sprintCount: sprintCount ?? this.sprintCount,
      avgHr: avgHr ?? this.avgHr,
      maxHr: maxHr ?? this.maxHr,
      workRateMpm: workRateMpm ?? this.workRateMpm,
      metricsJson: metricsJson ?? this.metricsJson,
      rawFilePath: rawFilePath ?? this.rawFilePath,
      externalId: externalId ?? this.externalId,
      syncStatus: syncStatus ?? this.syncStatus,
      editTimestamp: editTimestamp ?? this.editTimestamp,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (venueId.present) {
      map['venue_id'] = Variable<String>(venueId.value);
    }
    if (attackDirection.present) {
      map['attack_direction'] = Variable<String>(attackDirection.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<DateTime>(playedAt.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (position.present) {
      map['position'] = Variable<String>(position.value);
    }
    if (scoreFor.present) {
      map['score_for'] = Variable<int>(scoreFor.value);
    }
    if (scoreAgainst.present) {
      map['score_against'] = Variable<int>(scoreAgainst.value);
    }
    if (goals.present) {
      map['goals'] = Variable<int>(goals.value);
    }
    if (assists.present) {
      map['assists'] = Variable<int>(assists.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (durationSec.present) {
      map['duration_sec'] = Variable<int>(durationSec.value);
    }
    if (halfSplitJson.present) {
      map['half_split_json'] = Variable<String>(halfSplitJson.value);
    }
    if (totalDistanceM.present) {
      map['total_distance_m'] = Variable<double>(totalDistanceM.value);
    }
    if (topSpeedKmh.present) {
      map['top_speed_kmh'] = Variable<double>(topSpeedKmh.value);
    }
    if (sprintCount.present) {
      map['sprint_count'] = Variable<int>(sprintCount.value);
    }
    if (avgHr.present) {
      map['avg_hr'] = Variable<int>(avgHr.value);
    }
    if (maxHr.present) {
      map['max_hr'] = Variable<int>(maxHr.value);
    }
    if (workRateMpm.present) {
      map['work_rate_mpm'] = Variable<double>(workRateMpm.value);
    }
    if (metricsJson.present) {
      map['metrics_json'] = Variable<String>(metricsJson.value);
    }
    if (rawFilePath.present) {
      map['raw_file_path'] = Variable<String>(rawFilePath.value);
    }
    if (externalId.present) {
      map['external_id'] = Variable<String>(externalId.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (editTimestamp.present) {
      map['edit_timestamp'] = Variable<String>(editTimestamp.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MatchesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('venueId: $venueId, ')
          ..write('attackDirection: $attackDirection, ')
          ..write('playedAt: $playedAt, ')
          ..write('title: $title, ')
          ..write('position: $position, ')
          ..write('scoreFor: $scoreFor, ')
          ..write('scoreAgainst: $scoreAgainst, ')
          ..write('goals: $goals, ')
          ..write('assists: $assists, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('durationSec: $durationSec, ')
          ..write('halfSplitJson: $halfSplitJson, ')
          ..write('totalDistanceM: $totalDistanceM, ')
          ..write('topSpeedKmh: $topSpeedKmh, ')
          ..write('sprintCount: $sprintCount, ')
          ..write('avgHr: $avgHr, ')
          ..write('maxHr: $maxHr, ')
          ..write('workRateMpm: $workRateMpm, ')
          ..write('metricsJson: $metricsJson, ')
          ..write('rawFilePath: $rawFilePath, ')
          ..write('externalId: $externalId, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $UserProfilesTable extends UserProfiles
    with TableInfo<$UserProfilesTable, UserProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UserProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _avatarUrlMeta = const VerificationMeta(
    'avatarUrl',
  );
  @override
  late final GeneratedColumn<String> avatarUrl = GeneratedColumn<String>(
    'avatar_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending_upload'),
  );
  static const VerificationMeta _editTimestampMeta = const VerificationMeta(
    'editTimestamp',
  );
  @override
  late final GeneratedColumn<String> editTimestamp = GeneratedColumn<String>(
    'edit_timestamp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    email,
    displayName,
    avatarUrl,
    syncStatus,
    editTimestamp,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'user_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<UserProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('avatar_url')) {
      context.handle(
        _avatarUrlMeta,
        avatarUrl.isAcceptableOrUnknown(data['avatar_url']!, _avatarUrlMeta),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('edit_timestamp')) {
      context.handle(
        _editTimestampMeta,
        editTimestamp.isAcceptableOrUnknown(
          data['edit_timestamp']!,
          _editTimestampMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  UserProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UserProfile(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      avatarUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}avatar_url'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
      editTimestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}edit_timestamp'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $UserProfilesTable createAlias(String alias) {
    return $UserProfilesTable(attachedDatabase, alias);
  }
}

class UserProfile extends DataClass implements Insertable<UserProfile> {
  final String userId;
  final String? email;
  final String? displayName;
  final String? avatarUrl;
  final String syncStatus;
  final String? editTimestamp;
  final DateTime updatedAt;
  const UserProfile({
    required this.userId,
    this.email,
    this.displayName,
    this.avatarUrl,
    required this.syncStatus,
    this.editTimestamp,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    if (!nullToAbsent || avatarUrl != null) {
      map['avatar_url'] = Variable<String>(avatarUrl);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    if (!nullToAbsent || editTimestamp != null) {
      map['edit_timestamp'] = Variable<String>(editTimestamp);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  UserProfilesCompanion toCompanion(bool nullToAbsent) {
    return UserProfilesCompanion(
      userId: Value(userId),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      displayName: displayName == null && nullToAbsent
          ? const Value.absent()
          : Value(displayName),
      avatarUrl: avatarUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(avatarUrl),
      syncStatus: Value(syncStatus),
      editTimestamp: editTimestamp == null && nullToAbsent
          ? const Value.absent()
          : Value(editTimestamp),
      updatedAt: Value(updatedAt),
    );
  }

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UserProfile(
      userId: serializer.fromJson<String>(json['userId']),
      email: serializer.fromJson<String?>(json['email']),
      displayName: serializer.fromJson<String?>(json['displayName']),
      avatarUrl: serializer.fromJson<String?>(json['avatarUrl']),
      syncStatus: serializer.fromJson<String>(json['syncStatus']),
      editTimestamp: serializer.fromJson<String?>(json['editTimestamp']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'userId': serializer.toJson<String>(userId),
      'email': serializer.toJson<String?>(email),
      'displayName': serializer.toJson<String?>(displayName),
      'avatarUrl': serializer.toJson<String?>(avatarUrl),
      'syncStatus': serializer.toJson<String>(syncStatus),
      'editTimestamp': serializer.toJson<String?>(editTimestamp),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  UserProfile copyWith({
    String? userId,
    Value<String?> email = const Value.absent(),
    Value<String?> displayName = const Value.absent(),
    Value<String?> avatarUrl = const Value.absent(),
    String? syncStatus,
    Value<String?> editTimestamp = const Value.absent(),
    DateTime? updatedAt,
  }) => UserProfile(
    userId: userId ?? this.userId,
    email: email.present ? email.value : this.email,
    displayName: displayName.present ? displayName.value : this.displayName,
    avatarUrl: avatarUrl.present ? avatarUrl.value : this.avatarUrl,
    syncStatus: syncStatus ?? this.syncStatus,
    editTimestamp: editTimestamp.present
        ? editTimestamp.value
        : this.editTimestamp,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  UserProfile copyWithCompanion(UserProfilesCompanion data) {
    return UserProfile(
      userId: data.userId.present ? data.userId.value : this.userId,
      email: data.email.present ? data.email.value : this.email,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      avatarUrl: data.avatarUrl.present ? data.avatarUrl.value : this.avatarUrl,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      editTimestamp: data.editTimestamp.present
          ? data.editTimestamp.value
          : this.editTimestamp,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UserProfile(')
          ..write('userId: $userId, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    email,
    displayName,
    avatarUrl,
    syncStatus,
    editTimestamp,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UserProfile &&
          other.userId == this.userId &&
          other.email == this.email &&
          other.displayName == this.displayName &&
          other.avatarUrl == this.avatarUrl &&
          other.syncStatus == this.syncStatus &&
          other.editTimestamp == this.editTimestamp &&
          other.updatedAt == this.updatedAt);
}

class UserProfilesCompanion extends UpdateCompanion<UserProfile> {
  final Value<String> userId;
  final Value<String?> email;
  final Value<String?> displayName;
  final Value<String?> avatarUrl;
  final Value<String> syncStatus;
  final Value<String?> editTimestamp;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const UserProfilesCompanion({
    this.userId = const Value.absent(),
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UserProfilesCompanion.insert({
    required String userId,
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.avatarUrl = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.editTimestamp = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       updatedAt = Value(updatedAt);
  static Insertable<UserProfile> custom({
    Expression<String>? userId,
    Expression<String>? email,
    Expression<String>? displayName,
    Expression<String>? avatarUrl,
    Expression<String>? syncStatus,
    Expression<String>? editTimestamp,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (email != null) 'email': email,
      if (displayName != null) 'display_name': displayName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (editTimestamp != null) 'edit_timestamp': editTimestamp,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UserProfilesCompanion copyWith({
    Value<String>? userId,
    Value<String?>? email,
    Value<String?>? displayName,
    Value<String?>? avatarUrl,
    Value<String>? syncStatus,
    Value<String?>? editTimestamp,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return UserProfilesCompanion(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      syncStatus: syncStatus ?? this.syncStatus,
      editTimestamp: editTimestamp ?? this.editTimestamp,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (avatarUrl.present) {
      map['avatar_url'] = Variable<String>(avatarUrl.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (editTimestamp.present) {
      map['edit_timestamp'] = Variable<String>(editTimestamp.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UserProfilesCompanion(')
          ..write('userId: $userId, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('avatarUrl: $avatarUrl, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('editTimestamp: $editTimestamp, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $VenuesTable venues = $VenuesTable(this);
  late final $MatchesTable matches = $MatchesTable(this);
  late final $UserProfilesTable userProfiles = $UserProfilesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    venues,
    matches,
    userProfiles,
  ];
}

typedef $$VenuesTableCreateCompanionBuilder = VenuesCompanion Function({
  required String id,
  Value<String> userId,
  required String name,
  required String format,
  required double lengthM,
  required double widthM,
  required String cornersJson,
  required double centerLat,
  required double centerLon,
  Value<String?> syncStatus,
  Value<String?> editTimestamp,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});
typedef $$VenuesTableUpdateCompanionBuilder = VenuesCompanion Function({
  Value<String> id,
  Value<String> userId,
  Value<String> name,
  Value<String> format,
  Value<double> lengthM,
  Value<double> widthM,
  Value<String> cornersJson,
  Value<double> centerLat,
  Value<double> centerLon,
  Value<String?> syncStatus,
  Value<String?> editTimestamp,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});

class $$VenuesTableFilterComposer
    extends Composer<_$AppDatabase, $VenuesTable> {
  $$VenuesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lengthM => $composableBuilder(
    column: $table.lengthM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cornersJson => $composableBuilder(
    column: $table.cornersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerLat => $composableBuilder(
    column: $table.centerLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centerLon => $composableBuilder(
    column: $table.centerLon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VenuesTableOrderingComposer
    extends Composer<_$AppDatabase, $VenuesTable> {
  $$VenuesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lengthM => $composableBuilder(
    column: $table.lengthM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get widthM => $composableBuilder(
    column: $table.widthM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cornersJson => $composableBuilder(
    column: $table.cornersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerLat => $composableBuilder(
    column: $table.centerLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centerLon => $composableBuilder(
    column: $table.centerLon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VenuesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VenuesTable> {
  $$VenuesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<double> get lengthM =>
      $composableBuilder(column: $table.lengthM, builder: (column) => column);

  GeneratedColumn<double> get widthM =>
      $composableBuilder(column: $table.widthM, builder: (column) => column);

  GeneratedColumn<String> get cornersJson => $composableBuilder(
    column: $table.cornersJson,
    builder: (column) => column,
  );

  GeneratedColumn<double> get centerLat =>
      $composableBuilder(column: $table.centerLat, builder: (column) => column);

  GeneratedColumn<double> get centerLon =>
      $composableBuilder(column: $table.centerLon, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$VenuesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VenuesTable,
          Venue,
          $$VenuesTableFilterComposer,
          $$VenuesTableOrderingComposer,
          $$VenuesTableAnnotationComposer,
          $$VenuesTableCreateCompanionBuilder,
          $$VenuesTableUpdateCompanionBuilder,
          (Venue, BaseReferences<_$AppDatabase, $VenuesTable, Venue>),
          Venue,
          PrefetchHooks Function()
        > {
  $$VenuesTableTableManager(_$AppDatabase db, $VenuesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VenuesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VenuesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VenuesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<double> lengthM = const Value.absent(),
                Value<double> widthM = const Value.absent(),
                Value<String> cornersJson = const Value.absent(),
                Value<double> centerLat = const Value.absent(),
                Value<double> centerLon = const Value.absent(),
                Value<String?> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VenuesCompanion(
                id: id,
                userId: userId,
                name: name,
                format: format,
                lengthM: lengthM,
                widthM: widthM,
                cornersJson: cornersJson,
                centerLat: centerLat,
                centerLon: centerLon,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                required String name,
                required String format,
                required double lengthM,
                required double widthM,
                required String cornersJson,
                required double centerLat,
                required double centerLon,
                Value<String?> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VenuesCompanion.insert(
                id: id,
                userId: userId,
                name: name,
                format: format,
                lengthM: lengthM,
                widthM: widthM,
                cornersJson: cornersJson,
                centerLat: centerLat,
                centerLon: centerLon,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VenuesTable, Venue>(table),
                  BaseReferences<_$AppDatabase, $VenuesTable, Venue>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VenuesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VenuesTable,
      Venue,
      $$VenuesTableFilterComposer,
      $$VenuesTableOrderingComposer,
      $$VenuesTableAnnotationComposer,
      $$VenuesTableCreateCompanionBuilder,
      $$VenuesTableUpdateCompanionBuilder,
      (Venue, BaseReferences<_$AppDatabase, $VenuesTable, Venue>),
      Venue,
      PrefetchHooks Function()
    >;
typedef $$MatchesTableCreateCompanionBuilder = MatchesCompanion Function({
  required String id,
  Value<String> userId,
  Value<String?> venueId,
  Value<String> attackDirection,
  required DateTime playedAt,
  required String title,
  Value<String> position,
  Value<int> scoreFor,
  Value<int> scoreAgainst,
  Value<int> goals,
  Value<int> assists,
  Value<double?> rating,
  Value<String> notes,
  Value<int> durationSec,
  Value<String?> halfSplitJson,
  Value<double> totalDistanceM,
  Value<double> topSpeedKmh,
  Value<int> sprintCount,
  Value<int?> avgHr,
  Value<int?> maxHr,
  Value<double> workRateMpm,
  Value<String> metricsJson,
  Value<String?> rawFilePath,
  Value<String?> externalId,
  Value<String> syncStatus,
  Value<String?> editTimestamp,
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});
typedef $$MatchesTableUpdateCompanionBuilder = MatchesCompanion Function({
  Value<String> id,
  Value<String> userId,
  Value<String?> venueId,
  Value<String> attackDirection,
  Value<DateTime> playedAt,
  Value<String> title,
  Value<String> position,
  Value<int> scoreFor,
  Value<int> scoreAgainst,
  Value<int> goals,
  Value<int> assists,
  Value<double?> rating,
  Value<String> notes,
  Value<int> durationSec,
  Value<String?> halfSplitJson,
  Value<double> totalDistanceM,
  Value<double> topSpeedKmh,
  Value<int> sprintCount,
  Value<int?> avgHr,
  Value<int?> maxHr,
  Value<double> workRateMpm,
  Value<String> metricsJson,
  Value<String?> rawFilePath,
  Value<String?> externalId,
  Value<String> syncStatus,
  Value<String?> editTimestamp,
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> rowid,
});

class $$MatchesTableFilterComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get venueId => $composableBuilder(
    column: $table.venueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attackDirection => $composableBuilder(
    column: $table.attackDirection,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreFor => $composableBuilder(
    column: $table.scoreFor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreAgainst => $composableBuilder(
    column: $table.scoreAgainst,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goals => $composableBuilder(
    column: $table.goals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get assists => $composableBuilder(
    column: $table.assists,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get halfSplitJson => $composableBuilder(
    column: $table.halfSplitJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalDistanceM => $composableBuilder(
    column: $table.totalDistanceM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get topSpeedKmh => $composableBuilder(
    column: $table.topSpeedKmh,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sprintCount => $composableBuilder(
    column: $table.sprintCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get workRateMpm => $composableBuilder(
    column: $table.workRateMpm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawFilePath => $composableBuilder(
    column: $table.rawFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get venueId => $composableBuilder(
    column: $table.venueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attackDirection => $composableBuilder(
    column: $table.attackDirection,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreFor => $composableBuilder(
    column: $table.scoreFor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreAgainst => $composableBuilder(
    column: $table.scoreAgainst,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goals => $composableBuilder(
    column: $table.goals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get assists => $composableBuilder(
    column: $table.assists,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get halfSplitJson => $composableBuilder(
    column: $table.halfSplitJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalDistanceM => $composableBuilder(
    column: $table.totalDistanceM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get topSpeedKmh => $composableBuilder(
    column: $table.topSpeedKmh,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sprintCount => $composableBuilder(
    column: $table.sprintCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get avgHr => $composableBuilder(
    column: $table.avgHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxHr => $composableBuilder(
    column: $table.maxHr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get workRateMpm => $composableBuilder(
    column: $table.workRateMpm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawFilePath => $composableBuilder(
    column: $table.rawFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get venueId =>
      $composableBuilder(column: $table.venueId, builder: (column) => column);

  GeneratedColumn<String> get attackDirection => $composableBuilder(
    column: $table.attackDirection,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get scoreFor =>
      $composableBuilder(column: $table.scoreFor, builder: (column) => column);

  GeneratedColumn<int> get scoreAgainst => $composableBuilder(
    column: $table.scoreAgainst,
    builder: (column) => column,
  );

  GeneratedColumn<int> get goals =>
      $composableBuilder(column: $table.goals, builder: (column) => column);

  GeneratedColumn<int> get assists =>
      $composableBuilder(column: $table.assists, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get durationSec => $composableBuilder(
    column: $table.durationSec,
    builder: (column) => column,
  );

  GeneratedColumn<String> get halfSplitJson => $composableBuilder(
    column: $table.halfSplitJson,
    builder: (column) => column,
  );

  GeneratedColumn<double> get totalDistanceM => $composableBuilder(
    column: $table.totalDistanceM,
    builder: (column) => column,
  );

  GeneratedColumn<double> get topSpeedKmh => $composableBuilder(
    column: $table.topSpeedKmh,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sprintCount => $composableBuilder(
    column: $table.sprintCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get avgHr =>
      $composableBuilder(column: $table.avgHr, builder: (column) => column);

  GeneratedColumn<int> get maxHr =>
      $composableBuilder(column: $table.maxHr, builder: (column) => column);

  GeneratedColumn<double> get workRateMpm => $composableBuilder(
    column: $table.workRateMpm,
    builder: (column) => column,
  );

  GeneratedColumn<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawFilePath => $composableBuilder(
    column: $table.rawFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get externalId => $composableBuilder(
    column: $table.externalId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$MatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MatchesTable,
          Match,
          $$MatchesTableFilterComposer,
          $$MatchesTableOrderingComposer,
          $$MatchesTableAnnotationComposer,
          $$MatchesTableCreateCompanionBuilder,
          $$MatchesTableUpdateCompanionBuilder,
          (Match, BaseReferences<_$AppDatabase, $MatchesTable, Match>),
          Match,
          PrefetchHooks Function()
        > {
  $$MatchesTableTableManager(_$AppDatabase db, $MatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> venueId = const Value.absent(),
                Value<String> attackDirection = const Value.absent(),
                Value<DateTime> playedAt = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> position = const Value.absent(),
                Value<int> scoreFor = const Value.absent(),
                Value<int> scoreAgainst = const Value.absent(),
                Value<int> goals = const Value.absent(),
                Value<int> assists = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int> durationSec = const Value.absent(),
                Value<String?> halfSplitJson = const Value.absent(),
                Value<double> totalDistanceM = const Value.absent(),
                Value<double> topSpeedKmh = const Value.absent(),
                Value<int> sprintCount = const Value.absent(),
                Value<int?> avgHr = const Value.absent(),
                Value<int?> maxHr = const Value.absent(),
                Value<double> workRateMpm = const Value.absent(),
                Value<String> metricsJson = const Value.absent(),
                Value<String?> rawFilePath = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchesCompanion(
                id: id,
                userId: userId,
                venueId: venueId,
                attackDirection: attackDirection,
                playedAt: playedAt,
                title: title,
                position: position,
                scoreFor: scoreFor,
                scoreAgainst: scoreAgainst,
                goals: goals,
                assists: assists,
                rating: rating,
                notes: notes,
                durationSec: durationSec,
                halfSplitJson: halfSplitJson,
                totalDistanceM: totalDistanceM,
                topSpeedKmh: topSpeedKmh,
                sprintCount: sprintCount,
                avgHr: avgHr,
                maxHr: maxHr,
                workRateMpm: workRateMpm,
                metricsJson: metricsJson,
                rawFilePath: rawFilePath,
                externalId: externalId,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> userId = const Value.absent(),
                Value<String?> venueId = const Value.absent(),
                Value<String> attackDirection = const Value.absent(),
                required DateTime playedAt,
                required String title,
                Value<String> position = const Value.absent(),
                Value<int> scoreFor = const Value.absent(),
                Value<int> scoreAgainst = const Value.absent(),
                Value<int> goals = const Value.absent(),
                Value<int> assists = const Value.absent(),
                Value<double?> rating = const Value.absent(),
                Value<String> notes = const Value.absent(),
                Value<int> durationSec = const Value.absent(),
                Value<String?> halfSplitJson = const Value.absent(),
                Value<double> totalDistanceM = const Value.absent(),
                Value<double> topSpeedKmh = const Value.absent(),
                Value<int> sprintCount = const Value.absent(),
                Value<int?> avgHr = const Value.absent(),
                Value<int?> maxHr = const Value.absent(),
                Value<double> workRateMpm = const Value.absent(),
                Value<String> metricsJson = const Value.absent(),
                Value<String?> rawFilePath = const Value.absent(),
                Value<String?> externalId = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchesCompanion.insert(
                id: id,
                userId: userId,
                venueId: venueId,
                attackDirection: attackDirection,
                playedAt: playedAt,
                title: title,
                position: position,
                scoreFor: scoreFor,
                scoreAgainst: scoreAgainst,
                goals: goals,
                assists: assists,
                rating: rating,
                notes: notes,
                durationSec: durationSec,
                halfSplitJson: halfSplitJson,
                totalDistanceM: totalDistanceM,
                topSpeedKmh: topSpeedKmh,
                sprintCount: sprintCount,
                avgHr: avgHr,
                maxHr: maxHr,
                workRateMpm: workRateMpm,
                metricsJson: metricsJson,
                rawFilePath: rawFilePath,
                externalId: externalId,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MatchesTable, Match>(table),
                  BaseReferences<_$AppDatabase, $MatchesTable, Match>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MatchesTable,
      Match,
      $$MatchesTableFilterComposer,
      $$MatchesTableOrderingComposer,
      $$MatchesTableAnnotationComposer,
      $$MatchesTableCreateCompanionBuilder,
      $$MatchesTableUpdateCompanionBuilder,
      (Match, BaseReferences<_$AppDatabase, $MatchesTable, Match>),
      Match,
      PrefetchHooks Function()
    >;
typedef $$UserProfilesTableCreateCompanionBuilder =
    UserProfilesCompanion Function({
      required String userId,
      Value<String?> email,
      Value<String?> displayName,
      Value<String?> avatarUrl,
      Value<String> syncStatus,
      Value<String?> editTimestamp,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$UserProfilesTableUpdateCompanionBuilder =
    UserProfilesCompanion Function({
      Value<String> userId,
      Value<String?> email,
      Value<String?> displayName,
      Value<String?> avatarUrl,
      Value<String> syncStatus,
      Value<String?> editTimestamp,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$UserProfilesTableFilterComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get avatarUrl => $composableBuilder(
    column: $table.avatarUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$UserProfilesTableOrderingComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get avatarUrl => $composableBuilder(
    column: $table.avatarUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UserProfilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $UserProfilesTable> {
  $$UserProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get avatarUrl =>
      $composableBuilder(column: $table.avatarUrl, builder: (column) => column);

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get editTimestamp => $composableBuilder(
    column: $table.editTimestamp,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$UserProfilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UserProfilesTable,
          UserProfile,
          $$UserProfilesTableFilterComposer,
          $$UserProfilesTableOrderingComposer,
          $$UserProfilesTableAnnotationComposer,
          $$UserProfilesTableCreateCompanionBuilder,
          $$UserProfilesTableUpdateCompanionBuilder,
          (
            UserProfile,
            BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
          ),
          UserProfile,
          PrefetchHooks Function()
        > {
  $$UserProfilesTableTableManager(_$AppDatabase db, $UserProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UserProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UserProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UserProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> avatarUrl = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UserProfilesCompanion(
                userId: userId,
                email: email,
                displayName: displayName,
                avatarUrl: avatarUrl,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                Value<String?> email = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<String?> avatarUrl = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<String?> editTimestamp = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => UserProfilesCompanion.insert(
                userId: userId,
                email: email,
                displayName: displayName,
                avatarUrl: avatarUrl,
                syncStatus: syncStatus,
                editTimestamp: editTimestamp,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$UserProfilesTable, UserProfile>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $UserProfilesTable,
                    UserProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$UserProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UserProfilesTable,
      UserProfile,
      $$UserProfilesTableFilterComposer,
      $$UserProfilesTableOrderingComposer,
      $$UserProfilesTableAnnotationComposer,
      $$UserProfilesTableCreateCompanionBuilder,
      $$UserProfilesTableUpdateCompanionBuilder,
      (
        UserProfile,
        BaseReferences<_$AppDatabase, $UserProfilesTable, UserProfile>,
      ),
      UserProfile,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$VenuesTableTableManager get venues =>
      $$VenuesTableTableManager(_db, _db.venues);
  $$MatchesTableTableManager get matches =>
      $$MatchesTableTableManager(_db, _db.matches);
  $$UserProfilesTableTableManager get userProfiles =>
      $$UserProfilesTableTableManager(_db, _db.userProfiles);
}
