// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $PilesTable extends Piles with TableInfo<$PilesTable, PileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unsentMeta = const VerificationMeta('unsent');
  @override
  late final GeneratedColumn<bool> unsent = GeneratedColumn<bool>(
    'unsent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _asideMeta = const VerificationMeta('aside');
  @override
  late final GeneratedColumn<bool> aside = GeneratedColumn<bool>(
    'aside',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aside" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PileKind, String> kind =
      GeneratedColumn<String>(
        'kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(PileKind.dong.name),
      ).withConverter<PileKind>($PilesTable.$converterkind);
  @override
  late final GeneratedColumnWithTypeConverter<PileOrderMode, String> orderMode =
      GeneratedColumn<String>(
        'order_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(PileOrderMode.defaultOrder.name),
      ).withConverter<PileOrderMode>($PilesTable.$converterorderMode);
  @override
  late final GeneratedColumnWithTypeConverter<SpineFinish?, String>
  spineFinish = GeneratedColumn<String>(
    'spine_finish',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<SpineFinish?>($PilesTable.$converterspineFinishn);
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    name,
    sortOrder,
    createdAt,
    kind,
    orderMode,
    spineFinish,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'piles';
  @override
  VerificationContext validateIntegrity(
    Insertable<PileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('unsent')) {
      context.handle(
        _unsentMeta,
        unsent.isAcceptableOrUnknown(data['unsent']!, _unsentMeta),
      );
    }
    if (data.containsKey('aside')) {
      context.handle(
        _asideMeta,
        aside.isAcceptableOrUnknown(data['aside']!, _asideMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PileRow(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      unsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsent'],
      )!,
      aside: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aside'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      kind: $PilesTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      orderMode: $PilesTable.$converterorderMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}order_mode'],
        )!,
      ),
      spineFinish: $PilesTable.$converterspineFinishn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}spine_finish'],
        ),
      ),
    );
  }

  @override
  $PilesTable createAlias(String alias) {
    return $PilesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PileKind, String, String> $converterkind =
      const EnumNameConverter<PileKind>(PileKind.values);
  static JsonTypeConverter2<PileOrderMode, String, String> $converterorderMode =
      const EnumNameConverter<PileOrderMode>(PileOrderMode.values);
  static JsonTypeConverter2<SpineFinish, String, String> $converterspineFinish =
      const EnumNameConverter<SpineFinish>(SpineFinish.values);
  static JsonTypeConverter2<SpineFinish?, String?, String?>
  $converterspineFinishn = JsonTypeConverter2.asNullable($converterspineFinish);
}

class PileRow extends DataClass implements Insertable<PileRow> {
  final int updatedAt;
  final int? deletedAt;
  final bool unsent;
  final bool aside;
  final String id;
  final String name;
  final int sortOrder;
  final DateTime createdAt;
  final PileKind kind;
  final PileOrderMode orderMode;
  final SpineFinish? spineFinish;
  const PileRow({
    required this.updatedAt,
    this.deletedAt,
    required this.unsent,
    required this.aside,
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.createdAt,
    required this.kind,
    required this.orderMode,
    this.spineFinish,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['unsent'] = Variable<bool>(unsent);
    map['aside'] = Variable<bool>(aside);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['sort_order'] = Variable<int>(sortOrder);
    map['created_at'] = Variable<DateTime>(createdAt);
    {
      map['kind'] = Variable<String>($PilesTable.$converterkind.toSql(kind));
    }
    {
      map['order_mode'] = Variable<String>(
        $PilesTable.$converterorderMode.toSql(orderMode),
      );
    }
    if (!nullToAbsent || spineFinish != null) {
      map['spine_finish'] = Variable<String>(
        $PilesTable.$converterspineFinishn.toSql(spineFinish),
      );
    }
    return map;
  }

  PilesCompanion toCompanion(bool nullToAbsent) {
    return PilesCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      unsent: Value(unsent),
      aside: Value(aside),
      id: Value(id),
      name: Value(name),
      sortOrder: Value(sortOrder),
      createdAt: Value(createdAt),
      kind: Value(kind),
      orderMode: Value(orderMode),
      spineFinish: spineFinish == null && nullToAbsent
          ? const Value.absent()
          : Value(spineFinish),
    );
  }

  factory PileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PileRow(
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      unsent: serializer.fromJson<bool>(json['unsent']),
      aside: serializer.fromJson<bool>(json['aside']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      kind: $PilesTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      orderMode: $PilesTable.$converterorderMode.fromJson(
        serializer.fromJson<String>(json['orderMode']),
      ),
      spineFinish: $PilesTable.$converterspineFinishn.fromJson(
        serializer.fromJson<String?>(json['spineFinish']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'unsent': serializer.toJson<bool>(unsent),
      'aside': serializer.toJson<bool>(aside),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'kind': serializer.toJson<String>(
        $PilesTable.$converterkind.toJson(kind),
      ),
      'orderMode': serializer.toJson<String>(
        $PilesTable.$converterorderMode.toJson(orderMode),
      ),
      'spineFinish': serializer.toJson<String?>(
        $PilesTable.$converterspineFinishn.toJson(spineFinish),
      ),
    };
  }

  PileRow copyWith({
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    bool? unsent,
    bool? aside,
    String? id,
    String? name,
    int? sortOrder,
    DateTime? createdAt,
    PileKind? kind,
    PileOrderMode? orderMode,
    Value<SpineFinish?> spineFinish = const Value.absent(),
  }) => PileRow(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    unsent: unsent ?? this.unsent,
    aside: aside ?? this.aside,
    id: id ?? this.id,
    name: name ?? this.name,
    sortOrder: sortOrder ?? this.sortOrder,
    createdAt: createdAt ?? this.createdAt,
    kind: kind ?? this.kind,
    orderMode: orderMode ?? this.orderMode,
    spineFinish: spineFinish.present ? spineFinish.value : this.spineFinish,
  );
  PileRow copyWithCompanion(PilesCompanion data) {
    return PileRow(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      unsent: data.unsent.present ? data.unsent.value : this.unsent,
      aside: data.aside.present ? data.aside.value : this.aside,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      kind: data.kind.present ? data.kind.value : this.kind,
      orderMode: data.orderMode.present ? data.orderMode.value : this.orderMode,
      spineFinish: data.spineFinish.present
          ? data.spineFinish.value
          : this.spineFinish,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PileRow(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('kind: $kind, ')
          ..write('orderMode: $orderMode, ')
          ..write('spineFinish: $spineFinish')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    name,
    sortOrder,
    createdAt,
    kind,
    orderMode,
    spineFinish,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PileRow &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.unsent == this.unsent &&
          other.aside == this.aside &&
          other.id == this.id &&
          other.name == this.name &&
          other.sortOrder == this.sortOrder &&
          other.createdAt == this.createdAt &&
          other.kind == this.kind &&
          other.orderMode == this.orderMode &&
          other.spineFinish == this.spineFinish);
}

class PilesCompanion extends UpdateCompanion<PileRow> {
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<bool> unsent;
  final Value<bool> aside;
  final Value<String> id;
  final Value<String> name;
  final Value<int> sortOrder;
  final Value<DateTime> createdAt;
  final Value<PileKind> kind;
  final Value<PileOrderMode> orderMode;
  final Value<SpineFinish?> spineFinish;
  final Value<int> rowid;
  const PilesCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.kind = const Value.absent(),
    this.orderMode = const Value.absent(),
    this.spineFinish = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PilesCompanion.insert({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    required String id,
    required String name,
    required int sortOrder,
    required DateTime createdAt,
    this.kind = const Value.absent(),
    this.orderMode = const Value.absent(),
    this.spineFinish = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       sortOrder = Value(sortOrder),
       createdAt = Value(createdAt);
  static Insertable<PileRow> custom({
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? unsent,
    Expression<bool>? aside,
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? sortOrder,
    Expression<DateTime>? createdAt,
    Expression<String>? kind,
    Expression<String>? orderMode,
    Expression<String>? spineFinish,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (unsent != null) 'unsent': unsent,
      if (aside != null) 'aside': aside,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (createdAt != null) 'created_at': createdAt,
      if (kind != null) 'kind': kind,
      if (orderMode != null) 'order_mode': orderMode,
      if (spineFinish != null) 'spine_finish': spineFinish,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PilesCompanion copyWith({
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<bool>? unsent,
    Value<bool>? aside,
    Value<String>? id,
    Value<String>? name,
    Value<int>? sortOrder,
    Value<DateTime>? createdAt,
    Value<PileKind>? kind,
    Value<PileOrderMode>? orderMode,
    Value<SpineFinish?>? spineFinish,
    Value<int>? rowid,
  }) {
    return PilesCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      unsent: unsent ?? this.unsent,
      aside: aside ?? this.aside,
      id: id ?? this.id,
      name: name ?? this.name,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      kind: kind ?? this.kind,
      orderMode: orderMode ?? this.orderMode,
      spineFinish: spineFinish ?? this.spineFinish,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (unsent.present) {
      map['unsent'] = Variable<bool>(unsent.value);
    }
    if (aside.present) {
      map['aside'] = Variable<bool>(aside.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $PilesTable.$converterkind.toSql(kind.value),
      );
    }
    if (orderMode.present) {
      map['order_mode'] = Variable<String>(
        $PilesTable.$converterorderMode.toSql(orderMode.value),
      );
    }
    if (spineFinish.present) {
      map['spine_finish'] = Variable<String>(
        $PilesTable.$converterspineFinishn.toSql(spineFinish.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PilesCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('createdAt: $createdAt, ')
          ..write('kind: $kind, ')
          ..write('orderMode: $orderMode, ')
          ..write('spineFinish: $spineFinish, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BooksTable extends Books with TableInfo<$BooksTable, BookRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unsentMeta = const VerificationMeta('unsent');
  @override
  late final GeneratedColumn<bool> unsent = GeneratedColumn<bool>(
    'unsent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _asideMeta = const VerificationMeta('aside');
  @override
  late final GeneratedColumn<bool> aside = GeneratedColumn<bool>(
    'aside',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aside" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> authors =
      GeneratedColumn<String>(
        'authors',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($BooksTable.$converterauthors);
  static const VerificationMeta _pageCountMeta = const VerificationMeta(
    'pageCount',
  );
  @override
  late final GeneratedColumn<int> pageCount = GeneratedColumn<int>(
    'page_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverUrlMeta = const VerificationMeta(
    'coverUrl',
  );
  @override
  late final GeneratedColumn<String> coverUrl = GeneratedColumn<String>(
    'cover_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isbnMeta = const VerificationMeta('isbn');
  @override
  late final GeneratedColumn<String> isbn = GeneratedColumn<String>(
    'isbn',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _googleBooksIdMeta = const VerificationMeta(
    'googleBooksId',
  );
  @override
  late final GeneratedColumn<String> googleBooksId = GeneratedColumn<String>(
    'google_books_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BookStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BookStatus>($BooksTable.$converterstatus);
  static const VerificationMeta _pileIdMeta = const VerificationMeta('pileId');
  @override
  late final GeneratedColumn<String> pileId = GeneratedColumn<String>(
    'pile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pricePaidMeta = const VerificationMeta(
    'pricePaid',
  );
  @override
  late final GeneratedColumn<double> pricePaid = GeneratedColumn<double>(
    'price_paid',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _purchasedAtMeta = const VerificationMeta(
    'purchasedAt',
  );
  @override
  late final GeneratedColumn<DateTime> purchasedAt = GeneratedColumn<DateTime>(
    'purchased_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> finishedAt = GeneratedColumn<DateTime>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spineColorMeta = const VerificationMeta(
    'spineColor',
  );
  @override
  late final GeneratedColumn<int> spineColor = GeneratedColumn<int>(
    'spine_color',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<BookRead>, String>
  pastReads = GeneratedColumn<String>(
    'past_reads',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  ).withConverter<List<BookRead>>($BooksTable.$converterpastReads);
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> categories =
      GeneratedColumn<String>(
        'categories',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant(''),
      ).withConverter<List<String>>($BooksTable.$convertercategories);
  static const VerificationMeta _heightMmMeta = const VerificationMeta(
    'heightMm',
  );
  @override
  late final GeneratedColumn<double> heightMm = GeneratedColumn<double>(
    'height_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widthMmMeta = const VerificationMeta(
    'widthMm',
  );
  @override
  late final GeneratedColumn<double> widthMm = GeneratedColumn<double>(
    'width_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _thicknessMmMeta = const VerificationMeta(
    'thicknessMm',
  );
  @override
  late final GeneratedColumn<double> thicknessMm = GeneratedColumn<double>(
    'thickness_mm',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SizeClass?, String> sizeClass =
      GeneratedColumn<String>(
        'size_class',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SizeClass?>($BooksTable.$convertersizeClassn);
  static const VerificationMeta _spinePhotoMeta = const VerificationMeta(
    'spinePhoto',
  );
  @override
  late final GeneratedColumn<String> spinePhoto = GeneratedColumn<String>(
    'spine_photo',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spinePhotoKeyMeta = const VerificationMeta(
    'spinePhotoKey',
  );
  @override
  late final GeneratedColumn<String> spinePhotoKey = GeneratedColumn<String>(
    'spine_photo_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverPhotoKeyMeta = const VerificationMeta(
    'coverPhotoKey',
  );
  @override
  late final GeneratedColumn<String> coverPhotoKey = GeneratedColumn<String>(
    'cover_photo_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SpineFinish?, String>
  spineFinish = GeneratedColumn<String>(
    'spine_finish',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<SpineFinish?>($BooksTable.$converterspineFinishn);
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    title,
    authors,
    pageCount,
    coverUrl,
    coverPath,
    isbn,
    googleBooksId,
    status,
    pileId,
    pricePaid,
    purchasedAt,
    addedAt,
    startedAt,
    finishedAt,
    rating,
    notes,
    spineColor,
    sortOrder,
    pastReads,
    categories,
    heightMm,
    widthMm,
    thicknessMm,
    sizeClass,
    spinePhoto,
    spinePhotoKey,
    coverPhotoKey,
    spineFinish,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'books';
  @override
  VerificationContext validateIntegrity(
    Insertable<BookRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('unsent')) {
      context.handle(
        _unsentMeta,
        unsent.isAcceptableOrUnknown(data['unsent']!, _unsentMeta),
      );
    }
    if (data.containsKey('aside')) {
      context.handle(
        _asideMeta,
        aside.isAcceptableOrUnknown(data['aside']!, _asideMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('page_count')) {
      context.handle(
        _pageCountMeta,
        pageCount.isAcceptableOrUnknown(data['page_count']!, _pageCountMeta),
      );
    }
    if (data.containsKey('cover_url')) {
      context.handle(
        _coverUrlMeta,
        coverUrl.isAcceptableOrUnknown(data['cover_url']!, _coverUrlMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('isbn')) {
      context.handle(
        _isbnMeta,
        isbn.isAcceptableOrUnknown(data['isbn']!, _isbnMeta),
      );
    }
    if (data.containsKey('google_books_id')) {
      context.handle(
        _googleBooksIdMeta,
        googleBooksId.isAcceptableOrUnknown(
          data['google_books_id']!,
          _googleBooksIdMeta,
        ),
      );
    }
    if (data.containsKey('pile_id')) {
      context.handle(
        _pileIdMeta,
        pileId.isAcceptableOrUnknown(data['pile_id']!, _pileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pileIdMeta);
    }
    if (data.containsKey('price_paid')) {
      context.handle(
        _pricePaidMeta,
        pricePaid.isAcceptableOrUnknown(data['price_paid']!, _pricePaidMeta),
      );
    }
    if (data.containsKey('purchased_at')) {
      context.handle(
        _purchasedAtMeta,
        purchasedAt.isAcceptableOrUnknown(
          data['purchased_at']!,
          _purchasedAtMeta,
        ),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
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
    if (data.containsKey('spine_color')) {
      context.handle(
        _spineColorMeta,
        spineColor.isAcceptableOrUnknown(data['spine_color']!, _spineColorMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('height_mm')) {
      context.handle(
        _heightMmMeta,
        heightMm.isAcceptableOrUnknown(data['height_mm']!, _heightMmMeta),
      );
    }
    if (data.containsKey('width_mm')) {
      context.handle(
        _widthMmMeta,
        widthMm.isAcceptableOrUnknown(data['width_mm']!, _widthMmMeta),
      );
    }
    if (data.containsKey('thickness_mm')) {
      context.handle(
        _thicknessMmMeta,
        thicknessMm.isAcceptableOrUnknown(
          data['thickness_mm']!,
          _thicknessMmMeta,
        ),
      );
    }
    if (data.containsKey('spine_photo')) {
      context.handle(
        _spinePhotoMeta,
        spinePhoto.isAcceptableOrUnknown(data['spine_photo']!, _spinePhotoMeta),
      );
    }
    if (data.containsKey('spine_photo_key')) {
      context.handle(
        _spinePhotoKeyMeta,
        spinePhotoKey.isAcceptableOrUnknown(
          data['spine_photo_key']!,
          _spinePhotoKeyMeta,
        ),
      );
    }
    if (data.containsKey('cover_photo_key')) {
      context.handle(
        _coverPhotoKeyMeta,
        coverPhotoKey.isAcceptableOrUnknown(
          data['cover_photo_key']!,
          _coverPhotoKeyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BookRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BookRow(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      unsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsent'],
      )!,
      aside: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aside'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      authors: $BooksTable.$converterauthors.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}authors'],
        )!,
      ),
      pageCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}page_count'],
      ),
      coverUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_url'],
      ),
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      ),
      isbn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}isbn'],
      ),
      googleBooksId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}google_books_id'],
      ),
      status: $BooksTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      pileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pile_id'],
      )!,
      pricePaid: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}price_paid'],
      ),
      purchasedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}purchased_at'],
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      ),
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}finished_at'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      spineColor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spine_color'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      ),
      pastReads: $BooksTable.$converterpastReads.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}past_reads'],
        )!,
      ),
      categories: $BooksTable.$convertercategories.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}categories'],
        )!,
      ),
      heightMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_mm'],
      ),
      widthMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}width_mm'],
      ),
      thicknessMm: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}thickness_mm'],
      ),
      sizeClass: $BooksTable.$convertersizeClassn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}size_class'],
        ),
      ),
      spinePhoto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spine_photo'],
      ),
      spinePhotoKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spine_photo_key'],
      ),
      coverPhotoKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_photo_key'],
      ),
      spineFinish: $BooksTable.$converterspineFinishn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}spine_finish'],
        ),
      ),
    );
  }

  @override
  $BooksTable createAlias(String alias) {
    return $BooksTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterauthors =
      const StringListConverter();
  static JsonTypeConverter2<BookStatus, String, String> $converterstatus =
      const EnumNameConverter<BookStatus>(BookStatus.values);
  static TypeConverter<List<BookRead>, String> $converterpastReads =
      const BookReadsConverter();
  static TypeConverter<List<String>, String> $convertercategories =
      const StringListConverter();
  static JsonTypeConverter2<SizeClass, String, String> $convertersizeClass =
      const EnumNameConverter<SizeClass>(SizeClass.values);
  static JsonTypeConverter2<SizeClass?, String?, String?> $convertersizeClassn =
      JsonTypeConverter2.asNullable($convertersizeClass);
  static JsonTypeConverter2<SpineFinish, String, String> $converterspineFinish =
      const EnumNameConverter<SpineFinish>(SpineFinish.values);
  static JsonTypeConverter2<SpineFinish?, String?, String?>
  $converterspineFinishn = JsonTypeConverter2.asNullable($converterspineFinish);
}

