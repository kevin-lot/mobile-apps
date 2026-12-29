// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, SubscriptionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subscribedAtMeta = const VerificationMeta(
    'subscribedAt',
  );
  @override
  late final GeneratedColumn<DateTime> subscribedAt = GeneratedColumn<DateTime>(
    'subscribed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [feedUrl, subscribedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubscriptionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('subscribed_at')) {
      context.handle(
        _subscribedAtMeta,
        subscribedAt.isAcceptableOrUnknown(
          data['subscribed_at']!,
          _subscribedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_subscribedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedUrl};
  @override
  SubscriptionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubscriptionRow(
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      subscribedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}subscribed_at'],
      )!,
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }
}

class SubscriptionRow extends DataClass implements Insertable<SubscriptionRow> {
  /// Its [Podcasts] row: title, artwork, ids.
  final String feedUrl;
  final DateTime subscribedAt;
  const SubscriptionRow({required this.feedUrl, required this.subscribedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feed_url'] = Variable<String>(feedUrl);
    map['subscribed_at'] = Variable<DateTime>(subscribedAt);
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      feedUrl: Value(feedUrl),
      subscribedAt: Value(subscribedAt),
    );
  }

  factory SubscriptionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubscriptionRow(
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      subscribedAt: serializer.fromJson<DateTime>(json['subscribedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feedUrl': serializer.toJson<String>(feedUrl),
      'subscribedAt': serializer.toJson<DateTime>(subscribedAt),
    };
  }

  SubscriptionRow copyWith({String? feedUrl, DateTime? subscribedAt}) =>
      SubscriptionRow(
        feedUrl: feedUrl ?? this.feedUrl,
        subscribedAt: subscribedAt ?? this.subscribedAt,
      );
  SubscriptionRow copyWithCompanion(SubscriptionsCompanion data) {
    return SubscriptionRow(
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      subscribedAt: data.subscribedAt.present
          ? data.subscribedAt.value
          : this.subscribedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionRow(')
          ..write('feedUrl: $feedUrl, ')
          ..write('subscribedAt: $subscribedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(feedUrl, subscribedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubscriptionRow &&
          other.feedUrl == this.feedUrl &&
          other.subscribedAt == this.subscribedAt);
}

class SubscriptionsCompanion extends UpdateCompanion<SubscriptionRow> {
  final Value<String> feedUrl;
  final Value<DateTime> subscribedAt;
  final Value<int> rowid;
  const SubscriptionsCompanion({
    this.feedUrl = const Value.absent(),
    this.subscribedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    required String feedUrl,
    required DateTime subscribedAt,
    this.rowid = const Value.absent(),
  }) : feedUrl = Value(feedUrl),
       subscribedAt = Value(subscribedAt);
  static Insertable<SubscriptionRow> custom({
    Expression<String>? feedUrl,
    Expression<DateTime>? subscribedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feedUrl != null) 'feed_url': feedUrl,
      if (subscribedAt != null) 'subscribed_at': subscribedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<String>? feedUrl,
    Value<DateTime>? subscribedAt,
    Value<int>? rowid,
  }) {
    return SubscriptionsCompanion(
      feedUrl: feedUrl ?? this.feedUrl,
      subscribedAt: subscribedAt ?? this.subscribedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (subscribedAt.present) {
      map['subscribed_at'] = Variable<DateTime>(subscribedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('feedUrl: $feedUrl, ')
          ..write('subscribedAt: $subscribedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PodcastsTable extends Podcasts
    with TableInfo<$PodcastsTable, PodcastRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PodcastsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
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
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _artworkUrlMeta = const VerificationMeta(
    'artworkUrl',
  );
  @override
  late final GeneratedColumn<String> artworkUrl = GeneratedColumn<String>(
    'artwork_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _podcastIndexIdMeta = const VerificationMeta(
    'podcastIndexId',
  );
  @override
  late final GeneratedColumn<int> podcastIndexId = GeneratedColumn<int>(
    'podcast_index_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _itunesIdMeta = const VerificationMeta(
    'itunesId',
  );
  @override
  late final GeneratedColumn<int> itunesId = GeneratedColumn<int>(
    'itunes_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _etagMeta = const VerificationMeta('etag');
  @override
  late final GeneratedColumn<String> etag = GeneratedColumn<String>(
    'etag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastModifiedMeta = const VerificationMeta(
    'lastModified',
  );
  @override
  late final GeneratedColumn<String> lastModified = GeneratedColumn<String>(
    'last_modified',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _changedAtMeta = const VerificationMeta(
    'changedAt',
  );
  @override
  late final GeneratedColumn<DateTime> changedAt = GeneratedColumn<DateTime>(
    'changed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<DateTime> seenAt = GeneratedColumn<DateTime>(
    'seen_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    feedUrl,
    title,
    author,
    description,
    artworkUrl,
    link,
    podcastIndexId,
    itunesId,
    etag,
    lastModified,
    fetchedAt,
    changedAt,
    seenAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'podcasts';
  @override
  VerificationContext validateIntegrity(
    Insertable<PodcastRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('artwork_url')) {
      context.handle(
        _artworkUrlMeta,
        artworkUrl.isAcceptableOrUnknown(data['artwork_url']!, _artworkUrlMeta),
      );
    }
    if (data.containsKey('link')) {
      context.handle(
        _linkMeta,
        link.isAcceptableOrUnknown(data['link']!, _linkMeta),
      );
    }
    if (data.containsKey('podcast_index_id')) {
      context.handle(
        _podcastIndexIdMeta,
        podcastIndexId.isAcceptableOrUnknown(
          data['podcast_index_id']!,
          _podcastIndexIdMeta,
        ),
      );
    }
    if (data.containsKey('itunes_id')) {
      context.handle(
        _itunesIdMeta,
        itunesId.isAcceptableOrUnknown(data['itunes_id']!, _itunesIdMeta),
      );
    }
    if (data.containsKey('etag')) {
      context.handle(
        _etagMeta,
        etag.isAcceptableOrUnknown(data['etag']!, _etagMeta),
      );
    }
    if (data.containsKey('last_modified')) {
      context.handle(
        _lastModifiedMeta,
        lastModified.isAcceptableOrUnknown(
          data['last_modified']!,
          _lastModifiedMeta,
        ),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    }
    if (data.containsKey('changed_at')) {
      context.handle(
        _changedAtMeta,
        changedAt.isAcceptableOrUnknown(data['changed_at']!, _changedAtMeta),
      );
    }
    if (data.containsKey('seen_at')) {
      context.handle(
        _seenAtMeta,
        seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedUrl};
  @override
  PodcastRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PodcastRow(
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      artworkUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_url'],
      ),
      link: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}link'],
      ),
      podcastIndexId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}podcast_index_id'],
      ),
      itunesId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}itunes_id'],
      ),
      etag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}etag'],
      ),
      lastModified: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_modified'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      ),
      changedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}changed_at'],
      ),
      seenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}seen_at'],
      ),
    );
  }

  @override
  $PodcastsTable createAlias(String alias) {
    return $PodcastsTable(attachedDatabase, alias);
  }
}

class PodcastRow extends DataClass implements Insertable<PodcastRow> {
  final String feedUrl;
  final String title;
  final String? author;
  final String? description;
  final String? artworkUrl;
  final String? link;

  /// Podcast Index and Apple Podcasts ids, when known.
  final int? podcastIndexId;
  final int? itunesId;

  /// HTTP validators of the last response: the next fetch asks "changed
  /// since?" and usually gets a body-less 304.
  final String? etag;
  final String? lastModified;

  /// [fetchedAt] also moves with a 304 or a scan of the folder. [changedAt]
  /// moves only with new content.
  final DateTime? fetchedAt;
  final DateTime? changedAt;

