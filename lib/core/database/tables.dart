import 'package:drift/drift.dart';

/// Cached manga metadata (provider-agnostic).
class MangaCache extends Table {
  TextColumn get id => text()();
  TextColumn get source => text().withDefault(const Constant('mangadex'))();
  TextColumn get title => text()();
  TextColumn get altTitlesJson => text().withDefault(const Constant('[]'))();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get status => text().withDefault(const Constant('unknown'))();
  IntColumn get year => integer().nullable()();
  TextColumn get contentRating => text().withDefault(const Constant('safe'))();
  TextColumn get demographic => text().nullable()();
  TextColumn get coverFile => text().nullable()();
  TextColumn get authorsJson => text().withDefault(const Constant('[]'))();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Cached chapter feed entries with scanlation group attribution & external URL support.
class ChaptersCache extends Table {
  TextColumn get id => text()();
  TextColumn get mangaId => text()();
  TextColumn get volume => text().nullable()();
  TextColumn get chapterNumber => text().nullable()();
  TextColumn get title => text().nullable()();
  TextColumn get language => text()();
  TextColumn get scanlationGroup => text().nullable()();
  TextColumn get scanlationGroupId => text().nullable()();
  TextColumn get externalUrl => text().nullable()();
  DateTimeColumn get publishAt => dateTime().nullable()();
  IntColumn get pagesCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// User's local library & favorites (no accounts/backend).
class LibraryEntries extends Table {
  TextColumn get mangaId => text()();
  TextColumn get status => text().withDefault(const Constant('reading'))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get lastReadAt => dateTime().nullable()();
  TextColumn get lastChapterId => text().nullable()();
  IntColumn get unreadCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {mangaId};
}

/// Per-chapter reading progress supporting both vertical scroll and paginated modes.
class ReadingProgress extends Table {
  TextColumn get chapterId => text()();
  TextColumn get mangaId => text()();
  IntColumn get pageIndex => integer().withDefault(const Constant(0))();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  RealColumn get scrollOffset => real().withDefault(const Constant(0.0))();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {chapterId};
}

/// Chronological reading history log.
class ReadingHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mangaId => text()();
  TextColumn get chapterId => text()();
  IntColumn get pageIndex => integer().withDefault(const Constant(0))();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  DateTimeColumn get readAt => dateTime()();
}

/// Per-manga reader overrides (vertical/paginated, RTL/LTR, data/data-saver).
class MangaReaderPrefs extends Table {
  TextColumn get mangaId => text()();
  TextColumn get readerMode => text().withDefault(const Constant('vertical'))();
  TextColumn get direction => text().withDefault(const Constant('rtl'))();
  TextColumn get quality => text().withDefault(const Constant('data'))();

  @override
  Set<Column<Object>> get primaryKey => {mangaId};
}

/// Offline chapter download queue & status metadata.
class CachedChapters extends Table {
  TextColumn get chapterId => text()();
  TextColumn get mangaId => text()();
  TextColumn get quality => text().withDefault(const Constant('data'))();
  TextColumn get status => text().withDefault(const Constant('queued'))();
  IntColumn get downloadedPages => integer().withDefault(const Constant(0))();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  IntColumn get bytesSize => integer().withDefault(const Constant(0))();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {chapterId};
}

/// Individual offline-cached chapter pages stored in app-private storage.
class CachedPages extends Table {
  TextColumn get chapterId => text()();
  IntColumn get pageIndex => integer()();
  TextColumn get fileName => text()();
  TextColumn get localPath => text()();
  IntColumn get bytesSize => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {chapterId, pageIndex};
}

/// Local Explore search history.
class SearchHistory extends Table {
  TextColumn get query => text()();
  DateTimeColumn get searchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {query};
}

/// Key-value JSON settings store.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