class BookRow extends DataClass implements Insertable<BookRow> {
  final int updatedAt;
  final int? deletedAt;
  final bool unsent;
  final bool aside;
  final String id;
  final String title;
  final List<String> authors;
  final int? pageCount;
  final String? coverUrl;
  final String? coverPath;
  final String? isbn;
  final String? googleBooksId;
  final BookStatus status;
  final String pileId;
  final double? pricePaid;
  final DateTime? purchasedAt;
  final DateTime addedAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int? rating;
  final String? notes;
  final int? spineColor;
  final int? sortOrder;
  final List<BookRead> pastReads;
  final List<String> categories;
  final double? heightMm;
  final double? widthMm;
  final double? thicknessMm;
  final SizeClass? sizeClass;
  final String? spinePhoto;
  final String? spinePhotoKey;
  final String? coverPhotoKey;
  final SpineFinish? spineFinish;
  const BookRow({
    required this.updatedAt,
    this.deletedAt,
    required this.unsent,
    required this.aside,
    required this.id,
    required this.title,
    required this.authors,
    this.pageCount,
    this.coverUrl,
    this.coverPath,
    this.isbn,
    this.googleBooksId,
    required this.status,
    required this.pileId,
    this.pricePaid,
    this.purchasedAt,
    required this.addedAt,
    this.startedAt,
    this.finishedAt,
    this.rating,
    this.notes,
    this.spineColor,
    this.sortOrder,
    required this.pastReads,
    required this.categories,
    this.heightMm,
    this.widthMm,
    this.thicknessMm,
    this.sizeClass,
    this.spinePhoto,
    this.spinePhotoKey,
    this.coverPhotoKey,
    this.spineFinish,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['unsent'] = Variable<bool>(unsent);
    map['aside'] = Variable<bool>(aside);
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    {
      map['authors'] = Variable<String>(
        $BooksTable.$converterauthors.toSql(authors),
      );
    }
    if (!nullToAbsent || pageCount != null) {
      map['page_count'] = Variable<int>(pageCount);
    }
    if (!nullToAbsent || coverUrl != null) {
      map['cover_url'] = Variable<String>(coverUrl);
    }
    if (!nullToAbsent || coverPath != null) {
      map['cover_path'] = Variable<String>(coverPath);
    }
    if (!nullToAbsent || isbn != null) {
      map['isbn'] = Variable<String>(isbn);
    }
    if (!nullToAbsent || googleBooksId != null) {
      map['google_books_id'] = Variable<String>(googleBooksId);
    }
    {
      map['status'] = Variable<String>(
        $BooksTable.$converterstatus.toSql(status),
      );
    }
    map['pile_id'] = Variable<String>(pileId);
    if (!nullToAbsent || pricePaid != null) {
      map['price_paid'] = Variable<double>(pricePaid);
    }
    if (!nullToAbsent || purchasedAt != null) {
      map['purchased_at'] = Variable<DateTime>(purchasedAt);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<DateTime>(startedAt);
    }
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<DateTime>(finishedAt);
    }
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || spineColor != null) {
      map['spine_color'] = Variable<int>(spineColor);
    }
    if (!nullToAbsent || sortOrder != null) {
      map['sort_order'] = Variable<int>(sortOrder);
    }
    {
      map['past_reads'] = Variable<String>(
        $BooksTable.$converterpastReads.toSql(pastReads),
      );
    }
    {
      map['categories'] = Variable<String>(
        $BooksTable.$convertercategories.toSql(categories),
      );
    }
    if (!nullToAbsent || heightMm != null) {
      map['height_mm'] = Variable<double>(heightMm);
    }
    if (!nullToAbsent || widthMm != null) {
      map['width_mm'] = Variable<double>(widthMm);
    }
    if (!nullToAbsent || thicknessMm != null) {
      map['thickness_mm'] = Variable<double>(thicknessMm);
    }
    if (!nullToAbsent || sizeClass != null) {
      map['size_class'] = Variable<String>(
        $BooksTable.$convertersizeClassn.toSql(sizeClass),
      );
    }
    if (!nullToAbsent || spinePhoto != null) {
      map['spine_photo'] = Variable<String>(spinePhoto);
    }
    if (!nullToAbsent || spinePhotoKey != null) {
      map['spine_photo_key'] = Variable<String>(spinePhotoKey);
    }
    if (!nullToAbsent || coverPhotoKey != null) {
      map['cover_photo_key'] = Variable<String>(coverPhotoKey);
    }
    if (!nullToAbsent || spineFinish != null) {
      map['spine_finish'] = Variable<String>(
        $BooksTable.$converterspineFinishn.toSql(spineFinish),
      );
    }
    return map;
  }

  BooksCompanion toCompanion(bool nullToAbsent) {
    return BooksCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      unsent: Value(unsent),
      aside: Value(aside),
      id: Value(id),
      title: Value(title),
      authors: Value(authors),
      pageCount: pageCount == null && nullToAbsent
          ? const Value.absent()
          : Value(pageCount),
      coverUrl: coverUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(coverUrl),
      coverPath: coverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPath),
      isbn: isbn == null && nullToAbsent ? const Value.absent() : Value(isbn),
      googleBooksId: googleBooksId == null && nullToAbsent
          ? const Value.absent()
          : Value(googleBooksId),
      status: Value(status),
      pileId: Value(pileId),
      pricePaid: pricePaid == null && nullToAbsent
          ? const Value.absent()
          : Value(pricePaid),
      purchasedAt: purchasedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(purchasedAt),
      addedAt: Value(addedAt),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      spineColor: spineColor == null && nullToAbsent
          ? const Value.absent()
          : Value(spineColor),
      sortOrder: sortOrder == null && nullToAbsent
          ? const Value.absent()
          : Value(sortOrder),
      pastReads: Value(pastReads),
      categories: Value(categories),
      heightMm: heightMm == null && nullToAbsent
          ? const Value.absent()
          : Value(heightMm),
      widthMm: widthMm == null && nullToAbsent
          ? const Value.absent()
          : Value(widthMm),
      thicknessMm: thicknessMm == null && nullToAbsent
          ? const Value.absent()
          : Value(thicknessMm),
      sizeClass: sizeClass == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeClass),
      spinePhoto: spinePhoto == null && nullToAbsent
          ? const Value.absent()
          : Value(spinePhoto),
      spinePhotoKey: spinePhotoKey == null && nullToAbsent
          ? const Value.absent()
          : Value(spinePhotoKey),
      coverPhotoKey: coverPhotoKey == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPhotoKey),
      spineFinish: spineFinish == null && nullToAbsent
          ? const Value.absent()
          : Value(spineFinish),
    );
  }

  factory BookRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BookRow(
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      unsent: serializer.fromJson<bool>(json['unsent']),
      aside: serializer.fromJson<bool>(json['aside']),
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      authors: serializer.fromJson<List<String>>(json['authors']),
      pageCount: serializer.fromJson<int?>(json['pageCount']),
      coverUrl: serializer.fromJson<String?>(json['coverUrl']),
      coverPath: serializer.fromJson<String?>(json['coverPath']),
      isbn: serializer.fromJson<String?>(json['isbn']),
      googleBooksId: serializer.fromJson<String?>(json['googleBooksId']),
      status: $BooksTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      pileId: serializer.fromJson<String>(json['pileId']),
      pricePaid: serializer.fromJson<double?>(json['pricePaid']),
      purchasedAt: serializer.fromJson<DateTime?>(json['purchasedAt']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      startedAt: serializer.fromJson<DateTime?>(json['startedAt']),
      finishedAt: serializer.fromJson<DateTime?>(json['finishedAt']),
      rating: serializer.fromJson<int?>(json['rating']),
      notes: serializer.fromJson<String?>(json['notes']),
      spineColor: serializer.fromJson<int?>(json['spineColor']),
      sortOrder: serializer.fromJson<int?>(json['sortOrder']),
      pastReads: serializer.fromJson<List<BookRead>>(json['pastReads']),
      categories: serializer.fromJson<List<String>>(json['categories']),
      heightMm: serializer.fromJson<double?>(json['heightMm']),
      widthMm: serializer.fromJson<double?>(json['widthMm']),
      thicknessMm: serializer.fromJson<double?>(json['thicknessMm']),
      sizeClass: $BooksTable.$convertersizeClassn.fromJson(
        serializer.fromJson<String?>(json['sizeClass']),
      ),
      spinePhoto: serializer.fromJson<String?>(json['spinePhoto']),
      spinePhotoKey: serializer.fromJson<String?>(json['spinePhotoKey']),
      coverPhotoKey: serializer.fromJson<String?>(json['coverPhotoKey']),
      spineFinish: $BooksTable.$converterspineFinishn.fromJson(
        serializer.fromJson<String?>(json['spineFinish']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'unsent': serializer.toJson<bool>(unsent),
      'aside': serializer.toJson<bool>(aside),
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'authors': serializer.toJson<List<String>>(authors),
      'pageCount': serializer.toJson<int?>(pageCount),
      'coverUrl': serializer.toJson<String?>(coverUrl),
      'coverPath': serializer.toJson<String?>(coverPath),
      'isbn': serializer.toJson<String?>(isbn),
      'googleBooksId': serializer.toJson<String?>(googleBooksId),
      'status': serializer.toJson<String>(
        $BooksTable.$converterstatus.toJson(status),
      ),
      'pileId': serializer.toJson<String>(pileId),
      'pricePaid': serializer.toJson<double?>(pricePaid),
      'purchasedAt': serializer.toJson<DateTime?>(purchasedAt),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'startedAt': serializer.toJson<DateTime?>(startedAt),
      'finishedAt': serializer.toJson<DateTime?>(finishedAt),
      'rating': serializer.toJson<int?>(rating),
      'notes': serializer.toJson<String?>(notes),
      'spineColor': serializer.toJson<int?>(spineColor),
      'sortOrder': serializer.toJson<int?>(sortOrder),
      'pastReads': serializer.toJson<List<BookRead>>(pastReads),
      'categories': serializer.toJson<List<String>>(categories),
      'heightMm': serializer.toJson<double?>(heightMm),
      'widthMm': serializer.toJson<double?>(widthMm),
      'thicknessMm': serializer.toJson<double?>(thicknessMm),
      'sizeClass': serializer.toJson<String?>(
        $BooksTable.$convertersizeClassn.toJson(sizeClass),
      ),
      'spinePhoto': serializer.toJson<String?>(spinePhoto),
      'spinePhotoKey': serializer.toJson<String?>(spinePhotoKey),
      'coverPhotoKey': serializer.toJson<String?>(coverPhotoKey),
      'spineFinish': serializer.toJson<String?>(
        $BooksTable.$converterspineFinishn.toJson(spineFinish),
      ),
    };
  }

  BookRow copyWith({
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    bool? unsent,
    bool? aside,
    String? id,
    String? title,
    List<String>? authors,
    Value<int?> pageCount = const Value.absent(),
    Value<String?> coverUrl = const Value.absent(),
    Value<String?> coverPath = const Value.absent(),
    Value<String?> isbn = const Value.absent(),
    Value<String?> googleBooksId = const Value.absent(),
    BookStatus? status,
    String? pileId,
    Value<double?> pricePaid = const Value.absent(),
    Value<DateTime?> purchasedAt = const Value.absent(),
    DateTime? addedAt,
    Value<DateTime?> startedAt = const Value.absent(),
    Value<DateTime?> finishedAt = const Value.absent(),
    Value<int?> rating = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<int?> spineColor = const Value.absent(),
    Value<int?> sortOrder = const Value.absent(),
    List<BookRead>? pastReads,
    List<String>? categories,
    Value<double?> heightMm = const Value.absent(),
    Value<double?> widthMm = const Value.absent(),
    Value<double?> thicknessMm = const Value.absent(),
    Value<SizeClass?> sizeClass = const Value.absent(),
    Value<String?> spinePhoto = const Value.absent(),
    Value<String?> spinePhotoKey = const Value.absent(),
    Value<String?> coverPhotoKey = const Value.absent(),
    Value<SpineFinish?> spineFinish = const Value.absent(),
  }) => BookRow(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    unsent: unsent ?? this.unsent,
    aside: aside ?? this.aside,
    id: id ?? this.id,
    title: title ?? this.title,
    authors: authors ?? this.authors,
    pageCount: pageCount.present ? pageCount.value : this.pageCount,
    coverUrl: coverUrl.present ? coverUrl.value : this.coverUrl,
    coverPath: coverPath.present ? coverPath.value : this.coverPath,
    isbn: isbn.present ? isbn.value : this.isbn,
    googleBooksId: googleBooksId.present
        ? googleBooksId.value
        : this.googleBooksId,
    status: status ?? this.status,
    pileId: pileId ?? this.pileId,
    pricePaid: pricePaid.present ? pricePaid.value : this.pricePaid,
    purchasedAt: purchasedAt.present ? purchasedAt.value : this.purchasedAt,
    addedAt: addedAt ?? this.addedAt,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    rating: rating.present ? rating.value : this.rating,
    notes: notes.present ? notes.value : this.notes,
    spineColor: spineColor.present ? spineColor.value : this.spineColor,
    sortOrder: sortOrder.present ? sortOrder.value : this.sortOrder,
    pastReads: pastReads ?? this.pastReads,
    categories: categories ?? this.categories,
    heightMm: heightMm.present ? heightMm.value : this.heightMm,
    widthMm: widthMm.present ? widthMm.value : this.widthMm,
    thicknessMm: thicknessMm.present ? thicknessMm.value : this.thicknessMm,
    sizeClass: sizeClass.present ? sizeClass.value : this.sizeClass,
    spinePhoto: spinePhoto.present ? spinePhoto.value : this.spinePhoto,
    spinePhotoKey: spinePhotoKey.present
        ? spinePhotoKey.value
        : this.spinePhotoKey,
    coverPhotoKey: coverPhotoKey.present
        ? coverPhotoKey.value
        : this.coverPhotoKey,
    spineFinish: spineFinish.present ? spineFinish.value : this.spineFinish,
  );
  BookRow copyWithCompanion(BooksCompanion data) {
    return BookRow(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      unsent: data.unsent.present ? data.unsent.value : this.unsent,
      aside: data.aside.present ? data.aside.value : this.aside,
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      authors: data.authors.present ? data.authors.value : this.authors,
      pageCount: data.pageCount.present ? data.pageCount.value : this.pageCount,
      coverUrl: data.coverUrl.present ? data.coverUrl.value : this.coverUrl,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      isbn: data.isbn.present ? data.isbn.value : this.isbn,
      googleBooksId: data.googleBooksId.present
          ? data.googleBooksId.value
          : this.googleBooksId,
      status: data.status.present ? data.status.value : this.status,
      pileId: data.pileId.present ? data.pileId.value : this.pileId,
      pricePaid: data.pricePaid.present ? data.pricePaid.value : this.pricePaid,
      purchasedAt: data.purchasedAt.present
          ? data.purchasedAt.value
          : this.purchasedAt,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      rating: data.rating.present ? data.rating.value : this.rating,
      notes: data.notes.present ? data.notes.value : this.notes,
      spineColor: data.spineColor.present
          ? data.spineColor.value
          : this.spineColor,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      pastReads: data.pastReads.present ? data.pastReads.value : this.pastReads,
      categories: data.categories.present
          ? data.categories.value
          : this.categories,
      heightMm: data.heightMm.present ? data.heightMm.value : this.heightMm,
      widthMm: data.widthMm.present ? data.widthMm.value : this.widthMm,
      thicknessMm: data.thicknessMm.present
          ? data.thicknessMm.value
          : this.thicknessMm,
      sizeClass: data.sizeClass.present ? data.sizeClass.value : this.sizeClass,
      spinePhoto: data.spinePhoto.present
          ? data.spinePhoto.value
          : this.spinePhoto,
      spinePhotoKey: data.spinePhotoKey.present
          ? data.spinePhotoKey.value
          : this.spinePhotoKey,
      coverPhotoKey: data.coverPhotoKey.present
          ? data.coverPhotoKey.value
          : this.coverPhotoKey,
      spineFinish: data.spineFinish.present
          ? data.spineFinish.value
          : this.spineFinish,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BookRow(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('authors: $authors, ')
          ..write('pageCount: $pageCount, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('coverPath: $coverPath, ')
          ..write('isbn: $isbn, ')
          ..write('googleBooksId: $googleBooksId, ')
          ..write('status: $status, ')
          ..write('pileId: $pileId, ')
          ..write('pricePaid: $pricePaid, ')
          ..write('purchasedAt: $purchasedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('spineColor: $spineColor, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('pastReads: $pastReads, ')
          ..write('categories: $categories, ')
          ..write('heightMm: $heightMm, ')
          ..write('widthMm: $widthMm, ')
          ..write('thicknessMm: $thicknessMm, ')
          ..write('sizeClass: $sizeClass, ')
          ..write('spinePhoto: $spinePhoto, ')
          ..write('spinePhotoKey: $spinePhotoKey, ')
          ..write('coverPhotoKey: $coverPhotoKey, ')
          ..write('spineFinish: $spineFinish')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    title,
    authors,
    pageCount,
    coverUrl,
    coverPath,
    isbn,
    googleBooksId,
    status,
    pileId,
    pricePaid,
    purchasedAt,
    addedAt,
    startedAt,
    finishedAt,
    rating,
    notes,
    spineColor,
    sortOrder,
    pastReads,
    categories,
    heightMm,
    widthMm,
    thicknessMm,
    sizeClass,
    spinePhoto,
    spinePhotoKey,
    coverPhotoKey,
    spineFinish,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BookRow &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.unsent == this.unsent &&
          other.aside == this.aside &&
          other.id == this.id &&
          other.title == this.title &&
          other.authors == this.authors &&
          other.pageCount == this.pageCount &&
          other.coverUrl == this.coverUrl &&
          other.coverPath == this.coverPath &&
          other.isbn == this.isbn &&
          other.googleBooksId == this.googleBooksId &&
          other.status == this.status &&
          other.pileId == this.pileId &&
          other.pricePaid == this.pricePaid &&
          other.purchasedAt == this.purchasedAt &&
          other.addedAt == this.addedAt &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.rating == this.rating &&
          other.notes == this.notes &&
          other.spineColor == this.spineColor &&
          other.sortOrder == this.sortOrder &&
          other.pastReads == this.pastReads &&
          other.categories == this.categories &&
          other.heightMm == this.heightMm &&
          other.widthMm == this.widthMm &&
          other.thicknessMm == this.thicknessMm &&
          other.sizeClass == this.sizeClass &&
          other.spinePhoto == this.spinePhoto &&
          other.spinePhotoKey == this.spinePhotoKey &&
          other.coverPhotoKey == this.coverPhotoKey &&
          other.spineFinish == this.spineFinish);
}

class BooksCompanion extends UpdateCompanion<BookRow> {
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<bool> unsent;
  final Value<bool> aside;
  final Value<String> id;
  final Value<String> title;
  final Value<List<String>> authors;
  final Value<int?> pageCount;
  final Value<String?> coverUrl;
  final Value<String?> coverPath;
  final Value<String?> isbn;
  final Value<String?> googleBooksId;
  final Value<BookStatus> status;
  final Value<String> pileId;
  final Value<double?> pricePaid;
  final Value<DateTime?> purchasedAt;
  final Value<DateTime> addedAt;
  final Value<DateTime?> startedAt;
  final Value<DateTime?> finishedAt;
  final Value<int?> rating;
  final Value<String?> notes;
  final Value<int?> spineColor;
  final Value<int?> sortOrder;
  final Value<List<BookRead>> pastReads;
  final Value<List<String>> categories;
  final Value<double?> heightMm;
  final Value<double?> widthMm;
  final Value<double?> thicknessMm;
  final Value<SizeClass?> sizeClass;
  final Value<String?> spinePhoto;
  final Value<String?> spinePhotoKey;
  final Value<String?> coverPhotoKey;
  final Value<SpineFinish?> spineFinish;
  final Value<int> rowid;
  const BooksCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.authors = const Value.absent(),
    this.pageCount = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.isbn = const Value.absent(),
    this.googleBooksId = const Value.absent(),
    this.status = const Value.absent(),
    this.pileId = const Value.absent(),
    this.pricePaid = const Value.absent(),
    this.purchasedAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.spineColor = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.pastReads = const Value.absent(),
    this.categories = const Value.absent(),
    this.heightMm = const Value.absent(),
    this.widthMm = const Value.absent(),
    this.thicknessMm = const Value.absent(),
    this.sizeClass = const Value.absent(),
    this.spinePhoto = const Value.absent(),
    this.spinePhotoKey = const Value.absent(),
    this.coverPhotoKey = const Value.absent(),
    this.spineFinish = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  BooksCompanion.insert({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    required String id,
    required String title,
    required List<String> authors,
    this.pageCount = const Value.absent(),
    this.coverUrl = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.isbn = const Value.absent(),
    this.googleBooksId = const Value.absent(),
    required BookStatus status,
    required String pileId,
    this.pricePaid = const Value.absent(),
    this.purchasedAt = const Value.absent(),
    required DateTime addedAt,
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rating = const Value.absent(),
    this.notes = const Value.absent(),
    this.spineColor = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.pastReads = const Value.absent(),
    this.categories = const Value.absent(),
    this.heightMm = const Value.absent(),
    this.widthMm = const Value.absent(),
    this.thicknessMm = const Value.absent(),
    this.sizeClass = const Value.absent(),
    this.spinePhoto = const Value.absent(),
    this.spinePhotoKey = const Value.absent(),
    this.coverPhotoKey = const Value.absent(),
    this.spineFinish = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       authors = Value(authors),
       status = Value(status),
       pileId = Value(pileId),
       addedAt = Value(addedAt);
  static Insertable<BookRow> custom({
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? unsent,
    Expression<bool>? aside,
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? authors,
    Expression<int>? pageCount,
    Expression<String>? coverUrl,
    Expression<String>? coverPath,
    Expression<String>? isbn,
    Expression<String>? googleBooksId,
    Expression<String>? status,
    Expression<String>? pileId,
    Expression<double>? pricePaid,
    Expression<DateTime>? purchasedAt,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? finishedAt,
    Expression<int>? rating,
    Expression<String>? notes,
    Expression<int>? spineColor,
    Expression<int>? sortOrder,
    Expression<String>? pastReads,
    Expression<String>? categories,
    Expression<double>? heightMm,
    Expression<double>? widthMm,
    Expression<double>? thicknessMm,
    Expression<String>? sizeClass,
    Expression<String>? spinePhoto,
    Expression<String>? spinePhotoKey,
    Expression<String>? coverPhotoKey,
    Expression<String>? spineFinish,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (unsent != null) 'unsent': unsent,
      if (aside != null) 'aside': aside,
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (authors != null) 'authors': authors,
      if (pageCount != null) 'page_count': pageCount,
      if (coverUrl != null) 'cover_url': coverUrl,
      if (coverPath != null) 'cover_path': coverPath,
      if (isbn != null) 'isbn': isbn,
      if (googleBooksId != null) 'google_books_id': googleBooksId,
      if (status != null) 'status': status,
      if (pileId != null) 'pile_id': pileId,
      if (pricePaid != null) 'price_paid': pricePaid,
      if (purchasedAt != null) 'purchased_at': purchasedAt,
      if (addedAt != null) 'added_at': addedAt,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rating != null) 'rating': rating,
      if (notes != null) 'notes': notes,
      if (spineColor != null) 'spine_color': spineColor,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (pastReads != null) 'past_reads': pastReads,
      if (categories != null) 'categories': categories,
      if (heightMm != null) 'height_mm': heightMm,
      if (widthMm != null) 'width_mm': widthMm,
      if (thicknessMm != null) 'thickness_mm': thicknessMm,
      if (sizeClass != null) 'size_class': sizeClass,
      if (spinePhoto != null) 'spine_photo': spinePhoto,
      if (spinePhotoKey != null) 'spine_photo_key': spinePhotoKey,
      if (coverPhotoKey != null) 'cover_photo_key': coverPhotoKey,
      if (spineFinish != null) 'spine_finish': spineFinish,
      if (rowid != null) 'rowid': rowid,
    });
  }

  BooksCompanion copyWith({
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<bool>? unsent,
    Value<bool>? aside,
    Value<String>? id,
    Value<String>? title,
    Value<List<String>>? authors,
    Value<int?>? pageCount,
    Value<String?>? coverUrl,
    Value<String?>? coverPath,
    Value<String?>? isbn,
    Value<String?>? googleBooksId,
    Value<BookStatus>? status,
    Value<String>? pileId,
    Value<double?>? pricePaid,
    Value<DateTime?>? purchasedAt,
    Value<DateTime>? addedAt,
    Value<DateTime?>? startedAt,
    Value<DateTime?>? finishedAt,
    Value<int?>? rating,
    Value<String?>? notes,
    Value<int?>? spineColor,
    Value<int?>? sortOrder,
    Value<List<BookRead>>? pastReads,
    Value<List<String>>? categories,
    Value<double?>? heightMm,
    Value<double?>? widthMm,
    Value<double?>? thicknessMm,
    Value<SizeClass?>? sizeClass,
    Value<String?>? spinePhoto,
    Value<String?>? spinePhotoKey,
    Value<String?>? coverPhotoKey,
    Value<SpineFinish?>? spineFinish,
    Value<int>? rowid,
  }) {
    return BooksCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      unsent: unsent ?? this.unsent,
      aside: aside ?? this.aside,
      id: id ?? this.id,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      pageCount: pageCount ?? this.pageCount,
      coverUrl: coverUrl ?? this.coverUrl,
      coverPath: coverPath ?? this.coverPath,
      isbn: isbn ?? this.isbn,
      googleBooksId: googleBooksId ?? this.googleBooksId,
      status: status ?? this.status,
      pileId: pileId ?? this.pileId,
      pricePaid: pricePaid ?? this.pricePaid,
      purchasedAt: purchasedAt ?? this.purchasedAt,
      addedAt: addedAt ?? this.addedAt,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      rating: rating ?? this.rating,
      notes: notes ?? this.notes,
      spineColor: spineColor ?? this.spineColor,
      sortOrder: sortOrder ?? this.sortOrder,
      pastReads: pastReads ?? this.pastReads,
      categories: categories ?? this.categories,
      heightMm: heightMm ?? this.heightMm,
      widthMm: widthMm ?? this.widthMm,
      thicknessMm: thicknessMm ?? this.thicknessMm,
      sizeClass: sizeClass ?? this.sizeClass,
      spinePhoto: spinePhoto ?? this.spinePhoto,
      spinePhotoKey: spinePhotoKey ?? this.spinePhotoKey,
      coverPhotoKey: coverPhotoKey ?? this.coverPhotoKey,
      spineFinish: spineFinish ?? this.spineFinish,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (unsent.present) {
      map['unsent'] = Variable<bool>(unsent.value);
    }
    if (aside.present) {
      map['aside'] = Variable<bool>(aside.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (authors.present) {
      map['authors'] = Variable<String>(
        $BooksTable.$converterauthors.toSql(authors.value),
      );
    }
    if (pageCount.present) {
      map['page_count'] = Variable<int>(pageCount.value);
    }
    if (coverUrl.present) {
      map['cover_url'] = Variable<String>(coverUrl.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (isbn.present) {
      map['isbn'] = Variable<String>(isbn.value);
    }
    if (googleBooksId.present) {
      map['google_books_id'] = Variable<String>(googleBooksId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $BooksTable.$converterstatus.toSql(status.value),
      );
    }
    if (pileId.present) {
      map['pile_id'] = Variable<String>(pileId.value);
    }
    if (pricePaid.present) {
      map['price_paid'] = Variable<double>(pricePaid.value);
    }
    if (purchasedAt.present) {
      map['purchased_at'] = Variable<DateTime>(purchasedAt.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<DateTime>(finishedAt.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (spineColor.present) {
      map['spine_color'] = Variable<int>(spineColor.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (pastReads.present) {
      map['past_reads'] = Variable<String>(
        $BooksTable.$converterpastReads.toSql(pastReads.value),
      );
    }
    if (categories.present) {
      map['categories'] = Variable<String>(
        $BooksTable.$convertercategories.toSql(categories.value),
      );
    }
    if (heightMm.present) {
      map['height_mm'] = Variable<double>(heightMm.value);
    }
    if (widthMm.present) {
      map['width_mm'] = Variable<double>(widthMm.value);
    }
    if (thicknessMm.present) {
      map['thickness_mm'] = Variable<double>(thicknessMm.value);
    }
    if (sizeClass.present) {
      map['size_class'] = Variable<String>(
        $BooksTable.$convertersizeClassn.toSql(sizeClass.value),
      );
    }
    if (spinePhoto.present) {
      map['spine_photo'] = Variable<String>(spinePhoto.value);
    }
    if (spinePhotoKey.present) {
      map['spine_photo_key'] = Variable<String>(spinePhotoKey.value);
    }
    if (coverPhotoKey.present) {
      map['cover_photo_key'] = Variable<String>(coverPhotoKey.value);
    }
    if (spineFinish.present) {
      map['spine_finish'] = Variable<String>(
        $BooksTable.$converterspineFinishn.toSql(spineFinish.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BooksCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('authors: $authors, ')
          ..write('pageCount: $pageCount, ')
          ..write('coverUrl: $coverUrl, ')
          ..write('coverPath: $coverPath, ')
          ..write('isbn: $isbn, ')
          ..write('googleBooksId: $googleBooksId, ')
          ..write('status: $status, ')
          ..write('pileId: $pileId, ')
          ..write('pricePaid: $pricePaid, ')
          ..write('purchasedAt: $purchasedAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rating: $rating, ')
          ..write('notes: $notes, ')
          ..write('spineColor: $spineColor, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('pastReads: $pastReads, ')
          ..write('categories: $categories, ')
          ..write('heightMm: $heightMm, ')
          ..write('widthMm: $widthMm, ')
          ..write('thicknessMm: $thicknessMm, ')
          ..write('sizeClass: $sizeClass, ')
          ..write('spinePhoto: $spinePhoto, ')
          ..write('spinePhotoKey: $spinePhotoKey, ')
          ..write('coverPhotoKey: $coverPhotoKey, ')
          ..write('spineFinish: $spineFinish, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PileScatterTable extends PileScatter
    with TableInfo<$PileScatterTable, ScatterRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PileScatterTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pileIdMeta = const VerificationMeta('pileId');
  @override
  late final GeneratedColumn<String> pileId = GeneratedColumn<String>(
    'pile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES piles (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES books (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _angleMeta = const VerificationMeta('angle');
  @override
  late final GeneratedColumn<double> angle = GeneratedColumn<double>(
    'angle',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [pileId, bookId, x, y, angle];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pile_scatter';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScatterRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pile_id')) {
      context.handle(
        _pileIdMeta,
        pileId.isAcceptableOrUnknown(data['pile_id']!, _pileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pileIdMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('angle')) {
      context.handle(
        _angleMeta,
        angle.isAcceptableOrUnknown(data['angle']!, _angleMeta),
      );
    } else if (isInserting) {
      context.missing(_angleMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pileId, bookId};
  @override
  ScatterRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScatterRow(
      pileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pile_id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      angle: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}angle'],
      )!,
    );
  }

  @override
  $PileScatterTable createAlias(String alias) {
    return $PileScatterTable(attachedDatabase, alias);
  }
}

class ScatterRow extends DataClass implements Insertable<ScatterRow> {
  final String pileId;
  final String bookId;
  final double x;
  final double y;
  final double angle;
  const ScatterRow({
    required this.pileId,
    required this.bookId,
    required this.x,
    required this.y,
    required this.angle,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pile_id'] = Variable<String>(pileId);
    map['book_id'] = Variable<String>(bookId);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['angle'] = Variable<double>(angle);
    return map;
  }

  PileScatterCompanion toCompanion(bool nullToAbsent) {
    return PileScatterCompanion(
      pileId: Value(pileId),
      bookId: Value(bookId),
      x: Value(x),
      y: Value(y),
      angle: Value(angle),
    );
  }

  factory ScatterRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScatterRow(
      pileId: serializer.fromJson<String>(json['pileId']),
      bookId: serializer.fromJson<String>(json['bookId']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      angle: serializer.fromJson<double>(json['angle']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pileId': serializer.toJson<String>(pileId),
      'bookId': serializer.toJson<String>(bookId),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'angle': serializer.toJson<double>(angle),
    };
  }

  ScatterRow copyWith({
    String? pileId,
    String? bookId,
    double? x,
    double? y,
    double? angle,
  }) => ScatterRow(
    pileId: pileId ?? this.pileId,
    bookId: bookId ?? this.bookId,
    x: x ?? this.x,
    y: y ?? this.y,
    angle: angle ?? this.angle,
  );
  ScatterRow copyWithCompanion(PileScatterCompanion data) {
    return ScatterRow(
      pileId: data.pileId.present ? data.pileId.value : this.pileId,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      angle: data.angle.present ? data.angle.value : this.angle,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScatterRow(')
          ..write('pileId: $pileId, ')
          ..write('bookId: $bookId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('angle: $angle')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pileId, bookId, x, y, angle);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScatterRow &&
          other.pileId == this.pileId &&
          other.bookId == this.bookId &&
          other.x == this.x &&
          other.y == this.y &&
          other.angle == this.angle);
}

class PileScatterCompanion extends UpdateCompanion<ScatterRow> {
  final Value<String> pileId;
  final Value<String> bookId;
  final Value<double> x;
  final Value<double> y;
  final Value<double> angle;
  final Value<int> rowid;
  const PileScatterCompanion({
    this.pileId = const Value.absent(),
    this.bookId = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.angle = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PileScatterCompanion.insert({
    required String pileId,
    required String bookId,
    required double x,
    required double y,
    required double angle,
    this.rowid = const Value.absent(),
  }) : pileId = Value(pileId),
       bookId = Value(bookId),
       x = Value(x),
       y = Value(y),
       angle = Value(angle);
  static Insertable<ScatterRow> custom({
    Expression<String>? pileId,
    Expression<String>? bookId,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? angle,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (pileId != null) 'pile_id': pileId,
      if (bookId != null) 'book_id': bookId,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (angle != null) 'angle': angle,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PileScatterCompanion copyWith({
    Value<String>? pileId,
    Value<String>? bookId,
    Value<double>? x,
    Value<double>? y,
    Value<double>? angle,
    Value<int>? rowid,
  }) {
    return PileScatterCompanion(
      pileId: pileId ?? this.pileId,
      bookId: bookId ?? this.bookId,
      x: x ?? this.x,
      y: y ?? this.y,
      angle: angle ?? this.angle,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pileId.present) {
      map['pile_id'] = Variable<String>(pileId.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (angle.present) {
      map['angle'] = Variable<double>(angle.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PileScatterCompanion(')
          ..write('pileId: $pileId, ')
          ..write('bookId: $bookId, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('angle: $angle, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExploreSwipesTable extends ExploreSwipes
    with TableInfo<$ExploreSwipesTable, SwipeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExploreSwipesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookKeyMeta = const VerificationMeta(
    'bookKey',
  );
  @override
  late final GeneratedColumn<String> bookKey = GeneratedColumn<String>(
    'book_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
  @override
  late final GeneratedColumnWithTypeConverter<List<String>, String> authors =
      GeneratedColumn<String>(
        'authors',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<List<String>>($ExploreSwipesTable.$converterauthors);
  @override
  late final GeneratedColumnWithTypeConverter<SwipeDirection, String>
  direction = GeneratedColumn<String>(
    'direction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SwipeDirection>($ExploreSwipesTable.$converterdirection);
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unsentMeta = const VerificationMeta('unsent');
  @override
  late final GeneratedColumn<bool> unsent = GeneratedColumn<bool>(
    'unsent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookKey,
    title,
    authors,
    direction,
    at,
    reason,
    deletedAt,
    unsent,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'explore_swipes';
  @override
  VerificationContext validateIntegrity(
    Insertable<SwipeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_key')) {
      context.handle(
        _bookKeyMeta,
        bookKey.isAcceptableOrUnknown(data['book_key']!, _bookKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_bookKeyMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('unsent')) {
      context.handle(
        _unsentMeta,
        unsent.isAcceptableOrUnknown(data['unsent']!, _unsentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SwipeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SwipeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_key'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      authors: $ExploreSwipesTable.$converterauthors.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}authors'],
        )!,
      ),
      direction: $ExploreSwipesTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      unsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsent'],
      )!,
    );
  }

  @override
  $ExploreSwipesTable createAlias(String alias) {
    return $ExploreSwipesTable(attachedDatabase, alias);
  }

  static TypeConverter<List<String>, String> $converterauthors =
      const StringListConverter();
  static JsonTypeConverter2<SwipeDirection, String, String>
  $converterdirection = const EnumNameConverter<SwipeDirection>(
    SwipeDirection.values,
  );
}

class SwipeRow extends DataClass implements Insertable<SwipeRow> {
  final String id;
  final String bookKey;
  final String title;
  final List<String> authors;
  final SwipeDirection direction;
  final DateTime at;
  final String? reason;
  final int? deletedAt;
  final bool unsent;
  const SwipeRow({
    required this.id,
    required this.bookKey,
    required this.title,
    required this.authors,
    required this.direction,
    required this.at,
    this.reason,
    this.deletedAt,
    required this.unsent,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_key'] = Variable<String>(bookKey);
    map['title'] = Variable<String>(title);
    {
      map['authors'] = Variable<String>(
        $ExploreSwipesTable.$converterauthors.toSql(authors),
      );
    }
    {
      map['direction'] = Variable<String>(
        $ExploreSwipesTable.$converterdirection.toSql(direction),
      );
    }
    map['at'] = Variable<DateTime>(at);
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['unsent'] = Variable<bool>(unsent);
    return map;
  }

  ExploreSwipesCompanion toCompanion(bool nullToAbsent) {
    return ExploreSwipesCompanion(
      id: Value(id),
      bookKey: Value(bookKey),
      title: Value(title),
      authors: Value(authors),
      direction: Value(direction),
      at: Value(at),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      unsent: Value(unsent),
    );
  }

  factory SwipeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SwipeRow(
      id: serializer.fromJson<String>(json['id']),
      bookKey: serializer.fromJson<String>(json['bookKey']),
      title: serializer.fromJson<String>(json['title']),
      authors: serializer.fromJson<List<String>>(json['authors']),
      direction: $ExploreSwipesTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      at: serializer.fromJson<DateTime>(json['at']),
      reason: serializer.fromJson<String?>(json['reason']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      unsent: serializer.fromJson<bool>(json['unsent']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookKey': serializer.toJson<String>(bookKey),
      'title': serializer.toJson<String>(title),
      'authors': serializer.toJson<List<String>>(authors),
      'direction': serializer.toJson<String>(
        $ExploreSwipesTable.$converterdirection.toJson(direction),
      ),
      'at': serializer.toJson<DateTime>(at),
      'reason': serializer.toJson<String?>(reason),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'unsent': serializer.toJson<bool>(unsent),
    };
  }

  SwipeRow copyWith({
    String? id,
    String? bookKey,
    String? title,
    List<String>? authors,
    SwipeDirection? direction,
    DateTime? at,
    Value<String?> reason = const Value.absent(),
    Value<int?> deletedAt = const Value.absent(),
    bool? unsent,
  }) => SwipeRow(
    id: id ?? this.id,
    bookKey: bookKey ?? this.bookKey,
    title: title ?? this.title,
    authors: authors ?? this.authors,
    direction: direction ?? this.direction,
    at: at ?? this.at,
    reason: reason.present ? reason.value : this.reason,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    unsent: unsent ?? this.unsent,
  );
  SwipeRow copyWithCompanion(ExploreSwipesCompanion data) {
    return SwipeRow(
      id: data.id.present ? data.id.value : this.id,
      bookKey: data.bookKey.present ? data.bookKey.value : this.bookKey,
      title: data.title.present ? data.title.value : this.title,
      authors: data.authors.present ? data.authors.value : this.authors,
      direction: data.direction.present ? data.direction.value : this.direction,
      at: data.at.present ? data.at.value : this.at,
      reason: data.reason.present ? data.reason.value : this.reason,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      unsent: data.unsent.present ? data.unsent.value : this.unsent,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SwipeRow(')
          ..write('id: $id, ')
          ..write('bookKey: $bookKey, ')
          ..write('title: $title, ')
          ..write('authors: $authors, ')
          ..write('direction: $direction, ')
          ..write('at: $at, ')
          ..write('reason: $reason, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookKey,
    title,
    authors,
    direction,
    at,
    reason,
    deletedAt,
    unsent,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SwipeRow &&
          other.id == this.id &&
          other.bookKey == this.bookKey &&
          other.title == this.title &&
          other.authors == this.authors &&
          other.direction == this.direction &&
          other.at == this.at &&
          other.reason == this.reason &&
          other.deletedAt == this.deletedAt &&
          other.unsent == this.unsent);
}

class ExploreSwipesCompanion extends UpdateCompanion<SwipeRow> {
  final Value<String> id;
  final Value<String> bookKey;
  final Value<String> title;
  final Value<List<String>> authors;
  final Value<SwipeDirection> direction;
  final Value<DateTime> at;
  final Value<String?> reason;
  final Value<int?> deletedAt;
  final Value<bool> unsent;
  final Value<int> rowid;
  const ExploreSwipesCompanion({
    this.id = const Value.absent(),
    this.bookKey = const Value.absent(),
    this.title = const Value.absent(),
    this.authors = const Value.absent(),
    this.direction = const Value.absent(),
    this.at = const Value.absent(),
    this.reason = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExploreSwipesCompanion.insert({
    required String id,
    required String bookKey,
    required String title,
    required List<String> authors,
    required SwipeDirection direction,
    required DateTime at,
    this.reason = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookKey = Value(bookKey),
       title = Value(title),
       authors = Value(authors),
       direction = Value(direction),
       at = Value(at);
  static Insertable<SwipeRow> custom({
    Expression<String>? id,
    Expression<String>? bookKey,
    Expression<String>? title,
    Expression<String>? authors,
    Expression<String>? direction,
    Expression<DateTime>? at,
    Expression<String>? reason,
    Expression<int>? deletedAt,
    Expression<bool>? unsent,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookKey != null) 'book_key': bookKey,
      if (title != null) 'title': title,
      if (authors != null) 'authors': authors,
      if (direction != null) 'direction': direction,
      if (at != null) 'at': at,
      if (reason != null) 'reason': reason,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (unsent != null) 'unsent': unsent,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExploreSwipesCompanion copyWith({
    Value<String>? id,
    Value<String>? bookKey,
    Value<String>? title,
    Value<List<String>>? authors,
    Value<SwipeDirection>? direction,
    Value<DateTime>? at,
    Value<String?>? reason,
    Value<int?>? deletedAt,
    Value<bool>? unsent,
    Value<int>? rowid,
  }) {
    return ExploreSwipesCompanion(
      id: id ?? this.id,
      bookKey: bookKey ?? this.bookKey,
      title: title ?? this.title,
      authors: authors ?? this.authors,
      direction: direction ?? this.direction,
      at: at ?? this.at,
      reason: reason ?? this.reason,
      deletedAt: deletedAt ?? this.deletedAt,
      unsent: unsent ?? this.unsent,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookKey.present) {
      map['book_key'] = Variable<String>(bookKey.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (authors.present) {
      map['authors'] = Variable<String>(
        $ExploreSwipesTable.$converterauthors.toSql(authors.value),
      );
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $ExploreSwipesTable.$converterdirection.toSql(direction.value),
      );
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (unsent.present) {
      map['unsent'] = Variable<bool>(unsent.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExploreSwipesCompanion(')
          ..write('id: $id, ')
          ..write('bookKey: $bookKey, ')
          ..write('title: $title, ')
          ..write('authors: $authors, ')
          ..write('direction: $direction, ')
          ..write('at: $at, ')
          ..write('reason: $reason, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExploreStashTable extends ExploreStash
    with TableInfo<$ExploreStashTable, StashRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExploreStashTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'explore_stash';
  @override
  VerificationContext validateIntegrity(
    Insertable<StashRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  StashRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StashRow(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $ExploreStashTable createAlias(String alias) {
    return $ExploreStashTable(attachedDatabase, alias);
  }
}

class StashRow extends DataClass implements Insertable<StashRow> {
  final String name;
  final String value;
  const StashRow({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  ExploreStashCompanion toCompanion(bool nullToAbsent) {
    return ExploreStashCompanion(name: Value(name), value: Value(value));
  }

  factory StashRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StashRow(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  StashRow copyWith({String? name, String? value}) =>
      StashRow(name: name ?? this.name, value: value ?? this.value);
  StashRow copyWithCompanion(ExploreStashCompanion data) {
    return StashRow(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StashRow(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StashRow &&
          other.name == this.name &&
          other.value == this.value);
}

class ExploreStashCompanion extends UpdateCompanion<StashRow> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const ExploreStashCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExploreStashCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<StashRow> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExploreStashCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return ExploreStashCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExploreStashCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StatusEventsTable extends StatusEvents
    with TableInfo<$StatusEventsTable, StatusEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatusEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BookStatus?, String> fromStatus =
      GeneratedColumn<String>(
        'from_status',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<BookStatus?>($StatusEventsTable.$converterfromStatusn);
  @override
  late final GeneratedColumnWithTypeConverter<BookStatus, String> toStatus =
      GeneratedColumn<String>(
        'to_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<BookStatus>($StatusEventsTable.$convertertoStatus);
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unsentMeta = const VerificationMeta('unsent');
  @override
  late final GeneratedColumn<bool> unsent = GeneratedColumn<bool>(
    'unsent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    fromStatus,
    toStatus,
    at,
    unsent,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'status_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatusEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('unsent')) {
      context.handle(
        _unsentMeta,
        unsent.isAcceptableOrUnknown(data['unsent']!, _unsentMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StatusEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatusEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      fromStatus: $StatusEventsTable.$converterfromStatusn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}from_status'],
        ),
      ),
      toStatus: $StatusEventsTable.$convertertoStatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}to_status'],
        )!,
      ),
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}at'],
      )!,
      unsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsent'],
      )!,
    );
  }

  @override
  $StatusEventsTable createAlias(String alias) {
    return $StatusEventsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BookStatus, String, String> $converterfromStatus =
      const EnumNameConverter<BookStatus>(BookStatus.values);
  static JsonTypeConverter2<BookStatus?, String?, String?>
  $converterfromStatusn = JsonTypeConverter2.asNullable($converterfromStatus);
  static JsonTypeConverter2<BookStatus, String, String> $convertertoStatus =
      const EnumNameConverter<BookStatus>(BookStatus.values);
}

class StatusEventRow extends DataClass implements Insertable<StatusEventRow> {
  final String id;
  final String bookId;
  final BookStatus? fromStatus;
  final BookStatus toStatus;
  final DateTime at;
  final bool unsent;
  const StatusEventRow({
    required this.id,
    required this.bookId,
    this.fromStatus,
    required this.toStatus,
    required this.at,
    required this.unsent,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    if (!nullToAbsent || fromStatus != null) {
      map['from_status'] = Variable<String>(
        $StatusEventsTable.$converterfromStatusn.toSql(fromStatus),
      );
    }
    {
      map['to_status'] = Variable<String>(
        $StatusEventsTable.$convertertoStatus.toSql(toStatus),
      );
    }
    map['at'] = Variable<DateTime>(at);
    map['unsent'] = Variable<bool>(unsent);
    return map;
  }

  StatusEventsCompanion toCompanion(bool nullToAbsent) {
    return StatusEventsCompanion(
      id: Value(id),
      bookId: Value(bookId),
      fromStatus: fromStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(fromStatus),
      toStatus: Value(toStatus),
      at: Value(at),
      unsent: Value(unsent),
    );
  }

  factory StatusEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatusEventRow(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      fromStatus: $StatusEventsTable.$converterfromStatusn.fromJson(
        serializer.fromJson<String?>(json['fromStatus']),
      ),
      toStatus: $StatusEventsTable.$convertertoStatus.fromJson(
        serializer.fromJson<String>(json['toStatus']),
      ),
      at: serializer.fromJson<DateTime>(json['at']),
      unsent: serializer.fromJson<bool>(json['unsent']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'fromStatus': serializer.toJson<String?>(
        $StatusEventsTable.$converterfromStatusn.toJson(fromStatus),
      ),
      'toStatus': serializer.toJson<String>(
        $StatusEventsTable.$convertertoStatus.toJson(toStatus),
      ),
      'at': serializer.toJson<DateTime>(at),
      'unsent': serializer.toJson<bool>(unsent),
    };
  }

  StatusEventRow copyWith({
    String? id,
    String? bookId,
    Value<BookStatus?> fromStatus = const Value.absent(),
    BookStatus? toStatus,
    DateTime? at,
    bool? unsent,
  }) => StatusEventRow(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    fromStatus: fromStatus.present ? fromStatus.value : this.fromStatus,
    toStatus: toStatus ?? this.toStatus,
    at: at ?? this.at,
    unsent: unsent ?? this.unsent,
  );
  StatusEventRow copyWithCompanion(StatusEventsCompanion data) {
    return StatusEventRow(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      fromStatus: data.fromStatus.present
          ? data.fromStatus.value
          : this.fromStatus,
      toStatus: data.toStatus.present ? data.toStatus.value : this.toStatus,
      at: data.at.present ? data.at.value : this.at,
      unsent: data.unsent.present ? data.unsent.value : this.unsent,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatusEventRow(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('fromStatus: $fromStatus, ')
          ..write('toStatus: $toStatus, ')
          ..write('at: $at, ')
          ..write('unsent: $unsent')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, bookId, fromStatus, toStatus, at, unsent);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatusEventRow &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.fromStatus == this.fromStatus &&
          other.toStatus == this.toStatus &&
          other.at == this.at &&
          other.unsent == this.unsent);
}

class StatusEventsCompanion extends UpdateCompanion<StatusEventRow> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<BookStatus?> fromStatus;
  final Value<BookStatus> toStatus;
  final Value<DateTime> at;
  final Value<bool> unsent;
  final Value<int> rowid;
  const StatusEventsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.fromStatus = const Value.absent(),
    this.toStatus = const Value.absent(),
    this.at = const Value.absent(),
    this.unsent = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StatusEventsCompanion.insert({
    required String id,
    required String bookId,
    this.fromStatus = const Value.absent(),
    required BookStatus toStatus,
    required DateTime at,
    this.unsent = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       toStatus = Value(toStatus),
       at = Value(at);
  static Insertable<StatusEventRow> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? fromStatus,
    Expression<String>? toStatus,
    Expression<DateTime>? at,
    Expression<bool>? unsent,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (fromStatus != null) 'from_status': fromStatus,
      if (toStatus != null) 'to_status': toStatus,
      if (at != null) 'at': at,
      if (unsent != null) 'unsent': unsent,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StatusEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<BookStatus?>? fromStatus,
    Value<BookStatus>? toStatus,
    Value<DateTime>? at,
    Value<bool>? unsent,
    Value<int>? rowid,
  }) {
    return StatusEventsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      fromStatus: fromStatus ?? this.fromStatus,
      toStatus: toStatus ?? this.toStatus,
      at: at ?? this.at,
      unsent: unsent ?? this.unsent,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (fromStatus.present) {
      map['from_status'] = Variable<String>(
        $StatusEventsTable.$converterfromStatusn.toSql(fromStatus.value),
      );
    }
    if (toStatus.present) {
      map['to_status'] = Variable<String>(
        $StatusEventsTable.$convertertoStatus.toSql(toStatus.value),
      );
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (unsent.present) {
      map['unsent'] = Variable<bool>(unsent.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatusEventsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('fromStatus: $fromStatus, ')
          ..write('toStatus: $toStatus, ')
          ..write('at: $at, ')
          ..write('unsent: $unsent, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GoalsTable extends Goals with TableInfo<$GoalsTable, GoalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GoalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unsentMeta = const VerificationMeta('unsent');
  @override
  late final GeneratedColumn<bool> unsent = GeneratedColumn<bool>(
    'unsent',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unsent" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _asideMeta = const VerificationMeta('aside');
  @override
  late final GeneratedColumn<bool> aside = GeneratedColumn<bool>(
    'aside',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("aside" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<GoalKind, String> targetKind =
      GeneratedColumn<String>(
        'target_kind',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<GoalKind>($GoalsTable.$convertertargetKind);
  static const VerificationMeta _targetValueMeta = const VerificationMeta(
    'targetValue',
  );
  @override
  late final GeneratedColumn<double> targetValue = GeneratedColumn<double>(
    'target_value',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueOnMeta = const VerificationMeta('dueOn');
  @override
  late final GeneratedColumn<String> dueOn = GeneratedColumn<String>(
    'due_on',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    targetKind,
    targetValue,
    dueOn,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'goals';
  @override
  VerificationContext validateIntegrity(
    Insertable<GoalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('unsent')) {
      context.handle(
        _unsentMeta,
        unsent.isAcceptableOrUnknown(data['unsent']!, _unsentMeta),
      );
    }
    if (data.containsKey('aside')) {
      context.handle(
        _asideMeta,
        aside.isAcceptableOrUnknown(data['aside']!, _asideMeta),
      );
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('target_value')) {
      context.handle(
        _targetValueMeta,
        targetValue.isAcceptableOrUnknown(
          data['target_value']!,
          _targetValueMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetValueMeta);
    }
    if (data.containsKey('due_on')) {
      context.handle(
        _dueOnMeta,
        dueOn.isAcceptableOrUnknown(data['due_on']!, _dueOnMeta),
      );
    } else if (isInserting) {
      context.missing(_dueOnMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GoalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GoalRow(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      ),
      unsent: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unsent'],
      )!,
      aside: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}aside'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      targetKind: $GoalsTable.$convertertargetKind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}target_kind'],
        )!,
      ),
      targetValue: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}target_value'],
      )!,
      dueOn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}due_on'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $GoalsTable createAlias(String alias) {
    return $GoalsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<GoalKind, String, String> $convertertargetKind =
      const EnumNameConverter<GoalKind>(GoalKind.values);
}

class GoalRow extends DataClass implements Insertable<GoalRow> {
  final int updatedAt;
  final int? deletedAt;
  final bool unsent;
  final bool aside;
  final String id;
  final GoalKind targetKind;
  final double targetValue;
  final String dueOn;
  final DateTime createdAt;
  const GoalRow({
    required this.updatedAt,
    this.deletedAt,
    required this.unsent,
    required this.aside,
    required this.id,
    required this.targetKind,
    required this.targetValue,
    required this.dueOn,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<int>(deletedAt);
    }
    map['unsent'] = Variable<bool>(unsent);
    map['aside'] = Variable<bool>(aside);
    map['id'] = Variable<String>(id);
    {
      map['target_kind'] = Variable<String>(
        $GoalsTable.$convertertargetKind.toSql(targetKind),
      );
    }
    map['target_value'] = Variable<double>(targetValue);
    map['due_on'] = Variable<String>(dueOn);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  GoalsCompanion toCompanion(bool nullToAbsent) {
    return GoalsCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      unsent: Value(unsent),
      aside: Value(aside),
      id: Value(id),
      targetKind: Value(targetKind),
      targetValue: Value(targetValue),
      dueOn: Value(dueOn),
      createdAt: Value(createdAt),
    );
  }

  factory GoalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GoalRow(
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      deletedAt: serializer.fromJson<int?>(json['deletedAt']),
      unsent: serializer.fromJson<bool>(json['unsent']),
      aside: serializer.fromJson<bool>(json['aside']),
      id: serializer.fromJson<String>(json['id']),
      targetKind: $GoalsTable.$convertertargetKind.fromJson(
        serializer.fromJson<String>(json['targetKind']),
      ),
      targetValue: serializer.fromJson<double>(json['targetValue']),
      dueOn: serializer.fromJson<String>(json['dueOn']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<int>(updatedAt),
      'deletedAt': serializer.toJson<int?>(deletedAt),
      'unsent': serializer.toJson<bool>(unsent),
      'aside': serializer.toJson<bool>(aside),
      'id': serializer.toJson<String>(id),
      'targetKind': serializer.toJson<String>(
        $GoalsTable.$convertertargetKind.toJson(targetKind),
      ),
      'targetValue': serializer.toJson<double>(targetValue),
      'dueOn': serializer.toJson<String>(dueOn),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  GoalRow copyWith({
    int? updatedAt,
    Value<int?> deletedAt = const Value.absent(),
    bool? unsent,
    bool? aside,
    String? id,
    GoalKind? targetKind,
    double? targetValue,
    String? dueOn,
    DateTime? createdAt,
  }) => GoalRow(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    unsent: unsent ?? this.unsent,
    aside: aside ?? this.aside,
    id: id ?? this.id,
    targetKind: targetKind ?? this.targetKind,
    targetValue: targetValue ?? this.targetValue,
    dueOn: dueOn ?? this.dueOn,
    createdAt: createdAt ?? this.createdAt,
  );
  GoalRow copyWithCompanion(GoalsCompanion data) {
    return GoalRow(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      unsent: data.unsent.present ? data.unsent.value : this.unsent,
      aside: data.aside.present ? data.aside.value : this.aside,
      id: data.id.present ? data.id.value : this.id,
      targetKind: data.targetKind.present
          ? data.targetKind.value
          : this.targetKind,
      targetValue: data.targetValue.present
          ? data.targetValue.value
          : this.targetValue,
      dueOn: data.dueOn.present ? data.dueOn.value : this.dueOn,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GoalRow(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('targetKind: $targetKind, ')
          ..write('targetValue: $targetValue, ')
          ..write('dueOn: $dueOn, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    unsent,
    aside,
    id,
    targetKind,
    targetValue,
    dueOn,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GoalRow &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.unsent == this.unsent &&
          other.aside == this.aside &&
          other.id == this.id &&
          other.targetKind == this.targetKind &&
          other.targetValue == this.targetValue &&
          other.dueOn == this.dueOn &&
          other.createdAt == this.createdAt);
}

class GoalsCompanion extends UpdateCompanion<GoalRow> {
  final Value<int> updatedAt;
  final Value<int?> deletedAt;
  final Value<bool> unsent;
  final Value<bool> aside;
  final Value<String> id;
  final Value<GoalKind> targetKind;
  final Value<double> targetValue;
  final Value<String> dueOn;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const GoalsCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    this.id = const Value.absent(),
    this.targetKind = const Value.absent(),
    this.targetValue = const Value.absent(),
    this.dueOn = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GoalsCompanion.insert({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.unsent = const Value.absent(),
    this.aside = const Value.absent(),
    required String id,
    required GoalKind targetKind,
    required double targetValue,
    required String dueOn,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       targetKind = Value(targetKind),
       targetValue = Value(targetValue),
       dueOn = Value(dueOn),
       createdAt = Value(createdAt);
  static Insertable<GoalRow> custom({
    Expression<int>? updatedAt,
    Expression<int>? deletedAt,
    Expression<bool>? unsent,
    Expression<bool>? aside,
    Expression<String>? id,
    Expression<String>? targetKind,
    Expression<double>? targetValue,
    Expression<String>? dueOn,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (unsent != null) 'unsent': unsent,
      if (aside != null) 'aside': aside,
      if (id != null) 'id': id,
      if (targetKind != null) 'target_kind': targetKind,
      if (targetValue != null) 'target_value': targetValue,
      if (dueOn != null) 'due_on': dueOn,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GoalsCompanion copyWith({
    Value<int>? updatedAt,
    Value<int?>? deletedAt,
    Value<bool>? unsent,
    Value<bool>? aside,
    Value<String>? id,
    Value<GoalKind>? targetKind,
    Value<double>? targetValue,
    Value<String>? dueOn,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return GoalsCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      unsent: unsent ?? this.unsent,
      aside: aside ?? this.aside,
      id: id ?? this.id,
      targetKind: targetKind ?? this.targetKind,
      targetValue: targetValue ?? this.targetValue,
      dueOn: dueOn ?? this.dueOn,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    if (unsent.present) {
      map['unsent'] = Variable<bool>(unsent.value);
    }
    if (aside.present) {
      map['aside'] = Variable<bool>(aside.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (targetKind.present) {
      map['target_kind'] = Variable<String>(
        $GoalsTable.$convertertargetKind.toSql(targetKind.value),
      );
    }
    if (targetValue.present) {
      map['target_value'] = Variable<double>(targetValue.value);
    }
    if (dueOn.present) {
      map['due_on'] = Variable<String>(dueOn.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GoalsCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('unsent: $unsent, ')
          ..write('aside: $aside, ')
          ..write('id: $id, ')
          ..write('targetKind: $targetKind, ')
          ..write('targetValue: $targetValue, ')
          ..write('dueOn: $dueOn, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PileSnapshotsTable extends PileSnapshots
    with TableInfo<$PileSnapshotsTable, PileSnapshotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PileSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<String> day = GeneratedColumn<String>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _booksMeta = const VerificationMeta('books');
  @override
  late final GeneratedColumn<int> books = GeneratedColumn<int>(
    'books',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _centimetersMeta = const VerificationMeta(
    'centimeters',
  );
  @override
  late final GeneratedColumn<double> centimeters = GeneratedColumn<double>(
    'centimeters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [day, books, centimeters];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pile_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<PileSnapshotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('day')) {
      context.handle(
        _dayMeta,
        day.isAcceptableOrUnknown(data['day']!, _dayMeta),
      );
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    if (data.containsKey('books')) {
      context.handle(
        _booksMeta,
        books.isAcceptableOrUnknown(data['books']!, _booksMeta),
      );
    } else if (isInserting) {
      context.missing(_booksMeta);
    }
    if (data.containsKey('centimeters')) {
      context.handle(
        _centimetersMeta,
        centimeters.isAcceptableOrUnknown(
          data['centimeters']!,
          _centimetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_centimetersMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {day};
  @override
  PileSnapshotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PileSnapshotRow(
      day: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day'],
      )!,
      books: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}books'],
      )!,
      centimeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}centimeters'],
      )!,
    );
  }

  @override
  $PileSnapshotsTable createAlias(String alias) {
    return $PileSnapshotsTable(attachedDatabase, alias);
  }
}

class PileSnapshotRow extends DataClass implements Insertable<PileSnapshotRow> {
  final String day;
  final int books;
  final double centimeters;
  const PileSnapshotRow({
    required this.day,
    required this.books,
    required this.centimeters,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['day'] = Variable<String>(day);
    map['books'] = Variable<int>(books);
    map['centimeters'] = Variable<double>(centimeters);
    return map;
  }

  PileSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return PileSnapshotsCompanion(
      day: Value(day),
      books: Value(books),
      centimeters: Value(centimeters),
    );
  }

  factory PileSnapshotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PileSnapshotRow(
      day: serializer.fromJson<String>(json['day']),
      books: serializer.fromJson<int>(json['books']),
      centimeters: serializer.fromJson<double>(json['centimeters']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'day': serializer.toJson<String>(day),
      'books': serializer.toJson<int>(books),
      'centimeters': serializer.toJson<double>(centimeters),
    };
  }

  PileSnapshotRow copyWith({String? day, int? books, double? centimeters}) =>
      PileSnapshotRow(
        day: day ?? this.day,
        books: books ?? this.books,
        centimeters: centimeters ?? this.centimeters,
      );
  PileSnapshotRow copyWithCompanion(PileSnapshotsCompanion data) {
    return PileSnapshotRow(
      day: data.day.present ? data.day.value : this.day,
      books: data.books.present ? data.books.value : this.books,
      centimeters: data.centimeters.present
          ? data.centimeters.value
          : this.centimeters,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PileSnapshotRow(')
          ..write('day: $day, ')
          ..write('books: $books, ')
          ..write('centimeters: $centimeters')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(day, books, centimeters);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PileSnapshotRow &&
          other.day == this.day &&
          other.books == this.books &&
          other.centimeters == this.centimeters);
}

class PileSnapshotsCompanion extends UpdateCompanion<PileSnapshotRow> {
  final Value<String> day;
  final Value<int> books;
  final Value<double> centimeters;
  final Value<int> rowid;
  const PileSnapshotsCompanion({
    this.day = const Value.absent(),
    this.books = const Value.absent(),
    this.centimeters = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PileSnapshotsCompanion.insert({
    required String day,
    required int books,
    required double centimeters,
    this.rowid = const Value.absent(),
  }) : day = Value(day),
       books = Value(books),
       centimeters = Value(centimeters);
  static Insertable<PileSnapshotRow> custom({
    Expression<String>? day,
    Expression<int>? books,
    Expression<double>? centimeters,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (day != null) 'day': day,
      if (books != null) 'books': books,
      if (centimeters != null) 'centimeters': centimeters,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PileSnapshotsCompanion copyWith({
    Value<String>? day,
    Value<int>? books,
    Value<double>? centimeters,
    Value<int>? rowid,
  }) {
    return PileSnapshotsCompanion(
      day: day ?? this.day,
      books: books ?? this.books,
      centimeters: centimeters ?? this.centimeters,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (day.present) {
      map['day'] = Variable<String>(day.value);
    }
    if (books.present) {
      map['books'] = Variable<int>(books.value);
    }
    if (centimeters.present) {
      map['centimeters'] = Variable<double>(centimeters.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PileSnapshotsCompanion(')
          ..write('day: $day, ')
          ..write('books: $books, ')
          ..write('centimeters: $centimeters, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [name, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {name};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  final String name;
  final String value;
  const SyncStateRow({required this.name, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(name: Value(name), value: Value(value));
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateRow copyWith({String? name, String? value}) =>
      SyncStateRow(name: name ?? this.name, value: value ?? this.value);
  SyncStateRow copyWithCompanion(SyncStateCompanion data) {
    return SyncStateRow(
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('name: $name, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(name, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.name == this.name &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<String> name;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String name,
    required String value,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       value = Value(value);
  static Insertable<SyncStateRow> custom({
    Expression<String>? name,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith({
    Value<String>? name,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SyncStateCompanion(
      name: name ?? this.name,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $PilesTable piles = $PilesTable(this);
  late final $BooksTable books = $BooksTable(this);
  late final $PileScatterTable pileScatter = $PileScatterTable(this);
  late final $ExploreSwipesTable exploreSwipes = $ExploreSwipesTable(this);
  late final $ExploreStashTable exploreStash = $ExploreStashTable(this);
  late final $StatusEventsTable statusEvents = $StatusEventsTable(this);
  late final $GoalsTable goals = $GoalsTable(this);
  late final $PileSnapshotsTable pileSnapshots = $PileSnapshotsTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final Index booksPileStatusAddedAt = Index(
    'books_pile_status_added_at',
    'CREATE INDEX books_pile_status_added_at ON books (pile_id, status, added_at)',
  );
  late final Index booksIsbn = Index(
    'books_isbn',
    'CREATE INDEX books_isbn ON books (isbn)',
  );
  late final Index statusEventsBookAt = Index(
    'status_events_book_at',
    'CREATE INDEX status_events_book_at ON status_events (book_id, at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    piles,
    books,
    pileScatter,
    exploreSwipes,
    exploreStash,
    statusEvents,
    goals,
    pileSnapshots,
    syncState,
    booksPileStatusAddedAt,
    booksIsbn,
    statusEventsBookAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'piles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('pile_scatter', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('pile_scatter', kind: UpdateKind.delete)],
    ),
  ]);
  @override
  DriftDatabaseOptions get options =>
      const DriftDatabaseOptions(storeDateTimeAsText: true);
}

typedef $$PilesTableCreateCompanionBuilder = PilesCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  required String id,
  required String name,
  required int sortOrder,
  required DateTime createdAt,
  Value<PileKind> kind,
  Value<PileOrderMode> orderMode,
  Value<SpineFinish?> spineFinish,
  Value<int> rowid,
});
typedef $$PilesTableUpdateCompanionBuilder = PilesCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  Value<String> id,
  Value<String> name,
  Value<int> sortOrder,
  Value<DateTime> createdAt,
  Value<PileKind> kind,
  Value<PileOrderMode> orderMode,
  Value<SpineFinish?> spineFinish,
  Value<int> rowid,
});

final class $$PilesTableReferences
    extends BaseReferences<_$AppDatabase, $PilesTable, PileRow> {
  $$PilesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PileScatterTable, List<ScatterRow>>
  _pileScatterRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pileScatter,
    aliasName: 'piles__id__pile_scatter__pile_id',
  );

  $$PileScatterTableProcessedTableManager get pileScatterRefs {
    final manager = $$PileScatterTableTableManager(
      $_db,
      $_db.pileScatter,
    ).filter((f) => f.pileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_pileScatterRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PilesTableFilterComposer extends Composer<_$AppDatabase, $PilesTable> {
  $$PilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PileKind, PileKind, String> get kind =>
      $composableBuilder(
        column: $table.kind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<PileOrderMode, PileOrderMode, String>
  get orderMode => $composableBuilder(
    column: $table.orderMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SpineFinish?, SpineFinish, String>
  get spineFinish => $composableBuilder(
    column: $table.spineFinish,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  Expression<bool> pileScatterRefs(
    Expression<bool> Function($$PileScatterTableFilterComposer f) f,
  ) {
    final $$PileScatterTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pileScatter,
      getReferencedColumn: (t) => t.pileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PileScatterTableFilterComposer(
            $db: $db,
            $table: $db.pileScatter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PilesTableOrderingComposer
    extends Composer<_$AppDatabase, $PilesTable> {
  $$PilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderMode => $composableBuilder(
    column: $table.orderMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spineFinish => $composableBuilder(
    column: $table.spineFinish,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PilesTable> {
  $$PilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get unsent =>
      $composableBuilder(column: $table.unsent, builder: (column) => column);

  GeneratedColumn<bool> get aside =>
      $composableBuilder(column: $table.aside, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PileKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PileOrderMode, String> get orderMode =>
      $composableBuilder(column: $table.orderMode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SpineFinish?, String> get spineFinish =>
      $composableBuilder(
        column: $table.spineFinish,
        builder: (column) => column,
      );

  Expression<T> pileScatterRefs<T extends Object>(
    Expression<T> Function($$PileScatterTableAnnotationComposer a) f,
  ) {
    final $$PileScatterTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pileScatter,
      getReferencedColumn: (t) => t.pileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PileScatterTableAnnotationComposer(
            $db: $db,
            $table: $db.pileScatter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PilesTable,
          PileRow,
          $$PilesTableFilterComposer,
          $$PilesTableOrderingComposer,
          $$PilesTableAnnotationComposer,
          $$PilesTableCreateCompanionBuilder,
          $$PilesTableUpdateCompanionBuilder,
          (PileRow, $$PilesTableReferences),
          PileRow,
          PrefetchHooks Function({bool pileScatterRefs})
        > {
  $$PilesTableTableManager(_$AppDatabase db, $PilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<PileKind> kind = const Value.absent(),
                Value<PileOrderMode> orderMode = const Value.absent(),
                Value<SpineFinish?> spineFinish = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PilesCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                name: name,
                sortOrder: sortOrder,
                createdAt: createdAt,
                kind: kind,
                orderMode: orderMode,
                spineFinish: spineFinish,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                required String id,
                required String name,
                required int sortOrder,
                required DateTime createdAt,
                Value<PileKind> kind = const Value.absent(),
                Value<PileOrderMode> orderMode = const Value.absent(),
                Value<SpineFinish?> spineFinish = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PilesCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                name: name,
                sortOrder: sortOrder,
                createdAt: createdAt,
                kind: kind,
                orderMode: orderMode,
                spineFinish: spineFinish,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PilesTable, PileRow>(table),
                  $$PilesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pileScatterRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (pileScatterRefs) db.pileScatter],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (pileScatterRefs)
                    await $_getPrefetchedDataByColumns<
                      PileRow,
                      $PilesTable,
                      ScatterRow,
                      $PileScatterTable
                    >(
                      currentTable: table,
                      referencedTable: $$PilesTableReferences
                          ._pileScatterRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PilesTableReferences(db, table, p0).pileScatterRefs,
                      currentColumn: 'id',
                      referencedColumn: 'pile_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PilesTable,
      PileRow,
      $$PilesTableFilterComposer,
      $$PilesTableOrderingComposer,
      $$PilesTableAnnotationComposer,
      $$PilesTableCreateCompanionBuilder,
      $$PilesTableUpdateCompanionBuilder,
      (PileRow, $$PilesTableReferences),
      PileRow,
      PrefetchHooks Function({bool pileScatterRefs})
    >;
typedef $$BooksTableCreateCompanionBuilder = BooksCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  required String id,
  required String title,
  required List<String> authors,
  Value<int?> pageCount,
  Value<String?> coverUrl,
  Value<String?> coverPath,
  Value<String?> isbn,
  Value<String?> googleBooksId,
  required BookStatus status,
  required String pileId,
  Value<double?> pricePaid,
  Value<DateTime?> purchasedAt,
  required DateTime addedAt,
  Value<DateTime?> startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> rating,
  Value<String?> notes,
  Value<int?> spineColor,
  Value<int?> sortOrder,
  Value<List<BookRead>> pastReads,
  Value<List<String>> categories,
  Value<double?> heightMm,
  Value<double?> widthMm,
  Value<double?> thicknessMm,
  Value<SizeClass?> sizeClass,
  Value<String?> spinePhoto,
  Value<String?> spinePhotoKey,
  Value<String?> coverPhotoKey,
  Value<SpineFinish?> spineFinish,
  Value<int> rowid,
});
typedef $$BooksTableUpdateCompanionBuilder = BooksCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  Value<String> id,
  Value<String> title,
  Value<List<String>> authors,
  Value<int?> pageCount,
  Value<String?> coverUrl,
  Value<String?> coverPath,
  Value<String?> isbn,
  Value<String?> googleBooksId,
  Value<BookStatus> status,
  Value<String> pileId,
  Value<double?> pricePaid,
  Value<DateTime?> purchasedAt,
  Value<DateTime> addedAt,
  Value<DateTime?> startedAt,
  Value<DateTime?> finishedAt,
  Value<int?> rating,
  Value<String?> notes,
  Value<int?> spineColor,
  Value<int?> sortOrder,
  Value<List<BookRead>> pastReads,
  Value<List<String>> categories,
  Value<double?> heightMm,
  Value<double?> widthMm,
  Value<double?> thicknessMm,
  Value<SizeClass?> sizeClass,
  Value<String?> spinePhoto,
  Value<String?> spinePhotoKey,
  Value<String?> coverPhotoKey,
  Value<SpineFinish?> spineFinish,
  Value<int> rowid,
});

final class $$BooksTableReferences
    extends BaseReferences<_$AppDatabase, $BooksTable, BookRow> {
  $$BooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PileScatterTable, List<ScatterRow>>
  _pileScatterRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.pileScatter,
    aliasName: 'books__id__pile_scatter__book_id',
  );

  $$PileScatterTableProcessedTableManager get pileScatterRefs {
    final manager = $$PileScatterTableTableManager(
      $_db,
      $_db.pileScatter,
    ).filter((f) => f.bookId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_pileScatterRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$BooksTableFilterComposer extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get isbn => $composableBuilder(
    column: $table.isbn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get googleBooksId => $composableBuilder(
    column: $table.googleBooksId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BookStatus, BookStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get pileId => $composableBuilder(
    column: $table.pileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get pricePaid => $composableBuilder(
    column: $table.pricePaid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get spineColor => $composableBuilder(
    column: $table.spineColor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<BookRead>, List<BookRead>, String>
  get pastReads => $composableBuilder(
    column: $table.pastReads,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get heightMm => $composableBuilder(
    column: $table.heightMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get widthMm => $composableBuilder(
    column: $table.widthMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get thicknessMm => $composableBuilder(
    column: $table.thicknessMm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SizeClass?, SizeClass, String> get sizeClass =>
      $composableBuilder(
        column: $table.sizeClass,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get spinePhoto => $composableBuilder(
    column: $table.spinePhoto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spinePhotoKey => $composableBuilder(
    column: $table.spinePhotoKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPhotoKey => $composableBuilder(
    column: $table.coverPhotoKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SpineFinish?, SpineFinish, String>
  get spineFinish => $composableBuilder(
    column: $table.spineFinish,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  Expression<bool> pileScatterRefs(
    Expression<bool> Function($$PileScatterTableFilterComposer f) f,
  ) {
    final $$PileScatterTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pileScatter,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PileScatterTableFilterComposer(
            $db: $db,
            $table: $db.pileScatter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableOrderingComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pageCount => $composableBuilder(
    column: $table.pageCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverUrl => $composableBuilder(
    column: $table.coverUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get isbn => $composableBuilder(
    column: $table.isbn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get googleBooksId => $composableBuilder(
    column: $table.googleBooksId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pileId => $composableBuilder(
    column: $table.pileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get pricePaid => $composableBuilder(
    column: $table.pricePaid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get spineColor => $composableBuilder(
    column: $table.spineColor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pastReads => $composableBuilder(
    column: $table.pastReads,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categories => $composableBuilder(
    column: $table.categories,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightMm => $composableBuilder(
    column: $table.heightMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get widthMm => $composableBuilder(
    column: $table.widthMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get thicknessMm => $composableBuilder(
    column: $table.thicknessMm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sizeClass => $composableBuilder(
    column: $table.sizeClass,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spinePhoto => $composableBuilder(
    column: $table.spinePhoto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spinePhotoKey => $composableBuilder(
    column: $table.spinePhotoKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPhotoKey => $composableBuilder(
    column: $table.coverPhotoKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spineFinish => $composableBuilder(
    column: $table.spineFinish,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BooksTableAnnotationComposer
    extends Composer<_$AppDatabase, $BooksTable> {
  $$BooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get unsent =>
      $composableBuilder(column: $table.unsent, builder: (column) => column);

  GeneratedColumn<bool> get aside =>
      $composableBuilder(column: $table.aside, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get authors =>
      $composableBuilder(column: $table.authors, builder: (column) => column);

  GeneratedColumn<int> get pageCount =>
      $composableBuilder(column: $table.pageCount, builder: (column) => column);

  GeneratedColumn<String> get coverUrl =>
      $composableBuilder(column: $table.coverUrl, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<String> get isbn =>
      $composableBuilder(column: $table.isbn, builder: (column) => column);

  GeneratedColumn<String> get googleBooksId => $composableBuilder(
    column: $table.googleBooksId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<BookStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get pileId =>
      $composableBuilder(column: $table.pileId, builder: (column) => column);

  GeneratedColumn<double> get pricePaid =>
      $composableBuilder(column: $table.pricePaid, builder: (column) => column);

  GeneratedColumn<DateTime> get purchasedAt => $composableBuilder(
    column: $table.purchasedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<int> get spineColor => $composableBuilder(
    column: $table.spineColor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<BookRead>, String> get pastReads =>
      $composableBuilder(column: $table.pastReads, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get categories =>
      $composableBuilder(
        column: $table.categories,
        builder: (column) => column,
      );

  GeneratedColumn<double> get heightMm =>
      $composableBuilder(column: $table.heightMm, builder: (column) => column);

  GeneratedColumn<double> get widthMm =>
      $composableBuilder(column: $table.widthMm, builder: (column) => column);

  GeneratedColumn<double> get thicknessMm => $composableBuilder(
    column: $table.thicknessMm,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SizeClass?, String> get sizeClass =>
      $composableBuilder(column: $table.sizeClass, builder: (column) => column);

  GeneratedColumn<String> get spinePhoto => $composableBuilder(
    column: $table.spinePhoto,
    builder: (column) => column,
  );

  GeneratedColumn<String> get spinePhotoKey => $composableBuilder(
    column: $table.spinePhotoKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverPhotoKey => $composableBuilder(
    column: $table.coverPhotoKey,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SpineFinish?, String> get spineFinish =>
      $composableBuilder(
        column: $table.spineFinish,
        builder: (column) => column,
      );

  Expression<T> pileScatterRefs<T extends Object>(
    Expression<T> Function($$PileScatterTableAnnotationComposer a) f,
  ) {
    final $$PileScatterTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.pileScatter,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PileScatterTableAnnotationComposer(
            $db: $db,
            $table: $db.pileScatter,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$BooksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BooksTable,
          BookRow,
          $$BooksTableFilterComposer,
          $$BooksTableOrderingComposer,
          $$BooksTableAnnotationComposer,
          $$BooksTableCreateCompanionBuilder,
          $$BooksTableUpdateCompanionBuilder,
          (BookRow, $$BooksTableReferences),
          BookRow,
          PrefetchHooks Function({bool pileScatterRefs})
        > {
  $$BooksTableTableManager(_$AppDatabase db, $BooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<List<String>> authors = const Value.absent(),
                Value<int?> pageCount = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> isbn = const Value.absent(),
                Value<String?> googleBooksId = const Value.absent(),
                Value<BookStatus> status = const Value.absent(),
                Value<String> pileId = const Value.absent(),
                Value<double?> pricePaid = const Value.absent(),
                Value<DateTime?> purchasedAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> spineColor = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<List<BookRead>> pastReads = const Value.absent(),
                Value<List<String>> categories = const Value.absent(),
                Value<double?> heightMm = const Value.absent(),
                Value<double?> widthMm = const Value.absent(),
                Value<double?> thicknessMm = const Value.absent(),
                Value<SizeClass?> sizeClass = const Value.absent(),
                Value<String?> spinePhoto = const Value.absent(),
                Value<String?> spinePhotoKey = const Value.absent(),
                Value<String?> coverPhotoKey = const Value.absent(),
                Value<SpineFinish?> spineFinish = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                title: title,
                authors: authors,
                pageCount: pageCount,
                coverUrl: coverUrl,
                coverPath: coverPath,
                isbn: isbn,
                googleBooksId: googleBooksId,
                status: status,
                pileId: pileId,
                pricePaid: pricePaid,
                purchasedAt: purchasedAt,
                addedAt: addedAt,
                startedAt: startedAt,
                finishedAt: finishedAt,
                rating: rating,
                notes: notes,
                spineColor: spineColor,
                sortOrder: sortOrder,
                pastReads: pastReads,
                categories: categories,
                heightMm: heightMm,
                widthMm: widthMm,
                thicknessMm: thicknessMm,
                sizeClass: sizeClass,
                spinePhoto: spinePhoto,
                spinePhotoKey: spinePhotoKey,
                coverPhotoKey: coverPhotoKey,
                spineFinish: spineFinish,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                required String id,
                required String title,
                required List<String> authors,
                Value<int?> pageCount = const Value.absent(),
                Value<String?> coverUrl = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> isbn = const Value.absent(),
                Value<String?> googleBooksId = const Value.absent(),
                required BookStatus status,
                required String pileId,
                Value<double?> pricePaid = const Value.absent(),
                Value<DateTime?> purchasedAt = const Value.absent(),
                required DateTime addedAt,
                Value<DateTime?> startedAt = const Value.absent(),
                Value<DateTime?> finishedAt = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int?> spineColor = const Value.absent(),
                Value<int?> sortOrder = const Value.absent(),
                Value<List<BookRead>> pastReads = const Value.absent(),
                Value<List<String>> categories = const Value.absent(),
                Value<double?> heightMm = const Value.absent(),
                Value<double?> widthMm = const Value.absent(),
                Value<double?> thicknessMm = const Value.absent(),
                Value<SizeClass?> sizeClass = const Value.absent(),
                Value<String?> spinePhoto = const Value.absent(),
                Value<String?> spinePhotoKey = const Value.absent(),
                Value<String?> coverPhotoKey = const Value.absent(),
                Value<SpineFinish?> spineFinish = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => BooksCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                title: title,
                authors: authors,
                pageCount: pageCount,
                coverUrl: coverUrl,
                coverPath: coverPath,
                isbn: isbn,
                googleBooksId: googleBooksId,
                status: status,
                pileId: pileId,
                pricePaid: pricePaid,
                purchasedAt: purchasedAt,
                addedAt: addedAt,
                startedAt: startedAt,
                finishedAt: finishedAt,
                rating: rating,
                notes: notes,
                spineColor: spineColor,
                sortOrder: sortOrder,
                pastReads: pastReads,
                categories: categories,
                heightMm: heightMm,
                widthMm: widthMm,
                thicknessMm: thicknessMm,
                sizeClass: sizeClass,
                spinePhoto: spinePhoto,
                spinePhotoKey: spinePhotoKey,
                coverPhotoKey: coverPhotoKey,
                spineFinish: spineFinish,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BooksTable, BookRow>(table),
                  $$BooksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pileScatterRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (pileScatterRefs) db.pileScatter],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (pileScatterRefs)
                    await $_getPrefetchedDataByColumns<
                      BookRow,
                      $BooksTable,
                      ScatterRow,
                      $PileScatterTable
                    >(
                      currentTable: table,
                      referencedTable: $$BooksTableReferences
                          ._pileScatterRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$BooksTableReferences(db, table, p0).pileScatterRefs,
                      currentColumn: 'id',
                      referencedColumn: 'book_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$BooksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BooksTable,
      BookRow,
      $$BooksTableFilterComposer,
      $$BooksTableOrderingComposer,
      $$BooksTableAnnotationComposer,
      $$BooksTableCreateCompanionBuilder,
      $$BooksTableUpdateCompanionBuilder,
      (BookRow, $$BooksTableReferences),
      BookRow,
      PrefetchHooks Function({bool pileScatterRefs})
    >;
typedef $$PileScatterTableCreateCompanionBuilder =
    PileScatterCompanion Function({
      required String pileId,
      required String bookId,
      required double x,
      required double y,
      required double angle,
      Value<int> rowid,
    });
typedef $$PileScatterTableUpdateCompanionBuilder =
    PileScatterCompanion Function({
      Value<String> pileId,
      Value<String> bookId,
      Value<double> x,
      Value<double> y,
      Value<double> angle,
      Value<int> rowid,
    });

final class $$PileScatterTableReferences
    extends BaseReferences<_$AppDatabase, $PileScatterTable, ScatterRow> {
  $$PileScatterTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PilesTable _pileIdTable(_$AppDatabase db) =>
      db.piles.createAlias('pile_scatter__pile_id__piles__id');

  $$PilesTableProcessedTableManager get pileId {
    final $_column = $_itemColumn<String>('pile_id')!;

    final manager = $$PilesTableTableManager(
      $_db,
      $_db.piles,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_pileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $BooksTable _bookIdTable(_$AppDatabase db) =>
      db.books.createAlias('pile_scatter__book_id__books__id');

  $$BooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$BooksTableTableManager(
      $_db,
      $_db.books,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$PileScatterTableFilterComposer
    extends Composer<_$AppDatabase, $PileScatterTable> {
  $$PileScatterTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get angle => $composableBuilder(
    column: $table.angle,
    builder: (column) => ColumnFilters(column),
  );

  $$PilesTableFilterComposer get pileId {
    final $$PilesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pileId,
      referencedTable: $db.piles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PilesTableFilterComposer(
            $db: $db,
            $table: $db.piles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableFilterComposer get bookId {
    final $$BooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableFilterComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PileScatterTableOrderingComposer
    extends Composer<_$AppDatabase, $PileScatterTable> {
  $$PileScatterTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get angle => $composableBuilder(
    column: $table.angle,
    builder: (column) => ColumnOrderings(column),
  );

  $$PilesTableOrderingComposer get pileId {
    final $$PilesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pileId,
      referencedTable: $db.piles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PilesTableOrderingComposer(
            $db: $db,
            $table: $db.piles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableOrderingComposer get bookId {
    final $$BooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableOrderingComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PileScatterTableAnnotationComposer
    extends Composer<_$AppDatabase, $PileScatterTable> {
  $$PileScatterTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get angle =>
      $composableBuilder(column: $table.angle, builder: (column) => column);

  $$PilesTableAnnotationComposer get pileId {
    final $$PilesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.pileId,
      referencedTable: $db.piles,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PilesTableAnnotationComposer(
            $db: $db,
            $table: $db.piles,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$BooksTableAnnotationComposer get bookId {
    final $$BooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.books,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$BooksTableAnnotationComposer(
            $db: $db,
            $table: $db.books,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PileScatterTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PileScatterTable,
          ScatterRow,
          $$PileScatterTableFilterComposer,
          $$PileScatterTableOrderingComposer,
          $$PileScatterTableAnnotationComposer,
          $$PileScatterTableCreateCompanionBuilder,
          $$PileScatterTableUpdateCompanionBuilder,
          (ScatterRow, $$PileScatterTableReferences),
          ScatterRow,
          PrefetchHooks Function({bool pileId, bool bookId})
        > {
  $$PileScatterTableTableManager(_$AppDatabase db, $PileScatterTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PileScatterTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PileScatterTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PileScatterTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> pileId = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> angle = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PileScatterCompanion(
                pileId: pileId,
                bookId: bookId,
                x: x,
                y: y,
                angle: angle,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String pileId,
                required String bookId,
                required double x,
                required double y,
                required double angle,
                Value<int> rowid = const Value.absent(),
              }) => PileScatterCompanion.insert(
                pileId: pileId,
                bookId: bookId,
                x: x,
                y: y,
                angle: angle,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PileScatterTable, ScatterRow>(table),
                  $$PileScatterTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({pileId = false, bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (pileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.pileId,
                        referencedTable: $$PileScatterTableReferences
                            ._pileIdTable(db),
                        referencedColumn: $$PileScatterTableReferences
                            ._pileIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$PileScatterTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$PileScatterTableReferences
                            ._bookIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PileScatterTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PileScatterTable,
      ScatterRow,
      $$PileScatterTableFilterComposer,
      $$PileScatterTableOrderingComposer,
      $$PileScatterTableAnnotationComposer,
      $$PileScatterTableCreateCompanionBuilder,
      $$PileScatterTableUpdateCompanionBuilder,
      (ScatterRow, $$PileScatterTableReferences),
      ScatterRow,
      PrefetchHooks Function({bool pileId, bool bookId})
    >;
typedef $$ExploreSwipesTableCreateCompanionBuilder =
    ExploreSwipesCompanion Function({
      required String id,
      required String bookKey,
      required String title,
      required List<String> authors,
      required SwipeDirection direction,
      required DateTime at,
      Value<String?> reason,
      Value<int?> deletedAt,
      Value<bool> unsent,
      Value<int> rowid,
    });
typedef $$ExploreSwipesTableUpdateCompanionBuilder =
    ExploreSwipesCompanion Function({
      Value<String> id,
      Value<String> bookKey,
      Value<String> title,
      Value<List<String>> authors,
      Value<SwipeDirection> direction,
      Value<DateTime> at,
      Value<String?> reason,
      Value<int?> deletedAt,
      Value<bool> unsent,
      Value<int> rowid,
    });

class $$ExploreSwipesTableFilterComposer
    extends Composer<_$AppDatabase, $ExploreSwipesTable> {
  $$ExploreSwipesTableFilterComposer({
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

  ColumnFilters<String> get bookKey => $composableBuilder(
    column: $table.bookKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<List<String>, List<String>, String>
  get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SwipeDirection, SwipeDirection, String>
  get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExploreSwipesTableOrderingComposer
    extends Composer<_$AppDatabase, $ExploreSwipesTable> {
  $$ExploreSwipesTableOrderingComposer({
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

  ColumnOrderings<String> get bookKey => $composableBuilder(
    column: $table.bookKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authors => $composableBuilder(
    column: $table.authors,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get direction => $composableBuilder(
    column: $table.direction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExploreSwipesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExploreSwipesTable> {
  $$ExploreSwipesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bookKey =>
      $composableBuilder(column: $table.bookKey, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<String>, String> get authors =>
      $composableBuilder(column: $table.authors, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SwipeDirection, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get unsent =>
      $composableBuilder(column: $table.unsent, builder: (column) => column);
}

class $$ExploreSwipesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExploreSwipesTable,
          SwipeRow,
          $$ExploreSwipesTableFilterComposer,
          $$ExploreSwipesTableOrderingComposer,
          $$ExploreSwipesTableAnnotationComposer,
          $$ExploreSwipesTableCreateCompanionBuilder,
          $$ExploreSwipesTableUpdateCompanionBuilder,
          (
            SwipeRow,
            BaseReferences<_$AppDatabase, $ExploreSwipesTable, SwipeRow>,
          ),
          SwipeRow,
          PrefetchHooks Function()
        > {
  $$ExploreSwipesTableTableManager(_$AppDatabase db, $ExploreSwipesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExploreSwipesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExploreSwipesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExploreSwipesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookKey = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<List<String>> authors = const Value.absent(),
                Value<SwipeDirection> direction = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExploreSwipesCompanion(
                id: id,
                bookKey: bookKey,
                title: title,
                authors: authors,
                direction: direction,
                at: at,
                reason: reason,
                deletedAt: deletedAt,
                unsent: unsent,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookKey,
                required String title,
                required List<String> authors,
                required SwipeDirection direction,
                required DateTime at,
                Value<String?> reason = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ExploreSwipesCompanion.insert(
                id: id,
                bookKey: bookKey,
                title: title,
                authors: authors,
                direction: direction,
                at: at,
                reason: reason,
                deletedAt: deletedAt,
                unsent: unsent,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExploreSwipesTable, SwipeRow>(table),
                  BaseReferences<_$AppDatabase, $ExploreSwipesTable, SwipeRow>(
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

typedef $$ExploreSwipesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExploreSwipesTable,
      SwipeRow,
      $$ExploreSwipesTableFilterComposer,
      $$ExploreSwipesTableOrderingComposer,
      $$ExploreSwipesTableAnnotationComposer,
      $$ExploreSwipesTableCreateCompanionBuilder,
      $$ExploreSwipesTableUpdateCompanionBuilder,
      (SwipeRow, BaseReferences<_$AppDatabase, $ExploreSwipesTable, SwipeRow>),
      SwipeRow,
      PrefetchHooks Function()
    >;
typedef $$ExploreStashTableCreateCompanionBuilder =
    ExploreStashCompanion Function({
      required String name,
      required String value,
      Value<int> rowid,
    });
typedef $$ExploreStashTableUpdateCompanionBuilder =
    ExploreStashCompanion Function({
      Value<String> name,
      Value<String> value,
      Value<int> rowid,
    });

class $$ExploreStashTableFilterComposer
    extends Composer<_$AppDatabase, $ExploreStashTable> {
  $$ExploreStashTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExploreStashTableOrderingComposer
    extends Composer<_$AppDatabase, $ExploreStashTable> {
  $$ExploreStashTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExploreStashTableAnnotationComposer
    extends Composer<_$AppDatabase, $ExploreStashTable> {
  $$ExploreStashTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$ExploreStashTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ExploreStashTable,
          StashRow,
          $$ExploreStashTableFilterComposer,
          $$ExploreStashTableOrderingComposer,
          $$ExploreStashTableAnnotationComposer,
          $$ExploreStashTableCreateCompanionBuilder,
          $$ExploreStashTableUpdateCompanionBuilder,
          (
            StashRow,
            BaseReferences<_$AppDatabase, $ExploreStashTable, StashRow>,
          ),
          StashRow,
          PrefetchHooks Function()
        > {
  $$ExploreStashTableTableManager(_$AppDatabase db, $ExploreStashTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExploreStashTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExploreStashTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExploreStashTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => ExploreStashCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String name,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => ExploreStashCompanion.insert(
                name: name,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExploreStashTable, StashRow>(table),
                  BaseReferences<_$AppDatabase, $ExploreStashTable, StashRow>(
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

typedef $$ExploreStashTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ExploreStashTable,
      StashRow,
      $$ExploreStashTableFilterComposer,
      $$ExploreStashTableOrderingComposer,
      $$ExploreStashTableAnnotationComposer,
      $$ExploreStashTableCreateCompanionBuilder,
      $$ExploreStashTableUpdateCompanionBuilder,
      (StashRow, BaseReferences<_$AppDatabase, $ExploreStashTable, StashRow>),
      StashRow,
      PrefetchHooks Function()
    >;
typedef $$StatusEventsTableCreateCompanionBuilder =
    StatusEventsCompanion Function({
      required String id,
      required String bookId,
      Value<BookStatus?> fromStatus,
      required BookStatus toStatus,
      required DateTime at,
      Value<bool> unsent,
      Value<int> rowid,
    });
typedef $$StatusEventsTableUpdateCompanionBuilder =
    StatusEventsCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<BookStatus?> fromStatus,
      Value<BookStatus> toStatus,
      Value<DateTime> at,
      Value<bool> unsent,
      Value<int> rowid,
    });

class $$StatusEventsTableFilterComposer
    extends Composer<_$AppDatabase, $StatusEventsTable> {
  $$StatusEventsTableFilterComposer({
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

  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BookStatus?, BookStatus, String>
  get fromStatus => $composableBuilder(
    column: $table.fromStatus,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<BookStatus, BookStatus, String> get toStatus =>
      $composableBuilder(
        column: $table.toStatus,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StatusEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $StatusEventsTable> {
  $$StatusEventsTableOrderingComposer({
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

  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fromStatus => $composableBuilder(
    column: $table.fromStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get toStatus => $composableBuilder(
    column: $table.toStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StatusEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $StatusEventsTable> {
  $$StatusEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BookStatus?, String> get fromStatus =>
      $composableBuilder(
        column: $table.fromStatus,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<BookStatus, String> get toStatus =>
      $composableBuilder(column: $table.toStatus, builder: (column) => column);

  GeneratedColumn<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<bool> get unsent =>
      $composableBuilder(column: $table.unsent, builder: (column) => column);
}

class $$StatusEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StatusEventsTable,
          StatusEventRow,
          $$StatusEventsTableFilterComposer,
          $$StatusEventsTableOrderingComposer,
          $$StatusEventsTableAnnotationComposer,
          $$StatusEventsTableCreateCompanionBuilder,
          $$StatusEventsTableUpdateCompanionBuilder,
          (
            StatusEventRow,
            BaseReferences<_$AppDatabase, $StatusEventsTable, StatusEventRow>,
          ),
          StatusEventRow,
          PrefetchHooks Function()
        > {
  $$StatusEventsTableTableManager(_$AppDatabase db, $StatusEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatusEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatusEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatusEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<BookStatus?> fromStatus = const Value.absent(),
                Value<BookStatus> toStatus = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatusEventsCompanion(
                id: id,
                bookId: bookId,
                fromStatus: fromStatus,
                toStatus: toStatus,
                at: at,
                unsent: unsent,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                Value<BookStatus?> fromStatus = const Value.absent(),
                required BookStatus toStatus,
                required DateTime at,
                Value<bool> unsent = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatusEventsCompanion.insert(
                id: id,
                bookId: bookId,
                fromStatus: fromStatus,
                toStatus: toStatus,
                at: at,
                unsent: unsent,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StatusEventsTable, StatusEventRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $StatusEventsTable,
                    StatusEventRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StatusEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StatusEventsTable,
      StatusEventRow,
      $$StatusEventsTableFilterComposer,
      $$StatusEventsTableOrderingComposer,
      $$StatusEventsTableAnnotationComposer,
      $$StatusEventsTableCreateCompanionBuilder,
      $$StatusEventsTableUpdateCompanionBuilder,
      (
        StatusEventRow,
        BaseReferences<_$AppDatabase, $StatusEventsTable, StatusEventRow>,
      ),
      StatusEventRow,
      PrefetchHooks Function()
    >;
typedef $$GoalsTableCreateCompanionBuilder = GoalsCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  required String id,
  required GoalKind targetKind,
  required double targetValue,
  required String dueOn,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$GoalsTableUpdateCompanionBuilder = GoalsCompanion Function({
  Value<int> updatedAt,
  Value<int?> deletedAt,
  Value<bool> unsent,
  Value<bool> aside,
  Value<String> id,
  Value<GoalKind> targetKind,
  Value<double> targetValue,
  Value<String> dueOn,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$GoalsTableFilterComposer extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<GoalKind, GoalKind, String> get targetKind =>
      $composableBuilder(
        column: $table.targetKind,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dueOn => $composableBuilder(
    column: $table.dueOn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$GoalsTableOrderingComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unsent => $composableBuilder(
    column: $table.unsent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aside => $composableBuilder(
    column: $table.aside,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetKind => $composableBuilder(
    column: $table.targetKind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dueOn => $composableBuilder(
    column: $table.dueOn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GoalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GoalsTable> {
  $$GoalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<bool> get unsent =>
      $composableBuilder(column: $table.unsent, builder: (column) => column);

  GeneratedColumn<bool> get aside =>
      $composableBuilder(column: $table.aside, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<GoalKind, String> get targetKind =>
      $composableBuilder(
        column: $table.targetKind,
        builder: (column) => column,
      );

  GeneratedColumn<double> get targetValue => $composableBuilder(
    column: $table.targetValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get dueOn =>
      $composableBuilder(column: $table.dueOn, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$GoalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GoalsTable,
          GoalRow,
          $$GoalsTableFilterComposer,
          $$GoalsTableOrderingComposer,
          $$GoalsTableAnnotationComposer,
          $$GoalsTableCreateCompanionBuilder,
          $$GoalsTableUpdateCompanionBuilder,
          (GoalRow, BaseReferences<_$AppDatabase, $GoalsTable, GoalRow>),
          GoalRow,
          PrefetchHooks Function()
        > {
  $$GoalsTableTableManager(_$AppDatabase db, $GoalsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GoalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GoalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GoalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<GoalKind> targetKind = const Value.absent(),
                Value<double> targetValue = const Value.absent(),
                Value<String> dueOn = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                targetKind: targetKind,
                targetValue: targetValue,
                dueOn: dueOn,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<int> updatedAt = const Value.absent(),
                Value<int?> deletedAt = const Value.absent(),
                Value<bool> unsent = const Value.absent(),
                Value<bool> aside = const Value.absent(),
                required String id,
                required GoalKind targetKind,
                required double targetValue,
                required String dueOn,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => GoalsCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                unsent: unsent,
                aside: aside,
                id: id,
                targetKind: targetKind,
                targetValue: targetValue,
                dueOn: dueOn,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GoalsTable, GoalRow>(table),
                  BaseReferences<_$AppDatabase, $GoalsTable, GoalRow>(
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

typedef $$GoalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GoalsTable,
      GoalRow,
      $$GoalsTableFilterComposer,
      $$GoalsTableOrderingComposer,
      $$GoalsTableAnnotationComposer,
      $$GoalsTableCreateCompanionBuilder,
      $$GoalsTableUpdateCompanionBuilder,
      (GoalRow, BaseReferences<_$AppDatabase, $GoalsTable, GoalRow>),
      GoalRow,
      PrefetchHooks Function()
    >;
typedef $$PileSnapshotsTableCreateCompanionBuilder =
    PileSnapshotsCompanion Function({
      required String day,
      required int books,
      required double centimeters,
      Value<int> rowid,
    });
typedef $$PileSnapshotsTableUpdateCompanionBuilder =
    PileSnapshotsCompanion Function({
      Value<String> day,
      Value<int> books,
      Value<double> centimeters,
      Value<int> rowid,
    });

class $$PileSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $PileSnapshotsTable> {
  $$PileSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get books => $composableBuilder(
    column: $table.books,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get centimeters => $composableBuilder(
    column: $table.centimeters,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PileSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $PileSnapshotsTable> {
  $$PileSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get day => $composableBuilder(
    column: $table.day,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get books => $composableBuilder(
    column: $table.books,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get centimeters => $composableBuilder(
    column: $table.centimeters,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PileSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PileSnapshotsTable> {
  $$PileSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get day =>
      $composableBuilder(column: $table.day, builder: (column) => column);

  GeneratedColumn<int> get books =>
      $composableBuilder(column: $table.books, builder: (column) => column);

  GeneratedColumn<double> get centimeters => $composableBuilder(
    column: $table.centimeters,
    builder: (column) => column,
  );
}

class $$PileSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PileSnapshotsTable,
          PileSnapshotRow,
          $$PileSnapshotsTableFilterComposer,
          $$PileSnapshotsTableOrderingComposer,
          $$PileSnapshotsTableAnnotationComposer,
          $$PileSnapshotsTableCreateCompanionBuilder,
          $$PileSnapshotsTableUpdateCompanionBuilder,
          (
            PileSnapshotRow,
            BaseReferences<_$AppDatabase, $PileSnapshotsTable, PileSnapshotRow>,
          ),
          PileSnapshotRow,
          PrefetchHooks Function()
        > {
  $$PileSnapshotsTableTableManager(_$AppDatabase db, $PileSnapshotsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PileSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PileSnapshotsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PileSnapshotsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> day = const Value.absent(),
                Value<int> books = const Value.absent(),
                Value<double> centimeters = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PileSnapshotsCompanion(
                day: day,
                books: books,
                centimeters: centimeters,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String day,
                required int books,
                required double centimeters,
                Value<int> rowid = const Value.absent(),
              }) => PileSnapshotsCompanion.insert(
                day: day,
                books: books,
                centimeters: centimeters,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PileSnapshotsTable, PileSnapshotRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PileSnapshotsTable,
                    PileSnapshotRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PileSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PileSnapshotsTable,
      PileSnapshotRow,
      $$PileSnapshotsTableFilterComposer,
      $$PileSnapshotsTableOrderingComposer,
      $$PileSnapshotsTableAnnotationComposer,
      $$PileSnapshotsTableCreateCompanionBuilder,
      $$PileSnapshotsTableUpdateCompanionBuilder,
      (
        PileSnapshotRow,
        BaseReferences<_$AppDatabase, $PileSnapshotsTable, PileSnapshotRow>,
      ),
      PileSnapshotRow,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  required String name,
  required String value,
  Value<int> rowid,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<String> name,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncStateTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTable,
          SyncStateRow,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> name = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SyncStateCompanion(name: name, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String name,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => SyncStateCompanion.insert(
                name: name,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStateTable, SyncStateRow>(table),
                  BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>(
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

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTable,
      SyncStateRow,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$PilesTableTableManager get piles =>
      $$PilesTableTableManager(_db, _db.piles);
  $$BooksTableTableManager get books =>
      $$BooksTableTableManager(_db, _db.books);
  $$PileScatterTableTableManager get pileScatter =>
      $$PileScatterTableTableManager(_db, _db.pileScatter);
  $$ExploreSwipesTableTableManager get exploreSwipes =>
      $$ExploreSwipesTableTableManager(_db, _db.exploreSwipes);
  $$ExploreStashTableTableManager get exploreStash =>
      $$ExploreStashTableTableManager(_db, _db.exploreStash);
  $$StatusEventsTableTableManager get statusEvents =>
      $$StatusEventsTableTableManager(_db, _db.statusEvents);
  $$GoalsTableTableManager get goals =>
      $$GoalsTableTableManager(_db, _db.goals);
  $$PileSnapshotsTableTableManager get pileSnapshots =>
      $$PileSnapshotsTableTableManager(_db, _db.pileSnapshots);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
}