  /// When its page was last open: episodes first seen after are "new".
  /// Null: never stored as a feed of its own (nothing is new).
  final DateTime? seenAt;
  const PodcastRow({
    required this.feedUrl,
    required this.title,
    this.author,
    this.description,
    this.artworkUrl,
    this.link,
    this.podcastIndexId,
    this.itunesId,
    this.etag,
    this.lastModified,
    this.fetchedAt,
    this.changedAt,
    this.seenAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feed_url'] = Variable<String>(feedUrl);
    map['title'] = Variable<String>(title);
    if (!nullToAbsent || author != null) {
      map['author'] = Variable<String>(author);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || artworkUrl != null) {
      map['artwork_url'] = Variable<String>(artworkUrl);
    }
    if (!nullToAbsent || link != null) {
      map['link'] = Variable<String>(link);
    }
    if (!nullToAbsent || podcastIndexId != null) {
      map['podcast_index_id'] = Variable<int>(podcastIndexId);
    }
    if (!nullToAbsent || itunesId != null) {
      map['itunes_id'] = Variable<int>(itunesId);
    }
    if (!nullToAbsent || etag != null) {
      map['etag'] = Variable<String>(etag);
    }
    if (!nullToAbsent || lastModified != null) {
      map['last_modified'] = Variable<String>(lastModified);
    }
    if (!nullToAbsent || fetchedAt != null) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt);
    }
    if (!nullToAbsent || changedAt != null) {
      map['changed_at'] = Variable<DateTime>(changedAt);
    }
    if (!nullToAbsent || seenAt != null) {
      map['seen_at'] = Variable<DateTime>(seenAt);
    }
    return map;
  }

  PodcastsCompanion toCompanion(bool nullToAbsent) {
    return PodcastsCompanion(
      feedUrl: Value(feedUrl),
      title: Value(title),
      author: author == null && nullToAbsent
          ? const Value.absent()
          : Value(author),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      artworkUrl: artworkUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkUrl),
      link: link == null && nullToAbsent ? const Value.absent() : Value(link),
      podcastIndexId: podcastIndexId == null && nullToAbsent
          ? const Value.absent()
          : Value(podcastIndexId),
      itunesId: itunesId == null && nullToAbsent
          ? const Value.absent()
          : Value(itunesId),
      etag: etag == null && nullToAbsent ? const Value.absent() : Value(etag),
      lastModified: lastModified == null && nullToAbsent
          ? const Value.absent()
          : Value(lastModified),
      fetchedAt: fetchedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(fetchedAt),
      changedAt: changedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(changedAt),
      seenAt: seenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(seenAt),
    );
  }

  factory PodcastRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PodcastRow(
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String?>(json['author']),
      description: serializer.fromJson<String?>(json['description']),
      artworkUrl: serializer.fromJson<String?>(json['artworkUrl']),
      link: serializer.fromJson<String?>(json['link']),
      podcastIndexId: serializer.fromJson<int?>(json['podcastIndexId']),
      itunesId: serializer.fromJson<int?>(json['itunesId']),
      etag: serializer.fromJson<String?>(json['etag']),
      lastModified: serializer.fromJson<String?>(json['lastModified']),
      fetchedAt: serializer.fromJson<DateTime?>(json['fetchedAt']),
      changedAt: serializer.fromJson<DateTime?>(json['changedAt']),
      seenAt: serializer.fromJson<DateTime?>(json['seenAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feedUrl': serializer.toJson<String>(feedUrl),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String?>(author),
      'description': serializer.toJson<String?>(description),
      'artworkUrl': serializer.toJson<String?>(artworkUrl),
      'link': serializer.toJson<String?>(link),
      'podcastIndexId': serializer.toJson<int?>(podcastIndexId),
      'itunesId': serializer.toJson<int?>(itunesId),
      'etag': serializer.toJson<String?>(etag),
      'lastModified': serializer.toJson<String?>(lastModified),
      'fetchedAt': serializer.toJson<DateTime?>(fetchedAt),
      'changedAt': serializer.toJson<DateTime?>(changedAt),
      'seenAt': serializer.toJson<DateTime?>(seenAt),
    };
  }

  PodcastRow copyWith({
    String? feedUrl,
    String? title,
    Value<String?> author = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> artworkUrl = const Value.absent(),
    Value<String?> link = const Value.absent(),
    Value<int?> podcastIndexId = const Value.absent(),
    Value<int?> itunesId = const Value.absent(),
    Value<String?> etag = const Value.absent(),
    Value<String?> lastModified = const Value.absent(),
    Value<DateTime?> fetchedAt = const Value.absent(),
    Value<DateTime?> changedAt = const Value.absent(),
    Value<DateTime?> seenAt = const Value.absent(),
  }) => PodcastRow(
    feedUrl: feedUrl ?? this.feedUrl,
    title: title ?? this.title,
    author: author.present ? author.value : this.author,
    description: description.present ? description.value : this.description,
    artworkUrl: artworkUrl.present ? artworkUrl.value : this.artworkUrl,
    link: link.present ? link.value : this.link,
    podcastIndexId: podcastIndexId.present
        ? podcastIndexId.value
        : this.podcastIndexId,
    itunesId: itunesId.present ? itunesId.value : this.itunesId,
    etag: etag.present ? etag.value : this.etag,
    lastModified: lastModified.present ? lastModified.value : this.lastModified,
    fetchedAt: fetchedAt.present ? fetchedAt.value : this.fetchedAt,
    changedAt: changedAt.present ? changedAt.value : this.changedAt,
    seenAt: seenAt.present ? seenAt.value : this.seenAt,
  );
  PodcastRow copyWithCompanion(PodcastsCompanion data) {
    return PodcastRow(
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      description: data.description.present
          ? data.description.value
          : this.description,
      artworkUrl: data.artworkUrl.present
          ? data.artworkUrl.value
          : this.artworkUrl,
      link: data.link.present ? data.link.value : this.link,
      podcastIndexId: data.podcastIndexId.present
          ? data.podcastIndexId.value
          : this.podcastIndexId,
      itunesId: data.itunesId.present ? data.itunesId.value : this.itunesId,
      etag: data.etag.present ? data.etag.value : this.etag,
      lastModified: data.lastModified.present
          ? data.lastModified.value
          : this.lastModified,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      changedAt: data.changedAt.present ? data.changedAt.value : this.changedAt,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PodcastRow(')
          ..write('feedUrl: $feedUrl, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('link: $link, ')
          ..write('podcastIndexId: $podcastIndexId, ')
          ..write('itunesId: $itunesId, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('changedAt: $changedAt, ')
          ..write('seenAt: $seenAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    feedUrl,
    title,
    author,
    description,
    artworkUrl,
    link,
    podcastIndexId,
    itunesId,
    etag,
    lastModified,
    fetchedAt,
    changedAt,
    seenAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PodcastRow &&
          other.feedUrl == this.feedUrl &&
          other.title == this.title &&
          other.author == this.author &&
          other.description == this.description &&
          other.artworkUrl == this.artworkUrl &&
          other.link == this.link &&
          other.podcastIndexId == this.podcastIndexId &&
          other.itunesId == this.itunesId &&
          other.etag == this.etag &&
          other.lastModified == this.lastModified &&
          other.fetchedAt == this.fetchedAt &&
          other.changedAt == this.changedAt &&
          other.seenAt == this.seenAt);
}

class PodcastsCompanion extends UpdateCompanion<PodcastRow> {
  final Value<String> feedUrl;
  final Value<String> title;
  final Value<String?> author;
  final Value<String?> description;
  final Value<String?> artworkUrl;
  final Value<String?> link;
  final Value<int?> podcastIndexId;
  final Value<int?> itunesId;
  final Value<String?> etag;
  final Value<String?> lastModified;
  final Value<DateTime?> fetchedAt;
  final Value<DateTime?> changedAt;
  final Value<DateTime?> seenAt;
  final Value<int> rowid;
  const PodcastsCompanion({
    this.feedUrl = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.link = const Value.absent(),
    this.podcastIndexId = const Value.absent(),
    this.itunesId = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.changedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PodcastsCompanion.insert({
    required String feedUrl,
    required String title,
    this.author = const Value.absent(),
    this.description = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.link = const Value.absent(),
    this.podcastIndexId = const Value.absent(),
    this.itunesId = const Value.absent(),
    this.etag = const Value.absent(),
    this.lastModified = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.changedAt = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : feedUrl = Value(feedUrl),
       title = Value(title);
  static Insertable<PodcastRow> custom({
    Expression<String>? feedUrl,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? description,
    Expression<String>? artworkUrl,
    Expression<String>? link,
    Expression<int>? podcastIndexId,
    Expression<int>? itunesId,
    Expression<String>? etag,
    Expression<String>? lastModified,
    Expression<DateTime>? fetchedAt,
    Expression<DateTime>? changedAt,
    Expression<DateTime>? seenAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feedUrl != null) 'feed_url': feedUrl,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (description != null) 'description': description,
      if (artworkUrl != null) 'artwork_url': artworkUrl,
      if (link != null) 'link': link,
      if (podcastIndexId != null) 'podcast_index_id': podcastIndexId,
      if (itunesId != null) 'itunes_id': itunesId,
      if (etag != null) 'etag': etag,
      if (lastModified != null) 'last_modified': lastModified,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (changedAt != null) 'changed_at': changedAt,
      if (seenAt != null) 'seen_at': seenAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PodcastsCompanion copyWith({
    Value<String>? feedUrl,
    Value<String>? title,
    Value<String?>? author,
    Value<String?>? description,
    Value<String?>? artworkUrl,
    Value<String?>? link,
    Value<int?>? podcastIndexId,
    Value<int?>? itunesId,
    Value<String?>? etag,
    Value<String?>? lastModified,
    Value<DateTime?>? fetchedAt,
    Value<DateTime?>? changedAt,
    Value<DateTime?>? seenAt,
    Value<int>? rowid,
  }) {
    return PodcastsCompanion(
      feedUrl: feedUrl ?? this.feedUrl,
      title: title ?? this.title,
      author: author ?? this.author,
      description: description ?? this.description,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      link: link ?? this.link,
      podcastIndexId: podcastIndexId ?? this.podcastIndexId,
      itunesId: itunesId ?? this.itunesId,
      etag: etag ?? this.etag,
      lastModified: lastModified ?? this.lastModified,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      changedAt: changedAt ?? this.changedAt,
      seenAt: seenAt ?? this.seenAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (artworkUrl.present) {
      map['artwork_url'] = Variable<String>(artworkUrl.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    if (podcastIndexId.present) {
      map['podcast_index_id'] = Variable<int>(podcastIndexId.value);
    }
    if (itunesId.present) {
      map['itunes_id'] = Variable<int>(itunesId.value);
    }
    if (etag.present) {
      map['etag'] = Variable<String>(etag.value);
    }
    if (lastModified.present) {
      map['last_modified'] = Variable<String>(lastModified.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (changedAt.present) {
      map['changed_at'] = Variable<DateTime>(changedAt.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<DateTime>(seenAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PodcastsCompanion(')
          ..write('feedUrl: $feedUrl, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('description: $description, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('link: $link, ')
          ..write('podcastIndexId: $podcastIndexId, ')
          ..write('itunesId: $itunesId, ')
          ..write('etag: $etag, ')
          ..write('lastModified: $lastModified, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('changedAt: $changedAt, ')
          ..write('seenAt: $seenAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EpisodesTable extends Episodes
    with TableInfo<$EpisodesTable, EpisodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EpisodesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guidMeta = const VerificationMeta('guid');
  @override
  late final GeneratedColumn<String> guid = GeneratedColumn<String>(
    'guid',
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
  static const VerificationMeta _audioUrlMeta = const VerificationMeta(
    'audioUrl',
  );
  @override
  late final GeneratedColumn<String> audioUrl = GeneratedColumn<String>(
    'audio_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mimeTypeMeta = const VerificationMeta(
    'mimeType',
  );
  @override
  late final GeneratedColumn<String> mimeType = GeneratedColumn<String>(
    'mime_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sizeInBytesMeta = const VerificationMeta(
    'sizeInBytes',
  );
  @override
  late final GeneratedColumn<int> sizeInBytes = GeneratedColumn<int>(
    'size_in_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta(
    'publishedAt',
  );
  @override
  late final GeneratedColumn<DateTime> publishedAt = GeneratedColumn<DateTime>(
    'published_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _linkMeta = const VerificationMeta('link');
  @override
  late final GeneratedColumn<String> link = GeneratedColumn<String>(
    'link',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chaptersMeta = const VerificationMeta(
    'chapters',
  );
  @override
  late final GeneratedColumn<String> chapters = GeneratedColumn<String>(
    'chapters',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chaptersUrlMeta = const VerificationMeta(
    'chaptersUrl',
  );
  @override
  late final GeneratedColumn<String> chaptersUrl = GeneratedColumn<String>(
    'chapters_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedChaptersMeta = const VerificationMeta(
    'fetchedChapters',
  );
  @override
  late final GeneratedColumn<String> fetchedChapters = GeneratedColumn<String>(
    'fetched_chapters',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feedOrderMeta = const VerificationMeta(
    'feedOrder',
  );
  @override
  late final GeneratedColumn<int> feedOrder = GeneratedColumn<int>(
    'feed_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firstSeenAtMeta = const VerificationMeta(
    'firstSeenAt',
  );
  @override
  late final GeneratedColumn<DateTime> firstSeenAt = GeneratedColumn<DateTime>(
    'first_seen_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _removedAtMeta = const VerificationMeta(
    'removedAt',
  );
  @override
  late final GeneratedColumn<DateTime> removedAt = GeneratedColumn<DateTime>(
    'removed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    episodeKey,
    feedUrl,
    guid,
    title,
    audioUrl,
    mimeType,
    sizeInBytes,
    description,
    publishedAt,
    durationMs,
    imageUrl,
    link,
    chapters,
    chaptersUrl,
    fetchedChapters,
    feedOrder,
    firstSeenAt,
    removedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'episodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<EpisodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('guid')) {
      context.handle(
        _guidMeta,
        guid.isAcceptableOrUnknown(data['guid']!, _guidMeta),
      );
    } else if (isInserting) {
      context.missing(_guidMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('audio_url')) {
      context.handle(
        _audioUrlMeta,
        audioUrl.isAcceptableOrUnknown(data['audio_url']!, _audioUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_audioUrlMeta);
    }
    if (data.containsKey('mime_type')) {
      context.handle(
        _mimeTypeMeta,
        mimeType.isAcceptableOrUnknown(data['mime_type']!, _mimeTypeMeta),
      );
    }
    if (data.containsKey('size_in_bytes')) {
      context.handle(
        _sizeInBytesMeta,
        sizeInBytes.isAcceptableOrUnknown(
          data['size_in_bytes']!,
          _sizeInBytesMeta,
        ),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(
          data['published_at']!,
          _publishedAtMeta,
        ),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('link')) {
      context.handle(
        _linkMeta,
        link.isAcceptableOrUnknown(data['link']!, _linkMeta),
      );
    }
    if (data.containsKey('chapters')) {
      context.handle(
        _chaptersMeta,
        chapters.isAcceptableOrUnknown(data['chapters']!, _chaptersMeta),
      );
    }
    if (data.containsKey('chapters_url')) {
      context.handle(
        _chaptersUrlMeta,
        chaptersUrl.isAcceptableOrUnknown(
          data['chapters_url']!,
          _chaptersUrlMeta,
        ),
      );
    }
    if (data.containsKey('fetched_chapters')) {
      context.handle(
        _fetchedChaptersMeta,
        fetchedChapters.isAcceptableOrUnknown(
          data['fetched_chapters']!,
          _fetchedChaptersMeta,
        ),
      );
    }
    if (data.containsKey('feed_order')) {
      context.handle(
        _feedOrderMeta,
        feedOrder.isAcceptableOrUnknown(data['feed_order']!, _feedOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_feedOrderMeta);
    }
    if (data.containsKey('first_seen_at')) {
      context.handle(
        _firstSeenAtMeta,
        firstSeenAt.isAcceptableOrUnknown(
          data['first_seen_at']!,
          _firstSeenAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_firstSeenAtMeta);
    }
    if (data.containsKey('removed_at')) {
      context.handle(
        _removedAtMeta,
        removedAt.isAcceptableOrUnknown(data['removed_at']!, _removedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {episodeKey};
  @override
  EpisodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EpisodeRow(
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      guid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}guid'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      audioUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_url'],
      )!,
      mimeType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mime_type'],
      ),
      sizeInBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_in_bytes'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}published_at'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      link: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}link'],
      ),
      chapters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapters'],
      ),
      chaptersUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapters_url'],
      ),
      fetchedChapters: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fetched_chapters'],
      ),
      feedOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feed_order'],
      )!,
      firstSeenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}first_seen_at'],
      )!,
      removedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}removed_at'],
      ),
    );
  }

  @override
  $EpisodesTable createAlias(String alias) {
    return $EpisodesTable(attachedDatabase, alias);
  }
}

class EpisodeRow extends DataClass implements Insertable<EpisodeRow> {
  /// `feedUrl#guid`: the key of [EpisodeProgressEntries] and [Downloads].
  final String episodeKey;
  final String feedUrl;

  /// Identifier within the feed: `<guid>`, or computed (`h1:`).
  final String guid;
  final String title;
  final String audioUrl;
  final String? mimeType;
  final int? sizeInBytes;

  /// In full (show notes, HTML).
  final String? description;
  final DateTime? publishedAt;
  final int? durationMs;
  final String? imageUrl;
  final String? link;

  /// Podlove chapters of the feed, as `encodeChapters` writes them.
  final String? chapters;

  /// The Podcasting 2.0 chapters file of the feed.
  final String? chaptersUrl;

  /// The chapters of [chaptersUrl], once read: `encodeChapters`. Cleared
  /// when the feed gives another URL.
  final String? fetchedChapters;

  /// Place in the last read of the feed (0 = first): orders undated
  /// episodes.
  final int feedOrder;

  /// When the episode first appeared: what makes it "new".
  final DateTime firstSeenAt;

  /// Gone from the feed, kept because it's in use (progress, download,
  /// queue). Null while in the feed.
  final DateTime? removedAt;
  const EpisodeRow({
    required this.episodeKey,
    required this.feedUrl,
    required this.guid,
    required this.title,
    required this.audioUrl,
    this.mimeType,
    this.sizeInBytes,
    this.description,
    this.publishedAt,
    this.durationMs,
    this.imageUrl,
    this.link,
    this.chapters,
    this.chaptersUrl,
    this.fetchedChapters,
    required this.feedOrder,
    required this.firstSeenAt,
    this.removedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['episode_key'] = Variable<String>(episodeKey);
    map['feed_url'] = Variable<String>(feedUrl);
    map['guid'] = Variable<String>(guid);
    map['title'] = Variable<String>(title);
    map['audio_url'] = Variable<String>(audioUrl);
    if (!nullToAbsent || mimeType != null) {
      map['mime_type'] = Variable<String>(mimeType);
    }
    if (!nullToAbsent || sizeInBytes != null) {
      map['size_in_bytes'] = Variable<int>(sizeInBytes);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    if (!nullToAbsent || publishedAt != null) {
      map['published_at'] = Variable<DateTime>(publishedAt);
    }
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || link != null) {
      map['link'] = Variable<String>(link);
    }
    if (!nullToAbsent || chapters != null) {
      map['chapters'] = Variable<String>(chapters);
    }
    if (!nullToAbsent || chaptersUrl != null) {
      map['chapters_url'] = Variable<String>(chaptersUrl);
    }
    if (!nullToAbsent || fetchedChapters != null) {
      map['fetched_chapters'] = Variable<String>(fetchedChapters);
    }
    map['feed_order'] = Variable<int>(feedOrder);
    map['first_seen_at'] = Variable<DateTime>(firstSeenAt);
    if (!nullToAbsent || removedAt != null) {
      map['removed_at'] = Variable<DateTime>(removedAt);
    }
    return map;
  }

  EpisodesCompanion toCompanion(bool nullToAbsent) {
    return EpisodesCompanion(
      episodeKey: Value(episodeKey),
      feedUrl: Value(feedUrl),
      guid: Value(guid),
      title: Value(title),
      audioUrl: Value(audioUrl),
      mimeType: mimeType == null && nullToAbsent
          ? const Value.absent()
          : Value(mimeType),
      sizeInBytes: sizeInBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(sizeInBytes),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      publishedAt: publishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedAt),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      link: link == null && nullToAbsent ? const Value.absent() : Value(link),
      chapters: chapters == null && nullToAbsent
          ? const Value.absent()
          : Value(chapters),
      chaptersUrl: chaptersUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(chaptersUrl),
      fetchedChapters: fetchedChapters == null && nullToAbsent
          ? const Value.absent()
          : Value(fetchedChapters),
      feedOrder: Value(feedOrder),
      firstSeenAt: Value(firstSeenAt),
      removedAt: removedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(removedAt),
    );
  }

  factory EpisodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EpisodeRow(
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      guid: serializer.fromJson<String>(json['guid']),
      title: serializer.fromJson<String>(json['title']),
      audioUrl: serializer.fromJson<String>(json['audioUrl']),
      mimeType: serializer.fromJson<String?>(json['mimeType']),
      sizeInBytes: serializer.fromJson<int?>(json['sizeInBytes']),
      description: serializer.fromJson<String?>(json['description']),
      publishedAt: serializer.fromJson<DateTime?>(json['publishedAt']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      link: serializer.fromJson<String?>(json['link']),
      chapters: serializer.fromJson<String?>(json['chapters']),
      chaptersUrl: serializer.fromJson<String?>(json['chaptersUrl']),
      fetchedChapters: serializer.fromJson<String?>(json['fetchedChapters']),
      feedOrder: serializer.fromJson<int>(json['feedOrder']),
      firstSeenAt: serializer.fromJson<DateTime>(json['firstSeenAt']),
      removedAt: serializer.fromJson<DateTime?>(json['removedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'episodeKey': serializer.toJson<String>(episodeKey),
      'feedUrl': serializer.toJson<String>(feedUrl),
      'guid': serializer.toJson<String>(guid),
      'title': serializer.toJson<String>(title),
      'audioUrl': serializer.toJson<String>(audioUrl),
      'mimeType': serializer.toJson<String?>(mimeType),
      'sizeInBytes': serializer.toJson<int?>(sizeInBytes),
      'description': serializer.toJson<String?>(description),
      'publishedAt': serializer.toJson<DateTime?>(publishedAt),
      'durationMs': serializer.toJson<int?>(durationMs),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'link': serializer.toJson<String?>(link),
      'chapters': serializer.toJson<String?>(chapters),
      'chaptersUrl': serializer.toJson<String?>(chaptersUrl),
      'fetchedChapters': serializer.toJson<String?>(fetchedChapters),
      'feedOrder': serializer.toJson<int>(feedOrder),
      'firstSeenAt': serializer.toJson<DateTime>(firstSeenAt),
      'removedAt': serializer.toJson<DateTime?>(removedAt),
    };
  }

  EpisodeRow copyWith({
    String? episodeKey,
    String? feedUrl,
    String? guid,
    String? title,
    String? audioUrl,
    Value<String?> mimeType = const Value.absent(),
    Value<int?> sizeInBytes = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<DateTime?> publishedAt = const Value.absent(),
    Value<int?> durationMs = const Value.absent(),
    Value<String?> imageUrl = const Value.absent(),
    Value<String?> link = const Value.absent(),
    Value<String?> chapters = const Value.absent(),
    Value<String?> chaptersUrl = const Value.absent(),
    Value<String?> fetchedChapters = const Value.absent(),
    int? feedOrder,
    DateTime? firstSeenAt,
    Value<DateTime?> removedAt = const Value.absent(),
  }) => EpisodeRow(
    episodeKey: episodeKey ?? this.episodeKey,
    feedUrl: feedUrl ?? this.feedUrl,
    guid: guid ?? this.guid,
    title: title ?? this.title,
    audioUrl: audioUrl ?? this.audioUrl,
    mimeType: mimeType.present ? mimeType.value : this.mimeType,
    sizeInBytes: sizeInBytes.present ? sizeInBytes.value : this.sizeInBytes,
    description: description.present ? description.value : this.description,
    publishedAt: publishedAt.present ? publishedAt.value : this.publishedAt,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    link: link.present ? link.value : this.link,
    chapters: chapters.present ? chapters.value : this.chapters,
    chaptersUrl: chaptersUrl.present ? chaptersUrl.value : this.chaptersUrl,
    fetchedChapters: fetchedChapters.present
        ? fetchedChapters.value
        : this.fetchedChapters,
    feedOrder: feedOrder ?? this.feedOrder,
    firstSeenAt: firstSeenAt ?? this.firstSeenAt,
    removedAt: removedAt.present ? removedAt.value : this.removedAt,
  );
  EpisodeRow copyWithCompanion(EpisodesCompanion data) {
    return EpisodeRow(
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      guid: data.guid.present ? data.guid.value : this.guid,
      title: data.title.present ? data.title.value : this.title,
      audioUrl: data.audioUrl.present ? data.audioUrl.value : this.audioUrl,
      mimeType: data.mimeType.present ? data.mimeType.value : this.mimeType,
      sizeInBytes: data.sizeInBytes.present
          ? data.sizeInBytes.value
          : this.sizeInBytes,
      description: data.description.present
          ? data.description.value
          : this.description,
      publishedAt: data.publishedAt.present
          ? data.publishedAt.value
          : this.publishedAt,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      link: data.link.present ? data.link.value : this.link,
      chapters: data.chapters.present ? data.chapters.value : this.chapters,
      chaptersUrl: data.chaptersUrl.present
          ? data.chaptersUrl.value
          : this.chaptersUrl,
      fetchedChapters: data.fetchedChapters.present
          ? data.fetchedChapters.value
          : this.fetchedChapters,
      feedOrder: data.feedOrder.present ? data.feedOrder.value : this.feedOrder,
      firstSeenAt: data.firstSeenAt.present
          ? data.firstSeenAt.value
          : this.firstSeenAt,
      removedAt: data.removedAt.present ? data.removedAt.value : this.removedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EpisodeRow(')
          ..write('episodeKey: $episodeKey, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('guid: $guid, ')
          ..write('title: $title, ')
          ..write('audioUrl: $audioUrl, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeInBytes: $sizeInBytes, ')
          ..write('description: $description, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('link: $link, ')
          ..write('chapters: $chapters, ')
          ..write('chaptersUrl: $chaptersUrl, ')
          ..write('fetchedChapters: $fetchedChapters, ')
          ..write('feedOrder: $feedOrder, ')
          ..write('firstSeenAt: $firstSeenAt, ')
          ..write('removedAt: $removedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    episodeKey,
    feedUrl,
    guid,
    title,
    audioUrl,
    mimeType,
    sizeInBytes,
    description,
    publishedAt,
    durationMs,
    imageUrl,
    link,
    chapters,
    chaptersUrl,
    fetchedChapters,
    feedOrder,
    firstSeenAt,
    removedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EpisodeRow &&
          other.episodeKey == this.episodeKey &&
          other.feedUrl == this.feedUrl &&
          other.guid == this.guid &&
          other.title == this.title &&
          other.audioUrl == this.audioUrl &&
          other.mimeType == this.mimeType &&
          other.sizeInBytes == this.sizeInBytes &&
          other.description == this.description &&
          other.publishedAt == this.publishedAt &&
          other.durationMs == this.durationMs &&
          other.imageUrl == this.imageUrl &&
          other.link == this.link &&
          other.chapters == this.chapters &&
          other.chaptersUrl == this.chaptersUrl &&
          other.fetchedChapters == this.fetchedChapters &&
          other.feedOrder == this.feedOrder &&
          other.firstSeenAt == this.firstSeenAt &&
          other.removedAt == this.removedAt);
}

class EpisodesCompanion extends UpdateCompanion<EpisodeRow> {
  final Value<String> episodeKey;
  final Value<String> feedUrl;
  final Value<String> guid;
  final Value<String> title;
  final Value<String> audioUrl;
  final Value<String?> mimeType;
  final Value<int?> sizeInBytes;
  final Value<String?> description;
  final Value<DateTime?> publishedAt;
  final Value<int?> durationMs;
  final Value<String?> imageUrl;
  final Value<String?> link;
  final Value<String?> chapters;
  final Value<String?> chaptersUrl;
  final Value<String?> fetchedChapters;
  final Value<int> feedOrder;
  final Value<DateTime> firstSeenAt;
  final Value<DateTime?> removedAt;
  final Value<int> rowid;
  const EpisodesCompanion({
    this.episodeKey = const Value.absent(),
    this.feedUrl = const Value.absent(),
    this.guid = const Value.absent(),
    this.title = const Value.absent(),
    this.audioUrl = const Value.absent(),
    this.mimeType = const Value.absent(),
    this.sizeInBytes = const Value.absent(),
    this.description = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.link = const Value.absent(),
    this.chapters = const Value.absent(),
    this.chaptersUrl = const Value.absent(),
    this.fetchedChapters = const Value.absent(),
    this.feedOrder = const Value.absent(),
    this.firstSeenAt = const Value.absent(),
    this.removedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EpisodesCompanion.insert({
    required String episodeKey,
    required String feedUrl,
    required String guid,
    required String title,
    required String audioUrl,
    this.mimeType = const Value.absent(),
    this.sizeInBytes = const Value.absent(),
    this.description = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.link = const Value.absent(),
    this.chapters = const Value.absent(),
    this.chaptersUrl = const Value.absent(),
    this.fetchedChapters = const Value.absent(),
    required int feedOrder,
    required DateTime firstSeenAt,
    this.removedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : episodeKey = Value(episodeKey),
       feedUrl = Value(feedUrl),
       guid = Value(guid),
       title = Value(title),
       audioUrl = Value(audioUrl),
       feedOrder = Value(feedOrder),
       firstSeenAt = Value(firstSeenAt);
  static Insertable<EpisodeRow> custom({
    Expression<String>? episodeKey,
    Expression<String>? feedUrl,
    Expression<String>? guid,
    Expression<String>? title,
    Expression<String>? audioUrl,
    Expression<String>? mimeType,
    Expression<int>? sizeInBytes,
    Expression<String>? description,
    Expression<DateTime>? publishedAt,
    Expression<int>? durationMs,
    Expression<String>? imageUrl,
    Expression<String>? link,
    Expression<String>? chapters,
    Expression<String>? chaptersUrl,
    Expression<String>? fetchedChapters,
    Expression<int>? feedOrder,
    Expression<DateTime>? firstSeenAt,
    Expression<DateTime>? removedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (episodeKey != null) 'episode_key': episodeKey,
      if (feedUrl != null) 'feed_url': feedUrl,
      if (guid != null) 'guid': guid,
      if (title != null) 'title': title,
      if (audioUrl != null) 'audio_url': audioUrl,
      if (mimeType != null) 'mime_type': mimeType,
      if (sizeInBytes != null) 'size_in_bytes': sizeInBytes,
      if (description != null) 'description': description,
      if (publishedAt != null) 'published_at': publishedAt,
      if (durationMs != null) 'duration_ms': durationMs,
      if (imageUrl != null) 'image_url': imageUrl,
      if (link != null) 'link': link,
      if (chapters != null) 'chapters': chapters,
      if (chaptersUrl != null) 'chapters_url': chaptersUrl,
      if (fetchedChapters != null) 'fetched_chapters': fetchedChapters,
      if (feedOrder != null) 'feed_order': feedOrder,
      if (firstSeenAt != null) 'first_seen_at': firstSeenAt,
      if (removedAt != null) 'removed_at': removedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EpisodesCompanion copyWith({
    Value<String>? episodeKey,
    Value<String>? feedUrl,
    Value<String>? guid,
    Value<String>? title,
    Value<String>? audioUrl,
    Value<String?>? mimeType,
    Value<int?>? sizeInBytes,
    Value<String?>? description,
    Value<DateTime?>? publishedAt,
    Value<int?>? durationMs,
    Value<String?>? imageUrl,
    Value<String?>? link,
    Value<String?>? chapters,
    Value<String?>? chaptersUrl,
    Value<String?>? fetchedChapters,
    Value<int>? feedOrder,
    Value<DateTime>? firstSeenAt,
    Value<DateTime?>? removedAt,
    Value<int>? rowid,
  }) {
    return EpisodesCompanion(
      episodeKey: episodeKey ?? this.episodeKey,
      feedUrl: feedUrl ?? this.feedUrl,
      guid: guid ?? this.guid,
      title: title ?? this.title,
      audioUrl: audioUrl ?? this.audioUrl,
      mimeType: mimeType ?? this.mimeType,
      sizeInBytes: sizeInBytes ?? this.sizeInBytes,
      description: description ?? this.description,
      publishedAt: publishedAt ?? this.publishedAt,
      durationMs: durationMs ?? this.durationMs,
      imageUrl: imageUrl ?? this.imageUrl,
      link: link ?? this.link,
      chapters: chapters ?? this.chapters,
      chaptersUrl: chaptersUrl ?? this.chaptersUrl,
      fetchedChapters: fetchedChapters ?? this.fetchedChapters,
      feedOrder: feedOrder ?? this.feedOrder,
      firstSeenAt: firstSeenAt ?? this.firstSeenAt,
      removedAt: removedAt ?? this.removedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (guid.present) {
      map['guid'] = Variable<String>(guid.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (audioUrl.present) {
      map['audio_url'] = Variable<String>(audioUrl.value);
    }
    if (mimeType.present) {
      map['mime_type'] = Variable<String>(mimeType.value);
    }
    if (sizeInBytes.present) {
      map['size_in_bytes'] = Variable<int>(sizeInBytes.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<DateTime>(publishedAt.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (link.present) {
      map['link'] = Variable<String>(link.value);
    }
    if (chapters.present) {
      map['chapters'] = Variable<String>(chapters.value);
    }
    if (chaptersUrl.present) {
      map['chapters_url'] = Variable<String>(chaptersUrl.value);
    }
    if (fetchedChapters.present) {
      map['fetched_chapters'] = Variable<String>(fetchedChapters.value);
    }
    if (feedOrder.present) {
      map['feed_order'] = Variable<int>(feedOrder.value);
    }
    if (firstSeenAt.present) {
      map['first_seen_at'] = Variable<DateTime>(firstSeenAt.value);
    }
    if (removedAt.present) {
      map['removed_at'] = Variable<DateTime>(removedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EpisodesCompanion(')
          ..write('episodeKey: $episodeKey, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('guid: $guid, ')
          ..write('title: $title, ')
          ..write('audioUrl: $audioUrl, ')
          ..write('mimeType: $mimeType, ')
          ..write('sizeInBytes: $sizeInBytes, ')
          ..write('description: $description, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('durationMs: $durationMs, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('link: $link, ')
          ..write('chapters: $chapters, ')
          ..write('chaptersUrl: $chaptersUrl, ')
          ..write('fetchedChapters: $fetchedChapters, ')
          ..write('feedOrder: $feedOrder, ')
          ..write('firstSeenAt: $firstSeenAt, ')
          ..write('removedAt: $removedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DownloadsTable extends Downloads
    with TableInfo<$DownloadsTable, DownloadRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DownloadStatus, int> status =
      GeneratedColumn<int>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DownloadStatus>($DownloadsTable.$converterstatus);
  static const VerificationMeta _receivedBytesMeta = const VerificationMeta(
    'receivedBytes',
  );
  @override
  late final GeneratedColumn<int> receivedBytes = GeneratedColumn<int>(
    'received_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalBytesMeta = const VerificationMeta(
    'totalBytes',
  );
  @override
  late final GeneratedColumn<int> totalBytes = GeneratedColumn<int>(
    'total_bytes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
    episodeKey,
    filePath,
    status,
    receivedBytes,
    totalBytes,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'downloads';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    } else if (isInserting) {
      context.missing(_filePathMeta);
    }
    if (data.containsKey('received_bytes')) {
      context.handle(
        _receivedBytesMeta,
        receivedBytes.isAcceptableOrUnknown(
          data['received_bytes']!,
          _receivedBytesMeta,
        ),
      );
    }
    if (data.containsKey('total_bytes')) {
      context.handle(
        _totalBytesMeta,
        totalBytes.isAcceptableOrUnknown(data['total_bytes']!, _totalBytesMeta),
      );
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
  Set<GeneratedColumn> get $primaryKey => {episodeKey};
  @override
  DownloadRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadRow(
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      )!,
      status: $DownloadsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status'],
        )!,
      ),
      receivedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_bytes'],
      )!,
      totalBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_bytes'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DownloadsTable createAlias(String alias) {
    return $DownloadsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<DownloadStatus, int, int> $converterstatus =
      const EnumIndexConverter<DownloadStatus>(DownloadStatus.values);
}

class DownloadRow extends DataClass implements Insertable<DownloadRow> {
  /// `PodcastEpisode.key`: its [Episodes] row.
  final String episodeKey;
  final String filePath;
  final DownloadStatus status;
  final int receivedBytes;
  final int? totalBytes;
  final DateTime createdAt;
  const DownloadRow({
    required this.episodeKey,
    required this.filePath,
    required this.status,
    required this.receivedBytes,
    this.totalBytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['episode_key'] = Variable<String>(episodeKey);
    map['file_path'] = Variable<String>(filePath);
    {
      map['status'] = Variable<int>(
        $DownloadsTable.$converterstatus.toSql(status),
      );
    }
    map['received_bytes'] = Variable<int>(receivedBytes);
    if (!nullToAbsent || totalBytes != null) {
      map['total_bytes'] = Variable<int>(totalBytes);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DownloadsCompanion toCompanion(bool nullToAbsent) {
    return DownloadsCompanion(
      episodeKey: Value(episodeKey),
      filePath: Value(filePath),
      status: Value(status),
      receivedBytes: Value(receivedBytes),
      totalBytes: totalBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(totalBytes),
      createdAt: Value(createdAt),
    );
  }

  factory DownloadRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadRow(
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
      filePath: serializer.fromJson<String>(json['filePath']),
      status: $DownloadsTable.$converterstatus.fromJson(
        serializer.fromJson<int>(json['status']),
      ),
      receivedBytes: serializer.fromJson<int>(json['receivedBytes']),
      totalBytes: serializer.fromJson<int?>(json['totalBytes']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'episodeKey': serializer.toJson<String>(episodeKey),
      'filePath': serializer.toJson<String>(filePath),
      'status': serializer.toJson<int>(
        $DownloadsTable.$converterstatus.toJson(status),
      ),
      'receivedBytes': serializer.toJson<int>(receivedBytes),
      'totalBytes': serializer.toJson<int?>(totalBytes),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DownloadRow copyWith({
    String? episodeKey,
    String? filePath,
    DownloadStatus? status,
    int? receivedBytes,
    Value<int?> totalBytes = const Value.absent(),
    DateTime? createdAt,
  }) => DownloadRow(
    episodeKey: episodeKey ?? this.episodeKey,
    filePath: filePath ?? this.filePath,
    status: status ?? this.status,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    totalBytes: totalBytes.present ? totalBytes.value : this.totalBytes,
    createdAt: createdAt ?? this.createdAt,
  );
  DownloadRow copyWithCompanion(DownloadsCompanion data) {
    return DownloadRow(
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      status: data.status.present ? data.status.value : this.status,
      receivedBytes: data.receivedBytes.present
          ? data.receivedBytes.value
          : this.receivedBytes,
      totalBytes: data.totalBytes.present
          ? data.totalBytes.value
          : this.totalBytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadRow(')
          ..write('episodeKey: $episodeKey, ')
          ..write('filePath: $filePath, ')
          ..write('status: $status, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    episodeKey,
    filePath,
    status,
    receivedBytes,
    totalBytes,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadRow &&
          other.episodeKey == this.episodeKey &&
          other.filePath == this.filePath &&
          other.status == this.status &&
          other.receivedBytes == this.receivedBytes &&
          other.totalBytes == this.totalBytes &&
          other.createdAt == this.createdAt);
}

class DownloadsCompanion extends UpdateCompanion<DownloadRow> {
  final Value<String> episodeKey;
  final Value<String> filePath;
  final Value<DownloadStatus> status;
  final Value<int> receivedBytes;
  final Value<int?> totalBytes;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const DownloadsCompanion({
    this.episodeKey = const Value.absent(),
    this.filePath = const Value.absent(),
    this.status = const Value.absent(),
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadsCompanion.insert({
    required String episodeKey,
    required String filePath,
    required DownloadStatus status,
    this.receivedBytes = const Value.absent(),
    this.totalBytes = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : episodeKey = Value(episodeKey),
       filePath = Value(filePath),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<DownloadRow> custom({
    Expression<String>? episodeKey,
    Expression<String>? filePath,
    Expression<int>? status,
    Expression<int>? receivedBytes,
    Expression<int>? totalBytes,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (episodeKey != null) 'episode_key': episodeKey,
      if (filePath != null) 'file_path': filePath,
      if (status != null) 'status': status,
      if (receivedBytes != null) 'received_bytes': receivedBytes,
      if (totalBytes != null) 'total_bytes': totalBytes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadsCompanion copyWith({
    Value<String>? episodeKey,
    Value<String>? filePath,
    Value<DownloadStatus>? status,
    Value<int>? receivedBytes,
    Value<int?>? totalBytes,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return DownloadsCompanion(
      episodeKey: episodeKey ?? this.episodeKey,
      filePath: filePath ?? this.filePath,
      status: status ?? this.status,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(
        $DownloadsTable.$converterstatus.toSql(status.value),
      );
    }
    if (receivedBytes.present) {
      map['received_bytes'] = Variable<int>(receivedBytes.value);
    }
    if (totalBytes.present) {
      map['total_bytes'] = Variable<int>(totalBytes.value);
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
    return (StringBuffer('DownloadsCompanion(')
          ..write('episodeKey: $episodeKey, ')
          ..write('filePath: $filePath, ')
          ..write('status: $status, ')
          ..write('receivedBytes: $receivedBytes, ')
          ..write('totalBytes: $totalBytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QueueItemsTable extends QueueItems
    with TableInfo<$QueueItemsTable, QueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QueueItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, position, episodeKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'queue_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<QueueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QueueRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
    );
  }

  @override
  $QueueItemsTable createAlias(String alias) {
    return $QueueItemsTable(attachedDatabase, alias);
  }
}

class QueueRow extends DataClass implements Insertable<QueueRow> {
  final int id;
  final int position;
  final String episodeKey;
  const QueueRow({
    required this.id,
    required this.position,
    required this.episodeKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['position'] = Variable<int>(position);
    map['episode_key'] = Variable<String>(episodeKey);
    return map;
  }

  QueueItemsCompanion toCompanion(bool nullToAbsent) {
    return QueueItemsCompanion(
      id: Value(id),
      position: Value(position),
      episodeKey: Value(episodeKey),
    );
  }

  factory QueueRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QueueRow(
      id: serializer.fromJson<int>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'position': serializer.toJson<int>(position),
      'episodeKey': serializer.toJson<String>(episodeKey),
    };
  }

  QueueRow copyWith({int? id, int? position, String? episodeKey}) => QueueRow(
    id: id ?? this.id,
    position: position ?? this.position,
    episodeKey: episodeKey ?? this.episodeKey,
  );
  QueueRow copyWithCompanion(QueueItemsCompanion data) {
    return QueueRow(
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QueueRow(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('episodeKey: $episodeKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, position, episodeKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QueueRow &&
          other.id == this.id &&
          other.position == this.position &&
          other.episodeKey == this.episodeKey);
}

class QueueItemsCompanion extends UpdateCompanion<QueueRow> {
  final Value<int> id;
  final Value<int> position;
  final Value<String> episodeKey;
  const QueueItemsCompanion({
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.episodeKey = const Value.absent(),
  });
  QueueItemsCompanion.insert({
    this.id = const Value.absent(),
    required int position,
    required String episodeKey,
  }) : position = Value(position),
       episodeKey = Value(episodeKey);
  static Insertable<QueueRow> custom({
    Expression<int>? id,
    Expression<int>? position,
    Expression<String>? episodeKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (episodeKey != null) 'episode_key': episodeKey,
    });
  }

  QueueItemsCompanion copyWith({
    Value<int>? id,
    Value<int>? position,
    Value<String>? episodeKey,
  }) {
    return QueueItemsCompanion(
      id: id ?? this.id,
      position: position ?? this.position,
      episodeKey: episodeKey ?? this.episodeKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QueueItemsCompanion(')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('episodeKey: $episodeKey')
          ..write(')'))
        .toString();
  }
}

class $CurrentEpisodeTable extends CurrentEpisode
    with TableInfo<$CurrentEpisodeTable, CurrentEpisodeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CurrentEpisodeTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, episodeKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'current_episode';
  @override
  VerificationContext validateIntegrity(
    Insertable<CurrentEpisodeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CurrentEpisodeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CurrentEpisodeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
    );
  }

  @override
  $CurrentEpisodeTable createAlias(String alias) {
    return $CurrentEpisodeTable(attachedDatabase, alias);
  }
}

class CurrentEpisodeRow extends DataClass
    implements Insertable<CurrentEpisodeRow> {
  final int id;

  /// Its [Episodes] row, kept while in the player.
  final String episodeKey;
  const CurrentEpisodeRow({required this.id, required this.episodeKey});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['episode_key'] = Variable<String>(episodeKey);
    return map;
  }

  CurrentEpisodeCompanion toCompanion(bool nullToAbsent) {
    return CurrentEpisodeCompanion(
      id: Value(id),
      episodeKey: Value(episodeKey),
    );
  }

  factory CurrentEpisodeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CurrentEpisodeRow(
      id: serializer.fromJson<int>(json['id']),
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'episodeKey': serializer.toJson<String>(episodeKey),
    };
  }

  CurrentEpisodeRow copyWith({int? id, String? episodeKey}) =>
      CurrentEpisodeRow(
        id: id ?? this.id,
        episodeKey: episodeKey ?? this.episodeKey,
      );
  CurrentEpisodeRow copyWithCompanion(CurrentEpisodeCompanion data) {
    return CurrentEpisodeRow(
      id: data.id.present ? data.id.value : this.id,
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CurrentEpisodeRow(')
          ..write('id: $id, ')
          ..write('episodeKey: $episodeKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, episodeKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CurrentEpisodeRow &&
          other.id == this.id &&
          other.episodeKey == this.episodeKey);
}

class CurrentEpisodeCompanion extends UpdateCompanion<CurrentEpisodeRow> {
  final Value<int> id;
  final Value<String> episodeKey;
  const CurrentEpisodeCompanion({
    this.id = const Value.absent(),
    this.episodeKey = const Value.absent(),
  });
  CurrentEpisodeCompanion.insert({
    this.id = const Value.absent(),
    required String episodeKey,
  }) : episodeKey = Value(episodeKey);
  static Insertable<CurrentEpisodeRow> custom({
    Expression<int>? id,
    Expression<String>? episodeKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (episodeKey != null) 'episode_key': episodeKey,
    });
  }

  CurrentEpisodeCompanion copyWith({
    Value<int>? id,
    Value<String>? episodeKey,
  }) {
    return CurrentEpisodeCompanion(
      id: id ?? this.id,
      episodeKey: episodeKey ?? this.episodeKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CurrentEpisodeCompanion(')
          ..write('id: $id, ')
          ..write('episodeKey: $episodeKey')
          ..write(')'))
        .toString();
  }
}

class $EpisodeProgressEntriesTable extends EpisodeProgressEntries
    with TableInfo<$EpisodeProgressEntriesTable, EpisodeProgressRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EpisodeProgressEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMsMeta = const VerificationMeta(
    'positionMs',
  );
  @override
  late final GeneratedColumn<int> positionMs = GeneratedColumn<int>(
    'position_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _finishedMeta = const VerificationMeta(
    'finished',
  );
  @override
  late final GeneratedColumn<bool> finished = GeneratedColumn<bool>(
    'finished',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("finished" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    episodeKey,
    positionMs,
    durationMs,
    finished,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'episode_progress';
  @override
  VerificationContext validateIntegrity(
    Insertable<EpisodeProgressRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    if (data.containsKey('position_ms')) {
      context.handle(
        _positionMsMeta,
        positionMs.isAcceptableOrUnknown(data['position_ms']!, _positionMsMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMsMeta);
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('finished')) {
      context.handle(
        _finishedMeta,
        finished.isAcceptableOrUnknown(data['finished']!, _finishedMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {episodeKey};
  @override
  EpisodeProgressRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EpisodeProgressRow(
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
      positionMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position_ms'],
      )!,
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      ),
      finished: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}finished'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  $EpisodeProgressEntriesTable createAlias(String alias) {
    return $EpisodeProgressEntriesTable(attachedDatabase, alias);
  }
}

class EpisodeProgressRow extends DataClass
    implements Insertable<EpisodeProgressRow> {
  /// `PodcastEpisode.key`.
  final String episodeKey;
  final int positionMs;
  final int? durationMs;

  /// Listened to the end ("Played"). Cleared when started again.
  final bool finished;
  final int updatedAtMs;
  const EpisodeProgressRow({
    required this.episodeKey,
    required this.positionMs,
    this.durationMs,
    required this.finished,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['episode_key'] = Variable<String>(episodeKey);
    map['position_ms'] = Variable<int>(positionMs);
    if (!nullToAbsent || durationMs != null) {
      map['duration_ms'] = Variable<int>(durationMs);
    }
    map['finished'] = Variable<bool>(finished);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  EpisodeProgressEntriesCompanion toCompanion(bool nullToAbsent) {
    return EpisodeProgressEntriesCompanion(
      episodeKey: Value(episodeKey),
      positionMs: Value(positionMs),
      durationMs: durationMs == null && nullToAbsent
          ? const Value.absent()
          : Value(durationMs),
      finished: Value(finished),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory EpisodeProgressRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EpisodeProgressRow(
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
      positionMs: serializer.fromJson<int>(json['positionMs']),
      durationMs: serializer.fromJson<int?>(json['durationMs']),
      finished: serializer.fromJson<bool>(json['finished']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'episodeKey': serializer.toJson<String>(episodeKey),
      'positionMs': serializer.toJson<int>(positionMs),
      'durationMs': serializer.toJson<int?>(durationMs),
      'finished': serializer.toJson<bool>(finished),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
    };
  }

  EpisodeProgressRow copyWith({
    String? episodeKey,
    int? positionMs,
    Value<int?> durationMs = const Value.absent(),
    bool? finished,
    int? updatedAtMs,
  }) => EpisodeProgressRow(
    episodeKey: episodeKey ?? this.episodeKey,
    positionMs: positionMs ?? this.positionMs,
    durationMs: durationMs.present ? durationMs.value : this.durationMs,
    finished: finished ?? this.finished,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  EpisodeProgressRow copyWithCompanion(EpisodeProgressEntriesCompanion data) {
    return EpisodeProgressRow(
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
      positionMs: data.positionMs.present
          ? data.positionMs.value
          : this.positionMs,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      finished: data.finished.present ? data.finished.value : this.finished,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EpisodeProgressRow(')
          ..write('episodeKey: $episodeKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('finished: $finished, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(episodeKey, positionMs, durationMs, finished, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EpisodeProgressRow &&
          other.episodeKey == this.episodeKey &&
          other.positionMs == this.positionMs &&
          other.durationMs == this.durationMs &&
          other.finished == this.finished &&
          other.updatedAtMs == this.updatedAtMs);
}

class EpisodeProgressEntriesCompanion
    extends UpdateCompanion<EpisodeProgressRow> {
  final Value<String> episodeKey;
  final Value<int> positionMs;
  final Value<int?> durationMs;
  final Value<bool> finished;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const EpisodeProgressEntriesCompanion({
    this.episodeKey = const Value.absent(),
    this.positionMs = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.finished = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EpisodeProgressEntriesCompanion.insert({
    required String episodeKey,
    required int positionMs,
    this.durationMs = const Value.absent(),
    this.finished = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : episodeKey = Value(episodeKey),
       positionMs = Value(positionMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<EpisodeProgressRow> custom({
    Expression<String>? episodeKey,
    Expression<int>? positionMs,
    Expression<int>? durationMs,
    Expression<bool>? finished,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (episodeKey != null) 'episode_key': episodeKey,
      if (positionMs != null) 'position_ms': positionMs,
      if (durationMs != null) 'duration_ms': durationMs,
      if (finished != null) 'finished': finished,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EpisodeProgressEntriesCompanion copyWith({
    Value<String>? episodeKey,
    Value<int>? positionMs,
    Value<int?>? durationMs,
    Value<bool>? finished,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return EpisodeProgressEntriesCompanion(
      episodeKey: episodeKey ?? this.episodeKey,
      positionMs: positionMs ?? this.positionMs,
      durationMs: durationMs ?? this.durationMs,
      finished: finished ?? this.finished,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    if (positionMs.present) {
      map['position_ms'] = Variable<int>(positionMs.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (finished.present) {
      map['finished'] = Variable<bool>(finished.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EpisodeProgressEntriesCompanion(')
          ..write('episodeKey: $episodeKey, ')
          ..write('positionMs: $positionMs, ')
          ..write('durationMs: $durationMs, ')
          ..write('finished: $finished, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppleRatingCacheTable extends AppleRatingCache
    with TableInfo<$AppleRatingCacheTable, AppleRatingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppleRatingCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itunesIdMeta = const VerificationMeta(
    'itunesId',
  );
  @override
  late final GeneratedColumn<int> itunesId = GeneratedColumn<int>(
    'itunes_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _averageMeta = const VerificationMeta(
    'average',
  );
  @override
  late final GeneratedColumn<double> average = GeneratedColumn<double>(
    'average',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _countMeta = const VerificationMeta('count');
  @override
  late final GeneratedColumn<int> count = GeneratedColumn<int>(
    'count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    feedUrl,
    itunesId,
    average,
    count,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'apple_ratings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppleRatingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('itunes_id')) {
      context.handle(
        _itunesIdMeta,
        itunesId.isAcceptableOrUnknown(data['itunes_id']!, _itunesIdMeta),
      );
    }
    if (data.containsKey('average')) {
      context.handle(
        _averageMeta,
        average.isAcceptableOrUnknown(data['average']!, _averageMeta),
      );
    }
    if (data.containsKey('count')) {
      context.handle(
        _countMeta,
        count.isAcceptableOrUnknown(data['count']!, _countMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedUrl};
  @override
  AppleRatingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppleRatingRow(
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      itunesId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}itunes_id'],
      ),
      average: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}average'],
      ),
      count: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}count'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $AppleRatingCacheTable createAlias(String alias) {
    return $AppleRatingCacheTable(attachedDatabase, alias);
  }
}

class AppleRatingRow extends DataClass implements Insertable<AppleRatingRow> {
  final String feedUrl;
  final int? itunesId;
  final double? average;
  final int? count;
  final DateTime fetchedAt;
  const AppleRatingRow({
    required this.feedUrl,
    this.itunesId,
    this.average,
    this.count,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feed_url'] = Variable<String>(feedUrl);
    if (!nullToAbsent || itunesId != null) {
      map['itunes_id'] = Variable<int>(itunesId);
    }
    if (!nullToAbsent || average != null) {
      map['average'] = Variable<double>(average);
    }
    if (!nullToAbsent || count != null) {
      map['count'] = Variable<int>(count);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  AppleRatingCacheCompanion toCompanion(bool nullToAbsent) {
    return AppleRatingCacheCompanion(
      feedUrl: Value(feedUrl),
      itunesId: itunesId == null && nullToAbsent
          ? const Value.absent()
          : Value(itunesId),
      average: average == null && nullToAbsent
          ? const Value.absent()
          : Value(average),
      count: count == null && nullToAbsent
          ? const Value.absent()
          : Value(count),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory AppleRatingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppleRatingRow(
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      itunesId: serializer.fromJson<int?>(json['itunesId']),
      average: serializer.fromJson<double?>(json['average']),
      count: serializer.fromJson<int?>(json['count']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feedUrl': serializer.toJson<String>(feedUrl),
      'itunesId': serializer.toJson<int?>(itunesId),
      'average': serializer.toJson<double?>(average),
      'count': serializer.toJson<int?>(count),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  AppleRatingRow copyWith({
    String? feedUrl,
    Value<int?> itunesId = const Value.absent(),
    Value<double?> average = const Value.absent(),
    Value<int?> count = const Value.absent(),
    DateTime? fetchedAt,
  }) => AppleRatingRow(
    feedUrl: feedUrl ?? this.feedUrl,
    itunesId: itunesId.present ? itunesId.value : this.itunesId,
    average: average.present ? average.value : this.average,
    count: count.present ? count.value : this.count,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  AppleRatingRow copyWithCompanion(AppleRatingCacheCompanion data) {
    return AppleRatingRow(
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      itunesId: data.itunesId.present ? data.itunesId.value : this.itunesId,
      average: data.average.present ? data.average.value : this.average,
      count: data.count.present ? data.count.value : this.count,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppleRatingRow(')
          ..write('feedUrl: $feedUrl, ')
          ..write('itunesId: $itunesId, ')
          ..write('average: $average, ')
          ..write('count: $count, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(feedUrl, itunesId, average, count, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppleRatingRow &&
          other.feedUrl == this.feedUrl &&
          other.itunesId == this.itunesId &&
          other.average == this.average &&
          other.count == this.count &&
          other.fetchedAt == this.fetchedAt);
}

class AppleRatingCacheCompanion extends UpdateCompanion<AppleRatingRow> {
  final Value<String> feedUrl;
  final Value<int?> itunesId;
  final Value<double?> average;
  final Value<int?> count;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const AppleRatingCacheCompanion({
    this.feedUrl = const Value.absent(),
    this.itunesId = const Value.absent(),
    this.average = const Value.absent(),
    this.count = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppleRatingCacheCompanion.insert({
    required String feedUrl,
    this.itunesId = const Value.absent(),
    this.average = const Value.absent(),
    this.count = const Value.absent(),
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : feedUrl = Value(feedUrl),
       fetchedAt = Value(fetchedAt);
  static Insertable<AppleRatingRow> custom({
    Expression<String>? feedUrl,
    Expression<int>? itunesId,
    Expression<double>? average,
    Expression<int>? count,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feedUrl != null) 'feed_url': feedUrl,
      if (itunesId != null) 'itunes_id': itunesId,
      if (average != null) 'average': average,
      if (count != null) 'count': count,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppleRatingCacheCompanion copyWith({
    Value<String>? feedUrl,
    Value<int?>? itunesId,
    Value<double?>? average,
    Value<int?>? count,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return AppleRatingCacheCompanion(
      feedUrl: feedUrl ?? this.feedUrl,
      itunesId: itunesId ?? this.itunesId,
      average: average ?? this.average,
      count: count ?? this.count,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (itunesId.present) {
      map['itunes_id'] = Variable<int>(itunesId.value);
    }
    if (average.present) {
      map['average'] = Variable<double>(average.value);
    }
    if (count.present) {
      map['count'] = Variable<int>(count.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppleRatingCacheCompanion(')
          ..write('feedUrl: $feedUrl, ')
          ..write('itunesId: $itunesId, ')
          ..write('average: $average, ')
          ..write('count: $count, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CoverColorsTable extends CoverColors
    with TableInfo<$CoverColorsTable, CoverColorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CoverColorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _artworkUrlMeta = const VerificationMeta(
    'artworkUrl',
  );
  @override
  late final GeneratedColumn<String> artworkUrl = GeneratedColumn<String>(
    'artwork_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seedMeta = const VerificationMeta('seed');
  @override
  late final GeneratedColumn<int> seed = GeneratedColumn<int>(
    'seed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [artworkUrl, seed];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cover_colors';
  @override
  VerificationContext validateIntegrity(
    Insertable<CoverColorRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('artwork_url')) {
      context.handle(
        _artworkUrlMeta,
        artworkUrl.isAcceptableOrUnknown(data['artwork_url']!, _artworkUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_artworkUrlMeta);
    }
    if (data.containsKey('seed')) {
      context.handle(
        _seedMeta,
        seed.isAcceptableOrUnknown(data['seed']!, _seedMeta),
      );
    } else if (isInserting) {
      context.missing(_seedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {artworkUrl};
  @override
  CoverColorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CoverColorRow(
      artworkUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_url'],
      )!,
      seed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seed'],
      )!,
    );
  }

  @override
  $CoverColorsTable createAlias(String alias) {
    return $CoverColorsTable(attachedDatabase, alias);
  }
}

class CoverColorRow extends DataClass implements Insertable<CoverColorRow> {
  final String artworkUrl;

  /// ARGB.
  final int seed;
  const CoverColorRow({required this.artworkUrl, required this.seed});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['artwork_url'] = Variable<String>(artworkUrl);
    map['seed'] = Variable<int>(seed);
    return map;
  }

  CoverColorsCompanion toCompanion(bool nullToAbsent) {
    return CoverColorsCompanion(
      artworkUrl: Value(artworkUrl),
      seed: Value(seed),
    );
  }

  factory CoverColorRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CoverColorRow(
      artworkUrl: serializer.fromJson<String>(json['artworkUrl']),
      seed: serializer.fromJson<int>(json['seed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'artworkUrl': serializer.toJson<String>(artworkUrl),
      'seed': serializer.toJson<int>(seed),
    };
  }

  CoverColorRow copyWith({String? artworkUrl, int? seed}) => CoverColorRow(
    artworkUrl: artworkUrl ?? this.artworkUrl,
    seed: seed ?? this.seed,
  );
  CoverColorRow copyWithCompanion(CoverColorsCompanion data) {
    return CoverColorRow(
      artworkUrl: data.artworkUrl.present
          ? data.artworkUrl.value
          : this.artworkUrl,
      seed: data.seed.present ? data.seed.value : this.seed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CoverColorRow(')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('seed: $seed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(artworkUrl, seed);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CoverColorRow &&
          other.artworkUrl == this.artworkUrl &&
          other.seed == this.seed);
}

class CoverColorsCompanion extends UpdateCompanion<CoverColorRow> {
  final Value<String> artworkUrl;
  final Value<int> seed;
  final Value<int> rowid;
  const CoverColorsCompanion({
    this.artworkUrl = const Value.absent(),
    this.seed = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CoverColorsCompanion.insert({
    required String artworkUrl,
    required int seed,
    this.rowid = const Value.absent(),
  }) : artworkUrl = Value(artworkUrl),
       seed = Value(seed);
  static Insertable<CoverColorRow> custom({
    Expression<String>? artworkUrl,
    Expression<int>? seed,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (artworkUrl != null) 'artwork_url': artworkUrl,
      if (seed != null) 'seed': seed,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CoverColorsCompanion copyWith({
    Value<String>? artworkUrl,
    Value<int>? seed,
    Value<int>? rowid,
  }) {
    return CoverColorsCompanion(
      artworkUrl: artworkUrl ?? this.artworkUrl,
      seed: seed ?? this.seed,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (artworkUrl.present) {
      map['artwork_url'] = Variable<String>(artworkUrl.value);
    }
    if (seed.present) {
      map['seed'] = Variable<int>(seed.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CoverColorsCompanion(')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('seed: $seed, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TrendingPodcastsTable extends TrendingPodcasts
    with TableInfo<$TrendingPodcastsTable, TrendingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TrendingPodcastsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _podcastJsonMeta = const VerificationMeta(
    'podcastJson',
  );
  @override
  late final GeneratedColumn<String> podcastJson = GeneratedColumn<String>(
    'podcast_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [position, podcastJson, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'trending';
  @override
  VerificationContext validateIntegrity(
    Insertable<TrendingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('podcast_json')) {
      context.handle(
        _podcastJsonMeta,
        podcastJson.isAcceptableOrUnknown(
          data['podcast_json']!,
          _podcastJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_podcastJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {position};
  @override
  TrendingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TrendingRow(
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      podcastJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}podcast_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $TrendingPodcastsTable createAlias(String alias) {
    return $TrendingPodcastsTable(attachedDatabase, alias);
  }
}

class TrendingRow extends DataClass implements Insertable<TrendingRow> {
  /// 0 = first.
  final int position;

  /// `Podcast.toJson()`.
  final String podcastJson;
  final DateTime fetchedAt;
  const TrendingRow({
    required this.position,
    required this.podcastJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['position'] = Variable<int>(position);
    map['podcast_json'] = Variable<String>(podcastJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  TrendingPodcastsCompanion toCompanion(bool nullToAbsent) {
    return TrendingPodcastsCompanion(
      position: Value(position),
      podcastJson: Value(podcastJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory TrendingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TrendingRow(
      position: serializer.fromJson<int>(json['position']),
      podcastJson: serializer.fromJson<String>(json['podcastJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'position': serializer.toJson<int>(position),
      'podcastJson': serializer.toJson<String>(podcastJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  TrendingRow copyWith({
    int? position,
    String? podcastJson,
    DateTime? fetchedAt,
  }) => TrendingRow(
    position: position ?? this.position,
    podcastJson: podcastJson ?? this.podcastJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  TrendingRow copyWithCompanion(TrendingPodcastsCompanion data) {
    return TrendingRow(
      position: data.position.present ? data.position.value : this.position,
      podcastJson: data.podcastJson.present
          ? data.podcastJson.value
          : this.podcastJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TrendingRow(')
          ..write('position: $position, ')
          ..write('podcastJson: $podcastJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(position, podcastJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TrendingRow &&
          other.position == this.position &&
          other.podcastJson == this.podcastJson &&
          other.fetchedAt == this.fetchedAt);
}

class TrendingPodcastsCompanion extends UpdateCompanion<TrendingRow> {
  final Value<int> position;
  final Value<String> podcastJson;
  final Value<DateTime> fetchedAt;
  const TrendingPodcastsCompanion({
    this.position = const Value.absent(),
    this.podcastJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
  });
  TrendingPodcastsCompanion.insert({
    this.position = const Value.absent(),
    required String podcastJson,
    required DateTime fetchedAt,
  }) : podcastJson = Value(podcastJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<TrendingRow> custom({
    Expression<int>? position,
    Expression<String>? podcastJson,
    Expression<DateTime>? fetchedAt,
  }) {
    return RawValuesInsertable({
      if (position != null) 'position': position,
      if (podcastJson != null) 'podcast_json': podcastJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
    });
  }

  TrendingPodcastsCompanion copyWith({
    Value<int>? position,
    Value<String>? podcastJson,
    Value<DateTime>? fetchedAt,
  }) {
    return TrendingPodcastsCompanion(
      position: position ?? this.position,
      podcastJson: podcastJson ?? this.podcastJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (podcastJson.present) {
      map['podcast_json'] = Variable<String>(podcastJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TrendingPodcastsCompanion(')
          ..write('position: $position, ')
          ..write('podcastJson: $podcastJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }
}

class $LocalFilesTable extends LocalFiles
    with TableInfo<$LocalFilesTable, LocalFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _episodeKeyMeta = const VerificationMeta(
    'episodeKey',
  );
  @override
  late final GeneratedColumn<String> episodeKey = GeneratedColumn<String>(
    'episode_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeInBytesMeta = const VerificationMeta(
    'sizeInBytes',
  );
  @override
  late final GeneratedColumn<int> sizeInBytes = GeneratedColumn<int>(
    'size_in_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modifiedMsMeta = const VerificationMeta(
    'modifiedMs',
  );
  @override
  late final GeneratedColumn<int> modifiedMs = GeneratedColumn<int>(
    'modified_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artistMeta = const VerificationMeta('artist');
  @override
  late final GeneratedColumn<String> artist = GeneratedColumn<String>(
    'artist',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    episodeKey,
    feedUrl,
    sizeInBytes,
    modifiedMs,
    artist,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalFileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('episode_key')) {
      context.handle(
        _episodeKeyMeta,
        episodeKey.isAcceptableOrUnknown(data['episode_key']!, _episodeKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_episodeKeyMeta);
    }
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('size_in_bytes')) {
      context.handle(
        _sizeInBytesMeta,
        sizeInBytes.isAcceptableOrUnknown(
          data['size_in_bytes']!,
          _sizeInBytesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sizeInBytesMeta);
    }
    if (data.containsKey('modified_ms')) {
      context.handle(
        _modifiedMsMeta,
        modifiedMs.isAcceptableOrUnknown(data['modified_ms']!, _modifiedMsMeta),
      );
    } else if (isInserting) {
      context.missing(_modifiedMsMeta);
    }
    if (data.containsKey('artist')) {
      context.handle(
        _artistMeta,
        artist.isAcceptableOrUnknown(data['artist']!, _artistMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {episodeKey};
  @override
  LocalFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalFileRow(
      episodeKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}episode_key'],
      )!,
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      sizeInBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_in_bytes'],
      )!,
      modifiedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}modified_ms'],
      )!,
      artist: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artist'],
      ),
    );
  }

  @override
  $LocalFilesTable createAlias(String alias) {
    return $LocalFilesTable(attachedDatabase, alias);
  }
}

class LocalFileRow extends DataClass implements Insertable<LocalFileRow> {
  /// The episode's `feedUrl#guid` (its guid is the file path).
  final String episodeKey;
  final String feedUrl;

  /// The file's identity: rescanned when either changes.
  final int sizeInBytes;
  final int modifiedMs;

  /// From the tags: the show's author is the most common one.
  final String? artist;
  const LocalFileRow({
    required this.episodeKey,
    required this.feedUrl,
    required this.sizeInBytes,
    required this.modifiedMs,
    this.artist,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['episode_key'] = Variable<String>(episodeKey);
    map['feed_url'] = Variable<String>(feedUrl);
    map['size_in_bytes'] = Variable<int>(sizeInBytes);
    map['modified_ms'] = Variable<int>(modifiedMs);
    if (!nullToAbsent || artist != null) {
      map['artist'] = Variable<String>(artist);
    }
    return map;
  }

  LocalFilesCompanion toCompanion(bool nullToAbsent) {
    return LocalFilesCompanion(
      episodeKey: Value(episodeKey),
      feedUrl: Value(feedUrl),
      sizeInBytes: Value(sizeInBytes),
      modifiedMs: Value(modifiedMs),
      artist: artist == null && nullToAbsent
          ? const Value.absent()
          : Value(artist),
    );
  }

  factory LocalFileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalFileRow(
      episodeKey: serializer.fromJson<String>(json['episodeKey']),
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      sizeInBytes: serializer.fromJson<int>(json['sizeInBytes']),
      modifiedMs: serializer.fromJson<int>(json['modifiedMs']),
      artist: serializer.fromJson<String?>(json['artist']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'episodeKey': serializer.toJson<String>(episodeKey),
      'feedUrl': serializer.toJson<String>(feedUrl),
      'sizeInBytes': serializer.toJson<int>(sizeInBytes),
      'modifiedMs': serializer.toJson<int>(modifiedMs),
      'artist': serializer.toJson<String?>(artist),
    };
  }

  LocalFileRow copyWith({
    String? episodeKey,
    String? feedUrl,
    int? sizeInBytes,
    int? modifiedMs,
    Value<String?> artist = const Value.absent(),
  }) => LocalFileRow(
    episodeKey: episodeKey ?? this.episodeKey,
    feedUrl: feedUrl ?? this.feedUrl,
    sizeInBytes: sizeInBytes ?? this.sizeInBytes,
    modifiedMs: modifiedMs ?? this.modifiedMs,
    artist: artist.present ? artist.value : this.artist,
  );
  LocalFileRow copyWithCompanion(LocalFilesCompanion data) {
    return LocalFileRow(
      episodeKey: data.episodeKey.present
          ? data.episodeKey.value
          : this.episodeKey,
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      sizeInBytes: data.sizeInBytes.present
          ? data.sizeInBytes.value
          : this.sizeInBytes,
      modifiedMs: data.modifiedMs.present
          ? data.modifiedMs.value
          : this.modifiedMs,
      artist: data.artist.present ? data.artist.value : this.artist,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalFileRow(')
          ..write('episodeKey: $episodeKey, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('sizeInBytes: $sizeInBytes, ')
          ..write('modifiedMs: $modifiedMs, ')
          ..write('artist: $artist')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(episodeKey, feedUrl, sizeInBytes, modifiedMs, artist);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalFileRow &&
          other.episodeKey == this.episodeKey &&
          other.feedUrl == this.feedUrl &&
          other.sizeInBytes == this.sizeInBytes &&
          other.modifiedMs == this.modifiedMs &&
          other.artist == this.artist);
}

class LocalFilesCompanion extends UpdateCompanion<LocalFileRow> {
  final Value<String> episodeKey;
  final Value<String> feedUrl;
  final Value<int> sizeInBytes;
  final Value<int> modifiedMs;
  final Value<String?> artist;
  final Value<int> rowid;
  const LocalFilesCompanion({
    this.episodeKey = const Value.absent(),
    this.feedUrl = const Value.absent(),
    this.sizeInBytes = const Value.absent(),
    this.modifiedMs = const Value.absent(),
    this.artist = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalFilesCompanion.insert({
    required String episodeKey,
    required String feedUrl,
    required int sizeInBytes,
    required int modifiedMs,
    this.artist = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : episodeKey = Value(episodeKey),
       feedUrl = Value(feedUrl),
       sizeInBytes = Value(sizeInBytes),
       modifiedMs = Value(modifiedMs);
  static Insertable<LocalFileRow> custom({
    Expression<String>? episodeKey,
    Expression<String>? feedUrl,
    Expression<int>? sizeInBytes,
    Expression<int>? modifiedMs,
    Expression<String>? artist,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (episodeKey != null) 'episode_key': episodeKey,
      if (feedUrl != null) 'feed_url': feedUrl,
      if (sizeInBytes != null) 'size_in_bytes': sizeInBytes,
      if (modifiedMs != null) 'modified_ms': modifiedMs,
      if (artist != null) 'artist': artist,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalFilesCompanion copyWith({
    Value<String>? episodeKey,
    Value<String>? feedUrl,
    Value<int>? sizeInBytes,
    Value<int>? modifiedMs,
    Value<String?>? artist,
    Value<int>? rowid,
  }) {
    return LocalFilesCompanion(
      episodeKey: episodeKey ?? this.episodeKey,
      feedUrl: feedUrl ?? this.feedUrl,
      sizeInBytes: sizeInBytes ?? this.sizeInBytes,
      modifiedMs: modifiedMs ?? this.modifiedMs,
      artist: artist ?? this.artist,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (episodeKey.present) {
      map['episode_key'] = Variable<String>(episodeKey.value);
    }
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (sizeInBytes.present) {
      map['size_in_bytes'] = Variable<int>(sizeInBytes.value);
    }
    if (modifiedMs.present) {
      map['modified_ms'] = Variable<int>(modifiedMs.value);
    }
    if (artist.present) {
      map['artist'] = Variable<String>(artist.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalFilesCompanion(')
          ..write('episodeKey: $episodeKey, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('sizeInBytes: $sizeInBytes, ')
          ..write('modifiedMs: $modifiedMs, ')
          ..write('artist: $artist, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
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
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, position];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final int id;
  final String name;

  /// 0 = first.
  final int position;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.position,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['position'] = Variable<int>(position);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      position: Value(position),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      position: serializer.fromJson<int>(json['position']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'position': serializer.toJson<int>(position),
    };
  }

  CategoryRow copyWith({int? id, String? name, int? position}) => CategoryRow(
    id: id ?? this.id,
    name: name ?? this.name,
    position: position ?? this.position,
  );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      position: data.position.present ? data.position.value : this.position,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, position);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.position == this.position);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> position;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.position = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int position,
  }) : name = Value(name),
       position = Value(position);
  static Insertable<CategoryRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? position,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (position != null) 'position': position,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? position,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      position: position ?? this.position,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('position: $position')
          ..write(')'))
        .toString();
  }
}

class $LibraryOrderTable extends LibraryOrder
    with TableInfo<$LibraryOrderTable, LibraryOrderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LibraryOrderTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [feedUrl, position, categoryId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'library_order';
  @override
  VerificationContext validateIntegrity(
    Insertable<LibraryOrderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feedUrl};
  @override
  LibraryOrderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LibraryOrderRow(
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
    );
  }

  @override
  $LibraryOrderTable createAlias(String alias) {
    return $LibraryOrderTable(attachedDatabase, alias);
  }
}

class LibraryOrderRow extends DataClass implements Insertable<LibraryOrderRow> {
  /// The feed of the podcast, or the folder of a show.
  final String feedUrl;

  /// 0 = first.
  final int position;

  /// The `id` of its category. Null: no category.
  final int? categoryId;
  const LibraryOrderRow({
    required this.feedUrl,
    required this.position,
    this.categoryId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feed_url'] = Variable<String>(feedUrl);
    map['position'] = Variable<int>(position);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    return map;
  }

  LibraryOrderCompanion toCompanion(bool nullToAbsent) {
    return LibraryOrderCompanion(
      feedUrl: Value(feedUrl),
      position: Value(position),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
    );
  }

  factory LibraryOrderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LibraryOrderRow(
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
      position: serializer.fromJson<int>(json['position']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feedUrl': serializer.toJson<String>(feedUrl),
      'position': serializer.toJson<int>(position),
      'categoryId': serializer.toJson<int?>(categoryId),
    };
  }

  LibraryOrderRow copyWith({
    String? feedUrl,
    int? position,
    Value<int?> categoryId = const Value.absent(),
  }) => LibraryOrderRow(
    feedUrl: feedUrl ?? this.feedUrl,
    position: position ?? this.position,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
  );
  LibraryOrderRow copyWithCompanion(LibraryOrderCompanion data) {
    return LibraryOrderRow(
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
      position: data.position.present ? data.position.value : this.position,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LibraryOrderRow(')
          ..write('feedUrl: $feedUrl, ')
          ..write('position: $position, ')
          ..write('categoryId: $categoryId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(feedUrl, position, categoryId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LibraryOrderRow &&
          other.feedUrl == this.feedUrl &&
          other.position == this.position &&
          other.categoryId == this.categoryId);
}

class LibraryOrderCompanion extends UpdateCompanion<LibraryOrderRow> {
  final Value<String> feedUrl;
  final Value<int> position;
  final Value<int?> categoryId;
  final Value<int> rowid;
  const LibraryOrderCompanion({
    this.feedUrl = const Value.absent(),
    this.position = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LibraryOrderCompanion.insert({
    required String feedUrl,
    required int position,
    this.categoryId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : feedUrl = Value(feedUrl),
       position = Value(position);
  static Insertable<LibraryOrderRow> custom({
    Expression<String>? feedUrl,
    Expression<int>? position,
    Expression<int>? categoryId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feedUrl != null) 'feed_url': feedUrl,
      if (position != null) 'position': position,
      if (categoryId != null) 'category_id': categoryId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LibraryOrderCompanion copyWith({
    Value<String>? feedUrl,
    Value<int>? position,
    Value<int?>? categoryId,
    Value<int>? rowid,
  }) {
    return LibraryOrderCompanion(
      feedUrl: feedUrl ?? this.feedUrl,
      position: position ?? this.position,
      categoryId: categoryId ?? this.categoryId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LibraryOrderCompanion(')
          ..write('feedUrl: $feedUrl, ')
          ..write('position: $position, ')
          ..write('categoryId: $categoryId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FolderLinksTable extends FolderLinks
    with TableInfo<$FolderLinksTable, FolderLinkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FolderLinksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _folderUrlMeta = const VerificationMeta(
    'folderUrl',
  );
  @override
  late final GeneratedColumn<String> folderUrl = GeneratedColumn<String>(
    'folder_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedUrlMeta = const VerificationMeta(
    'feedUrl',
  );
  @override
  late final GeneratedColumn<String> feedUrl = GeneratedColumn<String>(
    'feed_url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [folderUrl, feedUrl];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'folder_links';
  @override
  VerificationContext validateIntegrity(
    Insertable<FolderLinkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('folder_url')) {
      context.handle(
        _folderUrlMeta,
        folderUrl.isAcceptableOrUnknown(data['folder_url']!, _folderUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_folderUrlMeta);
    }
    if (data.containsKey('feed_url')) {
      context.handle(
        _feedUrlMeta,
        feedUrl.isAcceptableOrUnknown(data['feed_url']!, _feedUrlMeta),
      );
    } else if (isInserting) {
      context.missing(_feedUrlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {folderUrl};
  @override
  FolderLinkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FolderLinkRow(
      folderUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}folder_url'],
      )!,
      feedUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_url'],
      )!,
    );
  }

  @override
  $FolderLinksTable createAlias(String alias) {
    return $FolderLinksTable(attachedDatabase, alias);
  }
}

class FolderLinkRow extends DataClass implements Insertable<FolderLinkRow> {
  /// The folder, as the feed URL of its show (`file:///…/Title/`).
  final String folderUrl;
  final String feedUrl;
  const FolderLinkRow({required this.folderUrl, required this.feedUrl});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['folder_url'] = Variable<String>(folderUrl);
    map['feed_url'] = Variable<String>(feedUrl);
    return map;
  }

  FolderLinksCompanion toCompanion(bool nullToAbsent) {
    return FolderLinksCompanion(
      folderUrl: Value(folderUrl),
      feedUrl: Value(feedUrl),
    );
  }

  factory FolderLinkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FolderLinkRow(
      folderUrl: serializer.fromJson<String>(json['folderUrl']),
      feedUrl: serializer.fromJson<String>(json['feedUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'folderUrl': serializer.toJson<String>(folderUrl),
      'feedUrl': serializer.toJson<String>(feedUrl),
    };
  }

  FolderLinkRow copyWith({String? folderUrl, String? feedUrl}) => FolderLinkRow(
    folderUrl: folderUrl ?? this.folderUrl,
    feedUrl: feedUrl ?? this.feedUrl,
  );
  FolderLinkRow copyWithCompanion(FolderLinksCompanion data) {
    return FolderLinkRow(
      folderUrl: data.folderUrl.present ? data.folderUrl.value : this.folderUrl,
      feedUrl: data.feedUrl.present ? data.feedUrl.value : this.feedUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FolderLinkRow(')
          ..write('folderUrl: $folderUrl, ')
          ..write('feedUrl: $feedUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(folderUrl, feedUrl);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FolderLinkRow &&
          other.folderUrl == this.folderUrl &&
          other.feedUrl == this.feedUrl);
}

class FolderLinksCompanion extends UpdateCompanion<FolderLinkRow> {
  final Value<String> folderUrl;
  final Value<String> feedUrl;
  final Value<int> rowid;
  const FolderLinksCompanion({
    this.folderUrl = const Value.absent(),
    this.feedUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FolderLinksCompanion.insert({
    required String folderUrl,
    required String feedUrl,
    this.rowid = const Value.absent(),
  }) : folderUrl = Value(folderUrl),
       feedUrl = Value(feedUrl);
  static Insertable<FolderLinkRow> custom({
    Expression<String>? folderUrl,
    Expression<String>? feedUrl,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (folderUrl != null) 'folder_url': folderUrl,
      if (feedUrl != null) 'feed_url': feedUrl,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FolderLinksCompanion copyWith({
    Value<String>? folderUrl,
    Value<String>? feedUrl,
    Value<int>? rowid,
  }) {
    return FolderLinksCompanion(
      folderUrl: folderUrl ?? this.folderUrl,
      feedUrl: feedUrl ?? this.feedUrl,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (folderUrl.present) {
      map['folder_url'] = Variable<String>(folderUrl.value);
    }
    if (feedUrl.present) {
      map['feed_url'] = Variable<String>(feedUrl.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FolderLinksCompanion(')
          ..write('folderUrl: $folderUrl, ')
          ..write('feedUrl: $feedUrl, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DownloadedFilesTable extends DownloadedFiles
    with TableInfo<$DownloadedFilesTable, DownloadedFileRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DownloadedFilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [path];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'downloaded_files';
  @override
  VerificationContext validateIntegrity(
    Insertable<DownloadedFileRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {path};
  @override
  DownloadedFileRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DownloadedFileRow(
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
    );
  }

  @override
  $DownloadedFilesTable createAlias(String alias) {
    return $DownloadedFilesTable(attachedDatabase, alias);
  }
}

class DownloadedFileRow extends DataClass
    implements Insertable<DownloadedFileRow> {
  final String path;
  const DownloadedFileRow({required this.path});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['path'] = Variable<String>(path);
    return map;
  }

  DownloadedFilesCompanion toCompanion(bool nullToAbsent) {
    return DownloadedFilesCompanion(path: Value(path));
  }

  factory DownloadedFileRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DownloadedFileRow(path: serializer.fromJson<String>(json['path']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'path': serializer.toJson<String>(path)};
  }

  DownloadedFileRow copyWith({String? path}) =>
      DownloadedFileRow(path: path ?? this.path);
  DownloadedFileRow copyWithCompanion(DownloadedFilesCompanion data) {
    return DownloadedFileRow(
      path: data.path.present ? data.path.value : this.path,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DownloadedFileRow(')
          ..write('path: $path')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => path.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DownloadedFileRow && other.path == this.path);
}

class DownloadedFilesCompanion extends UpdateCompanion<DownloadedFileRow> {
  final Value<String> path;
  final Value<int> rowid;
  const DownloadedFilesCompanion({
    this.path = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DownloadedFilesCompanion.insert({
    required String path,
    this.rowid = const Value.absent(),
  }) : path = Value(path);
  static Insertable<DownloadedFileRow> custom({
    Expression<String>? path,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (path != null) 'path': path,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DownloadedFilesCompanion copyWith({Value<String>? path, Value<int>? rowid}) {
    return DownloadedFilesCompanion(
      path: path ?? this.path,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DownloadedFilesCompanion(')
          ..write('path: $path, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final $PodcastsTable podcasts = $PodcastsTable(this);
  late final $EpisodesTable episodes = $EpisodesTable(this);
  late final $DownloadsTable downloads = $DownloadsTable(this);
  late final $QueueItemsTable queueItems = $QueueItemsTable(this);
  late final $CurrentEpisodeTable currentEpisode = $CurrentEpisodeTable(this);
  late final $EpisodeProgressEntriesTable episodeProgressEntries =
      $EpisodeProgressEntriesTable(this);
  late final $AppleRatingCacheTable appleRatingCache = $AppleRatingCacheTable(
    this,
  );
  late final $CoverColorsTable coverColors = $CoverColorsTable(this);
  late final $TrendingPodcastsTable trendingPodcasts = $TrendingPodcastsTable(
    this,
  );
  late final $LocalFilesTable localFiles = $LocalFilesTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $LibraryOrderTable libraryOrder = $LibraryOrderTable(this);
  late final $FolderLinksTable folderLinks = $FolderLinksTable(this);
  late final $DownloadedFilesTable downloadedFiles = $DownloadedFilesTable(
    this,
  );
  late final Index episodesByFeed = Index(
    'episodes_by_feed',
    'CREATE INDEX episodes_by_feed ON episodes (feed_url, published_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    subscriptions,
    podcasts,
    episodes,
    downloads,
    queueItems,
    currentEpisode,
    episodeProgressEntries,
    appleRatingCache,
    coverColors,
    trendingPodcasts,
    localFiles,
    categories,
    libraryOrder,
    folderLinks,
    downloadedFiles,
    episodesByFeed,
  ];
}

typedef $$SubscriptionsTableCreateCompanionBuilder =
    SubscriptionsCompanion Function({
      required String feedUrl,
      required DateTime subscribedAt,
      Value<int> rowid,
    });
typedef $$SubscriptionsTableUpdateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<String> feedUrl,
      Value<DateTime> subscribedAt,
      Value<int> rowid,
    });

class $$SubscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get subscribedAt => $composableBuilder(
    column: $table.subscribedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SubscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get subscribedAt => $composableBuilder(
    column: $table.subscribedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SubscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<DateTime> get subscribedAt => $composableBuilder(
    column: $table.subscribedAt,
    builder: (column) => column,
  );
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          SubscriptionRow,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (
            SubscriptionRow,
            BaseReferences<_$AppDatabase, $SubscriptionsTable, SubscriptionRow>,
          ),
          SubscriptionRow,
          PrefetchHooks Function()
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> feedUrl = const Value.absent(),
                Value<DateTime> subscribedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SubscriptionsCompanion(
                feedUrl: feedUrl,
                subscribedAt: subscribedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String feedUrl,
                required DateTime subscribedAt,
                Value<int> rowid = const Value.absent(),
              }) => SubscriptionsCompanion.insert(
                feedUrl: feedUrl,
                subscribedAt: subscribedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, SubscriptionRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SubscriptionsTable,
                    SubscriptionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      SubscriptionRow,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (
        SubscriptionRow,
        BaseReferences<_$AppDatabase, $SubscriptionsTable, SubscriptionRow>,
      ),
      SubscriptionRow,
      PrefetchHooks Function()
    >;
typedef $$PodcastsTableCreateCompanionBuilder = PodcastsCompanion Function({
  required String feedUrl,
  required String title,
  Value<String?> author,
  Value<String?> description,
  Value<String?> artworkUrl,
  Value<String?> link,
  Value<int?> podcastIndexId,
  Value<int?> itunesId,
  Value<String?> etag,
  Value<String?> lastModified,
  Value<DateTime?> fetchedAt,
  Value<DateTime?> changedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});
typedef $$PodcastsTableUpdateCompanionBuilder = PodcastsCompanion Function({
  Value<String> feedUrl,
  Value<String> title,
  Value<String?> author,
  Value<String?> description,
  Value<String?> artworkUrl,
  Value<String?> link,
  Value<int?> podcastIndexId,
  Value<int?> itunesId,
  Value<String?> etag,
  Value<String?> lastModified,
  Value<DateTime?> fetchedAt,
  Value<DateTime?> changedAt,
  Value<DateTime?> seenAt,
  Value<int> rowid,
});

class $$PodcastsTableFilterComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get podcastIndexId => $composableBuilder(
    column: $table.podcastIndexId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itunesId => $composableBuilder(
    column: $table.itunesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PodcastsTableOrderingComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get podcastIndexId => $composableBuilder(
    column: $table.podcastIndexId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itunesId => $composableBuilder(
    column: $table.itunesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get etag => $composableBuilder(
    column: $table.etag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get changedAt => $composableBuilder(
    column: $table.changedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get seenAt => $composableBuilder(
    column: $table.seenAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PodcastsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PodcastsTable> {
  $$PodcastsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get link =>
      $composableBuilder(column: $table.link, builder: (column) => column);

  GeneratedColumn<int> get podcastIndexId => $composableBuilder(
    column: $table.podcastIndexId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get itunesId =>
      $composableBuilder(column: $table.itunesId, builder: (column) => column);

  GeneratedColumn<String> get etag =>
      $composableBuilder(column: $table.etag, builder: (column) => column);

  GeneratedColumn<String> get lastModified => $composableBuilder(
    column: $table.lastModified,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get changedAt =>
      $composableBuilder(column: $table.changedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => column);
}

class $$PodcastsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PodcastsTable,
          PodcastRow,
          $$PodcastsTableFilterComposer,
          $$PodcastsTableOrderingComposer,
          $$PodcastsTableAnnotationComposer,
          $$PodcastsTableCreateCompanionBuilder,
          $$PodcastsTableUpdateCompanionBuilder,
          (
            PodcastRow,
            BaseReferences<_$AppDatabase, $PodcastsTable, PodcastRow>,
          ),
          PodcastRow,
          PrefetchHooks Function()
        > {
  $$PodcastsTableTableManager(_$AppDatabase db, $PodcastsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PodcastsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PodcastsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PodcastsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> feedUrl = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String?> author = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<String?> link = const Value.absent(),
                Value<int?> podcastIndexId = const Value.absent(),
                Value<int?> itunesId = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> lastModified = const Value.absent(),
                Value<DateTime?> fetchedAt = const Value.absent(),
                Value<DateTime?> changedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PodcastsCompanion(
                feedUrl: feedUrl,
                title: title,
                author: author,
                description: description,
                artworkUrl: artworkUrl,
                link: link,
                podcastIndexId: podcastIndexId,
                itunesId: itunesId,
                etag: etag,
                lastModified: lastModified,
                fetchedAt: fetchedAt,
                changedAt: changedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String feedUrl,
                required String title,
                Value<String?> author = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<String?> link = const Value.absent(),
                Value<int?> podcastIndexId = const Value.absent(),
                Value<int?> itunesId = const Value.absent(),
                Value<String?> etag = const Value.absent(),
                Value<String?> lastModified = const Value.absent(),
                Value<DateTime?> fetchedAt = const Value.absent(),
                Value<DateTime?> changedAt = const Value.absent(),
                Value<DateTime?> seenAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PodcastsCompanion.insert(
                feedUrl: feedUrl,
                title: title,
                author: author,
                description: description,
                artworkUrl: artworkUrl,
                link: link,
                podcastIndexId: podcastIndexId,
                itunesId: itunesId,
                etag: etag,
                lastModified: lastModified,
                fetchedAt: fetchedAt,
                changedAt: changedAt,
                seenAt: seenAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PodcastsTable, PodcastRow>(table),
                  BaseReferences<_$AppDatabase, $PodcastsTable, PodcastRow>(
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

typedef $$PodcastsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PodcastsTable,
      PodcastRow,
      $$PodcastsTableFilterComposer,
      $$PodcastsTableOrderingComposer,
      $$PodcastsTableAnnotationComposer,
      $$PodcastsTableCreateCompanionBuilder,
      $$PodcastsTableUpdateCompanionBuilder,
      (PodcastRow, BaseReferences<_$AppDatabase, $PodcastsTable, PodcastRow>),
      PodcastRow,
      PrefetchHooks Function()
    >;
typedef $$EpisodesTableCreateCompanionBuilder = EpisodesCompanion Function({
  required String episodeKey,
  required String feedUrl,
  required String guid,
  required String title,
  required String audioUrl,
  Value<String?> mimeType,
  Value<int?> sizeInBytes,
  Value<String?> description,
  Value<DateTime?> publishedAt,
  Value<int?> durationMs,
  Value<String?> imageUrl,
  Value<String?> link,
  Value<String?> chapters,
  Value<String?> chaptersUrl,
  Value<String?> fetchedChapters,
  required int feedOrder,
  required DateTime firstSeenAt,
  Value<DateTime?> removedAt,
  Value<int> rowid,
});
typedef $$EpisodesTableUpdateCompanionBuilder = EpisodesCompanion Function({
  Value<String> episodeKey,
  Value<String> feedUrl,
  Value<String> guid,
  Value<String> title,
  Value<String> audioUrl,
  Value<String?> mimeType,
  Value<int?> sizeInBytes,
  Value<String?> description,
  Value<DateTime?> publishedAt,
  Value<int?> durationMs,
  Value<String?> imageUrl,
  Value<String?> link,
  Value<String?> chapters,
  Value<String?> chaptersUrl,
  Value<String?> fetchedChapters,
  Value<int> feedOrder,
  Value<DateTime> firstSeenAt,
  Value<DateTime?> removedAt,
  Value<int> rowid,
});

class $$EpisodesTableFilterComposer
    extends Composer<_$AppDatabase, $EpisodesTable> {
  $$EpisodesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get guid => $composableBuilder(
    column: $table.guid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioUrl => $composableBuilder(
    column: $table.audioUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapters => $composableBuilder(
    column: $table.chapters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fetchedChapters => $composableBuilder(
    column: $table.fetchedChapters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feedOrder => $composableBuilder(
    column: $table.feedOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get firstSeenAt => $composableBuilder(
    column: $table.firstSeenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get removedAt => $composableBuilder(
    column: $table.removedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EpisodesTableOrderingComposer
    extends Composer<_$AppDatabase, $EpisodesTable> {
  $$EpisodesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get guid => $composableBuilder(
    column: $table.guid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioUrl => $composableBuilder(
    column: $table.audioUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mimeType => $composableBuilder(
    column: $table.mimeType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get link => $composableBuilder(
    column: $table.link,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapters => $composableBuilder(
    column: $table.chapters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fetchedChapters => $composableBuilder(
    column: $table.fetchedChapters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feedOrder => $composableBuilder(
    column: $table.feedOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get firstSeenAt => $composableBuilder(
    column: $table.firstSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get removedAt => $composableBuilder(
    column: $table.removedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EpisodesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EpisodesTable> {
  $$EpisodesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<String> get guid =>
      $composableBuilder(column: $table.guid, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get audioUrl =>
      $composableBuilder(column: $table.audioUrl, builder: (column) => column);

  GeneratedColumn<String> get mimeType =>
      $composableBuilder(column: $table.mimeType, builder: (column) => column);

  GeneratedColumn<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get link =>
      $composableBuilder(column: $table.link, builder: (column) => column);

  GeneratedColumn<String> get chapters =>
      $composableBuilder(column: $table.chapters, builder: (column) => column);

  GeneratedColumn<String> get chaptersUrl => $composableBuilder(
    column: $table.chaptersUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fetchedChapters => $composableBuilder(
    column: $table.fetchedChapters,
    builder: (column) => column,
  );

  GeneratedColumn<int> get feedOrder =>
      $composableBuilder(column: $table.feedOrder, builder: (column) => column);

  GeneratedColumn<DateTime> get firstSeenAt => $composableBuilder(
    column: $table.firstSeenAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get removedAt =>
      $composableBuilder(column: $table.removedAt, builder: (column) => column);
}

class $$EpisodesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EpisodesTable,
          EpisodeRow,
          $$EpisodesTableFilterComposer,
          $$EpisodesTableOrderingComposer,
          $$EpisodesTableAnnotationComposer,
          $$EpisodesTableCreateCompanionBuilder,
          $$EpisodesTableUpdateCompanionBuilder,
          (
            EpisodeRow,
            BaseReferences<_$AppDatabase, $EpisodesTable, EpisodeRow>,
          ),
          EpisodeRow,
          PrefetchHooks Function()
        > {
  $$EpisodesTableTableManager(_$AppDatabase db, $EpisodesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EpisodesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EpisodesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EpisodesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> episodeKey = const Value.absent(),
                Value<String> feedUrl = const Value.absent(),
                Value<String> guid = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> audioUrl = const Value.absent(),
                Value<String?> mimeType = const Value.absent(),
                Value<int?> sizeInBytes = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> link = const Value.absent(),
                Value<String?> chapters = const Value.absent(),
                Value<String?> chaptersUrl = const Value.absent(),
                Value<String?> fetchedChapters = const Value.absent(),
                Value<int> feedOrder = const Value.absent(),
                Value<DateTime> firstSeenAt = const Value.absent(),
                Value<DateTime?> removedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EpisodesCompanion(
                episodeKey: episodeKey,
                feedUrl: feedUrl,
                guid: guid,
                title: title,
                audioUrl: audioUrl,
                mimeType: mimeType,
                sizeInBytes: sizeInBytes,
                description: description,
                publishedAt: publishedAt,
                durationMs: durationMs,
                imageUrl: imageUrl,
                link: link,
                chapters: chapters,
                chaptersUrl: chaptersUrl,
                fetchedChapters: fetchedChapters,
                feedOrder: feedOrder,
                firstSeenAt: firstSeenAt,
                removedAt: removedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String episodeKey,
                required String feedUrl,
                required String guid,
                required String title,
                required String audioUrl,
                Value<String?> mimeType = const Value.absent(),
                Value<int?> sizeInBytes = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<DateTime?> publishedAt = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> link = const Value.absent(),
                Value<String?> chapters = const Value.absent(),
                Value<String?> chaptersUrl = const Value.absent(),
                Value<String?> fetchedChapters = const Value.absent(),
                required int feedOrder,
                required DateTime firstSeenAt,
                Value<DateTime?> removedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EpisodesCompanion.insert(
                episodeKey: episodeKey,
                feedUrl: feedUrl,
                guid: guid,
                title: title,
                audioUrl: audioUrl,
                mimeType: mimeType,
                sizeInBytes: sizeInBytes,
                description: description,
                publishedAt: publishedAt,
                durationMs: durationMs,
                imageUrl: imageUrl,
                link: link,
                chapters: chapters,
                chaptersUrl: chaptersUrl,
                fetchedChapters: fetchedChapters,
                feedOrder: feedOrder,
                firstSeenAt: firstSeenAt,
                removedAt: removedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EpisodesTable, EpisodeRow>(table),
                  BaseReferences<_$AppDatabase, $EpisodesTable, EpisodeRow>(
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

typedef $$EpisodesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EpisodesTable,
      EpisodeRow,
      $$EpisodesTableFilterComposer,
      $$EpisodesTableOrderingComposer,
      $$EpisodesTableAnnotationComposer,
      $$EpisodesTableCreateCompanionBuilder,
      $$EpisodesTableUpdateCompanionBuilder,
      (EpisodeRow, BaseReferences<_$AppDatabase, $EpisodesTable, EpisodeRow>),
      EpisodeRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadsTableCreateCompanionBuilder = DownloadsCompanion Function({
  required String episodeKey,
  required String filePath,
  required DownloadStatus status,
  Value<int> receivedBytes,
  Value<int?> totalBytes,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$DownloadsTableUpdateCompanionBuilder = DownloadsCompanion Function({
  Value<String> episodeKey,
  Value<String> filePath,
  Value<DownloadStatus> status,
  Value<int> receivedBytes,
  Value<int?> totalBytes,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$DownloadsTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DownloadStatus, DownloadStatus, int>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadsTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadsTable> {
  $$DownloadsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DownloadStatus, int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get receivedBytes => $composableBuilder(
    column: $table.receivedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalBytes => $composableBuilder(
    column: $table.totalBytes,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DownloadsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadsTable,
          DownloadRow,
          $$DownloadsTableFilterComposer,
          $$DownloadsTableOrderingComposer,
          $$DownloadsTableAnnotationComposer,
          $$DownloadsTableCreateCompanionBuilder,
          $$DownloadsTableUpdateCompanionBuilder,
          (
            DownloadRow,
            BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>,
          ),
          DownloadRow,
          PrefetchHooks Function()
        > {
  $$DownloadsTableTableManager(_$AppDatabase db, $DownloadsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> episodeKey = const Value.absent(),
                Value<String> filePath = const Value.absent(),
                Value<DownloadStatus> status = const Value.absent(),
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DownloadsCompanion(
                episodeKey: episodeKey,
                filePath: filePath,
                status: status,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String episodeKey,
                required String filePath,
                required DownloadStatus status,
                Value<int> receivedBytes = const Value.absent(),
                Value<int?> totalBytes = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => DownloadsCompanion.insert(
                episodeKey: episodeKey,
                filePath: filePath,
                status: status,
                receivedBytes: receivedBytes,
                totalBytes: totalBytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DownloadsTable, DownloadRow>(table),
                  BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>(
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

typedef $$DownloadsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadsTable,
      DownloadRow,
      $$DownloadsTableFilterComposer,
      $$DownloadsTableOrderingComposer,
      $$DownloadsTableAnnotationComposer,
      $$DownloadsTableCreateCompanionBuilder,
      $$DownloadsTableUpdateCompanionBuilder,
      (
        DownloadRow,
        BaseReferences<_$AppDatabase, $DownloadsTable, DownloadRow>,
      ),
      DownloadRow,
      PrefetchHooks Function()
    >;
typedef $$QueueItemsTableCreateCompanionBuilder = QueueItemsCompanion Function({
  Value<int> id,
  required int position,
  required String episodeKey,
});
typedef $$QueueItemsTableUpdateCompanionBuilder = QueueItemsCompanion Function({
  Value<int> id,
  Value<int> position,
  Value<String> episodeKey,
});

class $$QueueItemsTableFilterComposer
    extends Composer<_$AppDatabase, $QueueItemsTable> {
  $$QueueItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QueueItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $QueueItemsTable> {
  $$QueueItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QueueItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $QueueItemsTable> {
  $$QueueItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );
}

class $$QueueItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QueueItemsTable,
          QueueRow,
          $$QueueItemsTableFilterComposer,
          $$QueueItemsTableOrderingComposer,
          $$QueueItemsTableAnnotationComposer,
          $$QueueItemsTableCreateCompanionBuilder,
          $$QueueItemsTableUpdateCompanionBuilder,
          (QueueRow, BaseReferences<_$AppDatabase, $QueueItemsTable, QueueRow>),
          QueueRow,
          PrefetchHooks Function()
        > {
  $$QueueItemsTableTableManager(_$AppDatabase db, $QueueItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QueueItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QueueItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QueueItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> episodeKey = const Value.absent(),
              }) => QueueItemsCompanion(
                id: id,
                position: position,
                episodeKey: episodeKey,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int position,
                required String episodeKey,
              }) => QueueItemsCompanion.insert(
                id: id,
                position: position,
                episodeKey: episodeKey,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QueueItemsTable, QueueRow>(table),
                  BaseReferences<_$AppDatabase, $QueueItemsTable, QueueRow>(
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

typedef $$QueueItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QueueItemsTable,
      QueueRow,
      $$QueueItemsTableFilterComposer,
      $$QueueItemsTableOrderingComposer,
      $$QueueItemsTableAnnotationComposer,
      $$QueueItemsTableCreateCompanionBuilder,
      $$QueueItemsTableUpdateCompanionBuilder,
      (QueueRow, BaseReferences<_$AppDatabase, $QueueItemsTable, QueueRow>),
      QueueRow,
      PrefetchHooks Function()
    >;
typedef $$CurrentEpisodeTableCreateCompanionBuilder =
    CurrentEpisodeCompanion Function({
      Value<int> id,
      required String episodeKey,
    });
typedef $$CurrentEpisodeTableUpdateCompanionBuilder =
    CurrentEpisodeCompanion Function({Value<int> id, Value<String> episodeKey});

class $$CurrentEpisodeTableFilterComposer
    extends Composer<_$AppDatabase, $CurrentEpisodeTable> {
  $$CurrentEpisodeTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CurrentEpisodeTableOrderingComposer
    extends Composer<_$AppDatabase, $CurrentEpisodeTable> {
  $$CurrentEpisodeTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CurrentEpisodeTableAnnotationComposer
    extends Composer<_$AppDatabase, $CurrentEpisodeTable> {
  $$CurrentEpisodeTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );
}

class $$CurrentEpisodeTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CurrentEpisodeTable,
          CurrentEpisodeRow,
          $$CurrentEpisodeTableFilterComposer,
          $$CurrentEpisodeTableOrderingComposer,
          $$CurrentEpisodeTableAnnotationComposer,
          $$CurrentEpisodeTableCreateCompanionBuilder,
          $$CurrentEpisodeTableUpdateCompanionBuilder,
          (
            CurrentEpisodeRow,
            BaseReferences<
              _$AppDatabase,
              $CurrentEpisodeTable,
              CurrentEpisodeRow
            >,
          ),
          CurrentEpisodeRow,
          PrefetchHooks Function()
        > {
  $$CurrentEpisodeTableTableManager(
    _$AppDatabase db,
    $CurrentEpisodeTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CurrentEpisodeTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CurrentEpisodeTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CurrentEpisodeTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> episodeKey = const Value.absent(),
          }) => CurrentEpisodeCompanion(id: id, episodeKey: episodeKey),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String episodeKey,
          }) => CurrentEpisodeCompanion.insert(id: id, episodeKey: episodeKey),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CurrentEpisodeTable, CurrentEpisodeRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CurrentEpisodeTable,
                    CurrentEpisodeRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CurrentEpisodeTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CurrentEpisodeTable,
      CurrentEpisodeRow,
      $$CurrentEpisodeTableFilterComposer,
      $$CurrentEpisodeTableOrderingComposer,
      $$CurrentEpisodeTableAnnotationComposer,
      $$CurrentEpisodeTableCreateCompanionBuilder,
      $$CurrentEpisodeTableUpdateCompanionBuilder,
      (
        CurrentEpisodeRow,
        BaseReferences<_$AppDatabase, $CurrentEpisodeTable, CurrentEpisodeRow>,
      ),
      CurrentEpisodeRow,
      PrefetchHooks Function()
    >;
typedef $$EpisodeProgressEntriesTableCreateCompanionBuilder =
    EpisodeProgressEntriesCompanion Function({
      required String episodeKey,
      required int positionMs,
      Value<int?> durationMs,
      Value<bool> finished,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $$EpisodeProgressEntriesTableUpdateCompanionBuilder =
    EpisodeProgressEntriesCompanion Function({
      Value<String> episodeKey,
      Value<int> positionMs,
      Value<int?> durationMs,
      Value<bool> finished,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

class $$EpisodeProgressEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $EpisodeProgressEntriesTable> {
  $$EpisodeProgressEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EpisodeProgressEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $EpisodeProgressEntriesTable> {
  $$EpisodeProgressEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get finished => $composableBuilder(
    column: $table.finished,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EpisodeProgressEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EpisodeProgressEntriesTable> {
  $$EpisodeProgressEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get positionMs => $composableBuilder(
    column: $table.positionMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get finished =>
      $composableBuilder(column: $table.finished, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $$EpisodeProgressEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EpisodeProgressEntriesTable,
          EpisodeProgressRow,
          $$EpisodeProgressEntriesTableFilterComposer,
          $$EpisodeProgressEntriesTableOrderingComposer,
          $$EpisodeProgressEntriesTableAnnotationComposer,
          $$EpisodeProgressEntriesTableCreateCompanionBuilder,
          $$EpisodeProgressEntriesTableUpdateCompanionBuilder,
          (
            EpisodeProgressRow,
            BaseReferences<
              _$AppDatabase,
              $EpisodeProgressEntriesTable,
              EpisodeProgressRow
            >,
          ),
          EpisodeProgressRow,
          PrefetchHooks Function()
        > {
  $$EpisodeProgressEntriesTableTableManager(
    _$AppDatabase db,
    $EpisodeProgressEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EpisodeProgressEntriesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$EpisodeProgressEntriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$EpisodeProgressEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> episodeKey = const Value.absent(),
                Value<int> positionMs = const Value.absent(),
                Value<int?> durationMs = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EpisodeProgressEntriesCompanion(
                episodeKey: episodeKey,
                positionMs: positionMs,
                durationMs: durationMs,
                finished: finished,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String episodeKey,
                required int positionMs,
                Value<int?> durationMs = const Value.absent(),
                Value<bool> finished = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => EpisodeProgressEntriesCompanion.insert(
                episodeKey: episodeKey,
                positionMs: positionMs,
                durationMs: durationMs,
                finished: finished,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EpisodeProgressEntriesTable, EpisodeProgressRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $EpisodeProgressEntriesTable,
                    EpisodeProgressRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EpisodeProgressEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EpisodeProgressEntriesTable,
      EpisodeProgressRow,
      $$EpisodeProgressEntriesTableFilterComposer,
      $$EpisodeProgressEntriesTableOrderingComposer,
      $$EpisodeProgressEntriesTableAnnotationComposer,
      $$EpisodeProgressEntriesTableCreateCompanionBuilder,
      $$EpisodeProgressEntriesTableUpdateCompanionBuilder,
      (
        EpisodeProgressRow,
        BaseReferences<
          _$AppDatabase,
          $EpisodeProgressEntriesTable,
          EpisodeProgressRow
        >,
      ),
      EpisodeProgressRow,
      PrefetchHooks Function()
    >;
typedef $$AppleRatingCacheTableCreateCompanionBuilder =
    AppleRatingCacheCompanion Function({
      required String feedUrl,
      Value<int?> itunesId,
      Value<double?> average,
      Value<int?> count,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$AppleRatingCacheTableUpdateCompanionBuilder =
    AppleRatingCacheCompanion Function({
      Value<String> feedUrl,
      Value<int?> itunesId,
      Value<double?> average,
      Value<int?> count,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$AppleRatingCacheTableFilterComposer
    extends Composer<_$AppDatabase, $AppleRatingCacheTable> {
  $$AppleRatingCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get itunesId => $composableBuilder(
    column: $table.itunesId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get average => $composableBuilder(
    column: $table.average,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppleRatingCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $AppleRatingCacheTable> {
  $$AppleRatingCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get itunesId => $composableBuilder(
    column: $table.itunesId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get average => $composableBuilder(
    column: $table.average,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get count => $composableBuilder(
    column: $table.count,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppleRatingCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppleRatingCacheTable> {
  $$AppleRatingCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<int> get itunesId =>
      $composableBuilder(column: $table.itunesId, builder: (column) => column);

  GeneratedColumn<double> get average =>
      $composableBuilder(column: $table.average, builder: (column) => column);

  GeneratedColumn<int> get count =>
      $composableBuilder(column: $table.count, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$AppleRatingCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppleRatingCacheTable,
          AppleRatingRow,
          $$AppleRatingCacheTableFilterComposer,
          $$AppleRatingCacheTableOrderingComposer,
          $$AppleRatingCacheTableAnnotationComposer,
          $$AppleRatingCacheTableCreateCompanionBuilder,
          $$AppleRatingCacheTableUpdateCompanionBuilder,
          (
            AppleRatingRow,
            BaseReferences<
              _$AppDatabase,
              $AppleRatingCacheTable,
              AppleRatingRow
            >,
          ),
          AppleRatingRow,
          PrefetchHooks Function()
        > {
  $$AppleRatingCacheTableTableManager(
    _$AppDatabase db,
    $AppleRatingCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppleRatingCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppleRatingCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppleRatingCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> feedUrl = const Value.absent(),
                Value<int?> itunesId = const Value.absent(),
                Value<double?> average = const Value.absent(),
                Value<int?> count = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppleRatingCacheCompanion(
                feedUrl: feedUrl,
                itunesId: itunesId,
                average: average,
                count: count,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String feedUrl,
                Value<int?> itunesId = const Value.absent(),
                Value<double?> average = const Value.absent(),
                Value<int?> count = const Value.absent(),
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => AppleRatingCacheCompanion.insert(
                feedUrl: feedUrl,
                itunesId: itunesId,
                average: average,
                count: count,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppleRatingCacheTable, AppleRatingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $AppleRatingCacheTable,
                    AppleRatingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppleRatingCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppleRatingCacheTable,
      AppleRatingRow,
      $$AppleRatingCacheTableFilterComposer,
      $$AppleRatingCacheTableOrderingComposer,
      $$AppleRatingCacheTableAnnotationComposer,
      $$AppleRatingCacheTableCreateCompanionBuilder,
      $$AppleRatingCacheTableUpdateCompanionBuilder,
      (
        AppleRatingRow,
        BaseReferences<_$AppDatabase, $AppleRatingCacheTable, AppleRatingRow>,
      ),
      AppleRatingRow,
      PrefetchHooks Function()
    >;
typedef $$CoverColorsTableCreateCompanionBuilder =
    CoverColorsCompanion Function({
      required String artworkUrl,
      required int seed,
      Value<int> rowid,
    });
typedef $$CoverColorsTableUpdateCompanionBuilder =
    CoverColorsCompanion Function({
      Value<String> artworkUrl,
      Value<int> seed,
      Value<int> rowid,
    });

class $$CoverColorsTableFilterComposer
    extends Composer<_$AppDatabase, $CoverColorsTable> {
  $$CoverColorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CoverColorsTableOrderingComposer
    extends Composer<_$AppDatabase, $CoverColorsTable> {
  $$CoverColorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get seed => $composableBuilder(
    column: $table.seed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CoverColorsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CoverColorsTable> {
  $$CoverColorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => column,
  );

  GeneratedColumn<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => column);
}

class $$CoverColorsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CoverColorsTable,
          CoverColorRow,
          $$CoverColorsTableFilterComposer,
          $$CoverColorsTableOrderingComposer,
          $$CoverColorsTableAnnotationComposer,
          $$CoverColorsTableCreateCompanionBuilder,
          $$CoverColorsTableUpdateCompanionBuilder,
          (
            CoverColorRow,
            BaseReferences<_$AppDatabase, $CoverColorsTable, CoverColorRow>,
          ),
          CoverColorRow,
          PrefetchHooks Function()
        > {
  $$CoverColorsTableTableManager(_$AppDatabase db, $CoverColorsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CoverColorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CoverColorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CoverColorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> artworkUrl = const Value.absent(),
                Value<int> seed = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CoverColorsCompanion(
                artworkUrl: artworkUrl,
                seed: seed,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String artworkUrl,
                required int seed,
                Value<int> rowid = const Value.absent(),
              }) => CoverColorsCompanion.insert(
                artworkUrl: artworkUrl,
                seed: seed,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CoverColorsTable, CoverColorRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CoverColorsTable,
                    CoverColorRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CoverColorsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CoverColorsTable,
      CoverColorRow,
      $$CoverColorsTableFilterComposer,
      $$CoverColorsTableOrderingComposer,
      $$CoverColorsTableAnnotationComposer,
      $$CoverColorsTableCreateCompanionBuilder,
      $$CoverColorsTableUpdateCompanionBuilder,
      (
        CoverColorRow,
        BaseReferences<_$AppDatabase, $CoverColorsTable, CoverColorRow>,
      ),
      CoverColorRow,
      PrefetchHooks Function()
    >;
typedef $$TrendingPodcastsTableCreateCompanionBuilder =
    TrendingPodcastsCompanion Function({
      Value<int> position,
      required String podcastJson,
      required DateTime fetchedAt,
    });
typedef $$TrendingPodcastsTableUpdateCompanionBuilder =
    TrendingPodcastsCompanion Function({
      Value<int> position,
      Value<String> podcastJson,
      Value<DateTime> fetchedAt,
    });

class $$TrendingPodcastsTableFilterComposer
    extends Composer<_$AppDatabase, $TrendingPodcastsTable> {
  $$TrendingPodcastsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get podcastJson => $composableBuilder(
    column: $table.podcastJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TrendingPodcastsTableOrderingComposer
    extends Composer<_$AppDatabase, $TrendingPodcastsTable> {
  $$TrendingPodcastsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get podcastJson => $composableBuilder(
    column: $table.podcastJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TrendingPodcastsTableAnnotationComposer
    extends Composer<_$AppDatabase, $TrendingPodcastsTable> {
  $$TrendingPodcastsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get podcastJson => $composableBuilder(
    column: $table.podcastJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$TrendingPodcastsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TrendingPodcastsTable,
          TrendingRow,
          $$TrendingPodcastsTableFilterComposer,
          $$TrendingPodcastsTableOrderingComposer,
          $$TrendingPodcastsTableAnnotationComposer,
          $$TrendingPodcastsTableCreateCompanionBuilder,
          $$TrendingPodcastsTableUpdateCompanionBuilder,
          (
            TrendingRow,
            BaseReferences<_$AppDatabase, $TrendingPodcastsTable, TrendingRow>,
          ),
          TrendingRow,
          PrefetchHooks Function()
        > {
  $$TrendingPodcastsTableTableManager(
    _$AppDatabase db,
    $TrendingPodcastsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TrendingPodcastsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TrendingPodcastsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TrendingPodcastsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                Value<String> podcastJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
              }) => TrendingPodcastsCompanion(
                position: position,
                podcastJson: podcastJson,
                fetchedAt: fetchedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                required String podcastJson,
                required DateTime fetchedAt,
              }) => TrendingPodcastsCompanion.insert(
                position: position,
                podcastJson: podcastJson,
                fetchedAt: fetchedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TrendingPodcastsTable, TrendingRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $TrendingPodcastsTable,
                    TrendingRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TrendingPodcastsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TrendingPodcastsTable,
      TrendingRow,
      $$TrendingPodcastsTableFilterComposer,
      $$TrendingPodcastsTableOrderingComposer,
      $$TrendingPodcastsTableAnnotationComposer,
      $$TrendingPodcastsTableCreateCompanionBuilder,
      $$TrendingPodcastsTableUpdateCompanionBuilder,
      (
        TrendingRow,
        BaseReferences<_$AppDatabase, $TrendingPodcastsTable, TrendingRow>,
      ),
      TrendingRow,
      PrefetchHooks Function()
    >;
typedef $$LocalFilesTableCreateCompanionBuilder = LocalFilesCompanion Function({
  required String episodeKey,
  required String feedUrl,
  required int sizeInBytes,
  required int modifiedMs,
  Value<String?> artist,
  Value<int> rowid,
});
typedef $$LocalFilesTableUpdateCompanionBuilder = LocalFilesCompanion Function({
  Value<String> episodeKey,
  Value<String> feedUrl,
  Value<int> sizeInBytes,
  Value<int> modifiedMs,
  Value<String?> artist,
  Value<int> rowid,
});

class $$LocalFilesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalFilesTable> {
  $$LocalFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get modifiedMs => $composableBuilder(
    column: $table.modifiedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalFilesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalFilesTable> {
  $$LocalFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get modifiedMs => $composableBuilder(
    column: $table.modifiedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artist => $composableBuilder(
    column: $table.artist,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalFilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalFilesTable> {
  $$LocalFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get episodeKey => $composableBuilder(
    column: $table.episodeKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<int> get sizeInBytes => $composableBuilder(
    column: $table.sizeInBytes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get modifiedMs => $composableBuilder(
    column: $table.modifiedMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get artist =>
      $composableBuilder(column: $table.artist, builder: (column) => column);
}

class $$LocalFilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalFilesTable,
          LocalFileRow,
          $$LocalFilesTableFilterComposer,
          $$LocalFilesTableOrderingComposer,
          $$LocalFilesTableAnnotationComposer,
          $$LocalFilesTableCreateCompanionBuilder,
          $$LocalFilesTableUpdateCompanionBuilder,
          (
            LocalFileRow,
            BaseReferences<_$AppDatabase, $LocalFilesTable, LocalFileRow>,
          ),
          LocalFileRow,
          PrefetchHooks Function()
        > {
  $$LocalFilesTableTableManager(_$AppDatabase db, $LocalFilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> episodeKey = const Value.absent(),
                Value<String> feedUrl = const Value.absent(),
                Value<int> sizeInBytes = const Value.absent(),
                Value<int> modifiedMs = const Value.absent(),
                Value<String?> artist = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalFilesCompanion(
                episodeKey: episodeKey,
                feedUrl: feedUrl,
                sizeInBytes: sizeInBytes,
                modifiedMs: modifiedMs,
                artist: artist,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String episodeKey,
                required String feedUrl,
                required int sizeInBytes,
                required int modifiedMs,
                Value<String?> artist = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalFilesCompanion.insert(
                episodeKey: episodeKey,
                feedUrl: feedUrl,
                sizeInBytes: sizeInBytes,
                modifiedMs: modifiedMs,
                artist: artist,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalFilesTable, LocalFileRow>(table),
                  BaseReferences<_$AppDatabase, $LocalFilesTable, LocalFileRow>(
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

typedef $$LocalFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalFilesTable,
      LocalFileRow,
      $$LocalFilesTableFilterComposer,
      $$LocalFilesTableOrderingComposer,
      $$LocalFilesTableAnnotationComposer,
      $$LocalFilesTableCreateCompanionBuilder,
      $$LocalFilesTableUpdateCompanionBuilder,
      (
        LocalFileRow,
        BaseReferences<_$AppDatabase, $LocalFilesTable, LocalFileRow>,
      ),
      LocalFileRow,
      PrefetchHooks Function()
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  required String name,
  required int position,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<int> position,
});

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (
            CategoryRow,
            BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
          ),
          CategoryRow,
          PrefetchHooks Function()
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> position = const Value.absent(),
          }) => CategoriesCompanion(id: id, name: name, position: position),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int position,
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                position: position,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>(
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

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (
        CategoryRow,
        BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow>,
      ),
      CategoryRow,
      PrefetchHooks Function()
    >;
typedef $$LibraryOrderTableCreateCompanionBuilder =
    LibraryOrderCompanion Function({
      required String feedUrl,
      required int position,
      Value<int?> categoryId,
      Value<int> rowid,
    });
typedef $$LibraryOrderTableUpdateCompanionBuilder =
    LibraryOrderCompanion Function({
      Value<String> feedUrl,
      Value<int> position,
      Value<int?> categoryId,
      Value<int> rowid,
    });

class $$LibraryOrderTableFilterComposer
    extends Composer<_$AppDatabase, $LibraryOrderTable> {
  $$LibraryOrderTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LibraryOrderTableOrderingComposer
    extends Composer<_$AppDatabase, $LibraryOrderTable> {
  $$LibraryOrderTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LibraryOrderTableAnnotationComposer
    extends Composer<_$AppDatabase, $LibraryOrderTable> {
  $$LibraryOrderTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );
}

class $$LibraryOrderTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LibraryOrderTable,
          LibraryOrderRow,
          $$LibraryOrderTableFilterComposer,
          $$LibraryOrderTableOrderingComposer,
          $$LibraryOrderTableAnnotationComposer,
          $$LibraryOrderTableCreateCompanionBuilder,
          $$LibraryOrderTableUpdateCompanionBuilder,
          (
            LibraryOrderRow,
            BaseReferences<_$AppDatabase, $LibraryOrderTable, LibraryOrderRow>,
          ),
          LibraryOrderRow,
          PrefetchHooks Function()
        > {
  $$LibraryOrderTableTableManager(_$AppDatabase db, $LibraryOrderTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LibraryOrderTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LibraryOrderTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LibraryOrderTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> feedUrl = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryOrderCompanion(
                feedUrl: feedUrl,
                position: position,
                categoryId: categoryId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String feedUrl,
                required int position,
                Value<int?> categoryId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LibraryOrderCompanion.insert(
                feedUrl: feedUrl,
                position: position,
                categoryId: categoryId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LibraryOrderTable, LibraryOrderRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LibraryOrderTable,
                    LibraryOrderRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LibraryOrderTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LibraryOrderTable,
      LibraryOrderRow,
      $$LibraryOrderTableFilterComposer,
      $$LibraryOrderTableOrderingComposer,
      $$LibraryOrderTableAnnotationComposer,
      $$LibraryOrderTableCreateCompanionBuilder,
      $$LibraryOrderTableUpdateCompanionBuilder,
      (
        LibraryOrderRow,
        BaseReferences<_$AppDatabase, $LibraryOrderTable, LibraryOrderRow>,
      ),
      LibraryOrderRow,
      PrefetchHooks Function()
    >;
typedef $$FolderLinksTableCreateCompanionBuilder =
    FolderLinksCompanion Function({
      required String folderUrl,
      required String feedUrl,
      Value<int> rowid,
    });
typedef $$FolderLinksTableUpdateCompanionBuilder =
    FolderLinksCompanion Function({
      Value<String> folderUrl,
      Value<String> feedUrl,
      Value<int> rowid,
    });

class $$FolderLinksTableFilterComposer
    extends Composer<_$AppDatabase, $FolderLinksTable> {
  $$FolderLinksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get folderUrl => $composableBuilder(
    column: $table.folderUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FolderLinksTableOrderingComposer
    extends Composer<_$AppDatabase, $FolderLinksTable> {
  $$FolderLinksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get folderUrl => $composableBuilder(
    column: $table.folderUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedUrl => $composableBuilder(
    column: $table.feedUrl,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FolderLinksTableAnnotationComposer
    extends Composer<_$AppDatabase, $FolderLinksTable> {
  $$FolderLinksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get folderUrl =>
      $composableBuilder(column: $table.folderUrl, builder: (column) => column);

  GeneratedColumn<String> get feedUrl =>
      $composableBuilder(column: $table.feedUrl, builder: (column) => column);
}

class $$FolderLinksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $FolderLinksTable,
          FolderLinkRow,
          $$FolderLinksTableFilterComposer,
          $$FolderLinksTableOrderingComposer,
          $$FolderLinksTableAnnotationComposer,
          $$FolderLinksTableCreateCompanionBuilder,
          $$FolderLinksTableUpdateCompanionBuilder,
          (
            FolderLinkRow,
            BaseReferences<_$AppDatabase, $FolderLinksTable, FolderLinkRow>,
          ),
          FolderLinkRow,
          PrefetchHooks Function()
        > {
  $$FolderLinksTableTableManager(_$AppDatabase db, $FolderLinksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FolderLinksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FolderLinksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FolderLinksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> folderUrl = const Value.absent(),
                Value<String> feedUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FolderLinksCompanion(
                folderUrl: folderUrl,
                feedUrl: feedUrl,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String folderUrl,
                required String feedUrl,
                Value<int> rowid = const Value.absent(),
              }) => FolderLinksCompanion.insert(
                folderUrl: folderUrl,
                feedUrl: feedUrl,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FolderLinksTable, FolderLinkRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $FolderLinksTable,
                    FolderLinkRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FolderLinksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $FolderLinksTable,
      FolderLinkRow,
      $$FolderLinksTableFilterComposer,
      $$FolderLinksTableOrderingComposer,
      $$FolderLinksTableAnnotationComposer,
      $$FolderLinksTableCreateCompanionBuilder,
      $$FolderLinksTableUpdateCompanionBuilder,
      (
        FolderLinkRow,
        BaseReferences<_$AppDatabase, $FolderLinksTable, FolderLinkRow>,
      ),
      FolderLinkRow,
      PrefetchHooks Function()
    >;
typedef $$DownloadedFilesTableCreateCompanionBuilder =
    DownloadedFilesCompanion Function({required String path, Value<int> rowid});
typedef $$DownloadedFilesTableUpdateCompanionBuilder =
    DownloadedFilesCompanion Function({Value<String> path, Value<int> rowid});

class $$DownloadedFilesTableFilterComposer
    extends Composer<_$AppDatabase, $DownloadedFilesTable> {
  $$DownloadedFilesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DownloadedFilesTableOrderingComposer
    extends Composer<_$AppDatabase, $DownloadedFilesTable> {
  $$DownloadedFilesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DownloadedFilesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DownloadedFilesTable> {
  $$DownloadedFilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);
}

class $$DownloadedFilesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DownloadedFilesTable,
          DownloadedFileRow,
          $$DownloadedFilesTableFilterComposer,
          $$DownloadedFilesTableOrderingComposer,
          $$DownloadedFilesTableAnnotationComposer,
          $$DownloadedFilesTableCreateCompanionBuilder,
          $$DownloadedFilesTableUpdateCompanionBuilder,
          (
            DownloadedFileRow,
            BaseReferences<
              _$AppDatabase,
              $DownloadedFilesTable,
              DownloadedFileRow
            >,
          ),
          DownloadedFileRow,
          PrefetchHooks Function()
        > {
  $$DownloadedFilesTableTableManager(
    _$AppDatabase db,
    $DownloadedFilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DownloadedFilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DownloadedFilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DownloadedFilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> path = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => DownloadedFilesCompanion(path: path, rowid: rowid),
          createCompanionCallback: ({
            required String path,
            Value<int> rowid = const Value.absent(),
          }) => DownloadedFilesCompanion.insert(path: path, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DownloadedFilesTable, DownloadedFileRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DownloadedFilesTable,
                    DownloadedFileRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DownloadedFilesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DownloadedFilesTable,
      DownloadedFileRow,
      $$DownloadedFilesTableFilterComposer,
      $$DownloadedFilesTableOrderingComposer,
      $$DownloadedFilesTableAnnotationComposer,
      $$DownloadedFilesTableCreateCompanionBuilder,
      $$DownloadedFilesTableUpdateCompanionBuilder,
      (
        DownloadedFileRow,
        BaseReferences<_$AppDatabase, $DownloadedFilesTable, DownloadedFileRow>,
      ),
      DownloadedFileRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
  $$PodcastsTableTableManager get podcasts =>
      $$PodcastsTableTableManager(_db, _db.podcasts);
  $$EpisodesTableTableManager get episodes =>
      $$EpisodesTableTableManager(_db, _db.episodes);
  $$DownloadsTableTableManager get downloads =>
      $$DownloadsTableTableManager(_db, _db.downloads);
  $$QueueItemsTableTableManager get queueItems =>
      $$QueueItemsTableTableManager(_db, _db.queueItems);
  $$CurrentEpisodeTableTableManager get currentEpisode =>
      $$CurrentEpisodeTableTableManager(_db, _db.currentEpisode);
  $$EpisodeProgressEntriesTableTableManager get episodeProgressEntries =>
      $$EpisodeProgressEntriesTableTableManager(
        _db,
        _db.episodeProgressEntries,
      );
  $$AppleRatingCacheTableTableManager get appleRatingCache =>
      $$AppleRatingCacheTableTableManager(_db, _db.appleRatingCache);
  $$CoverColorsTableTableManager get coverColors =>
      $$CoverColorsTableTableManager(_db, _db.coverColors);
  $$TrendingPodcastsTableTableManager get trendingPodcasts =>
      $$TrendingPodcastsTableTableManager(_db, _db.trendingPodcasts);
  $$LocalFilesTableTableManager get localFiles =>
      $$LocalFilesTableTableManager(_db, _db.localFiles);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$LibraryOrderTableTableManager get libraryOrder =>
      $$LibraryOrderTableTableManager(_db, _db.libraryOrder);
  $$FolderLinksTableTableManager get folderLinks =>
      $$FolderLinksTableTableManager(_db, _db.folderLinks);
  $$DownloadedFilesTableTableManager get downloadedFiles =>
      $$DownloadedFilesTableTableManager(_db, _db.downloadedFiles);
}
