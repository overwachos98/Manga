# Viñeta — Project State

- **Last updated:** 2026-12-27
- **Current phase:** Phase 4 — Reader, Library, Favorites, History, Progress & Settings
- **Phase status:** Completed — **waiting for user approval before Phase 5**
- **Next phase:** Phase 5 — Live Discovery UI Binding (Home, Explore, Manga Details) & Offline Download Queue

## Environment & Repository Status
- **Local workspace:** `/home/antigravity/overwachos98/Manga`
- **GitHub remote:** `https://github.com/overwachos98/Manga.git` (`origin`, branch `main`)
- **Repository visibility:** `PUBLIC` (`isPrivate: false`). Recommended to switch to private on GitHub if desired.
- **Flutter SDK:** `3.50.0` (stable) | **Dart SDK:** `3.14.0`
- **Android config:** `applicationId = "app.vineta.reader"`, `minSdk = 24`, `INTERNET` permission, `label = "Viñeta"`, `allowBackup = "false"`.

## Completed Deliverables
### Phase 1
- [x] `PROJECT_PLAN.md`, `TECHNICAL_DECISIONS.md`, `PROJECT_STATE.md`

### Phase 2
- [x] Flutter Android scaffold, `es-419` l10n, Viñeta dark theme, Drift schema v1 (10 tables + indexes), GoRouter shell, Riverpod core providers, and minimalist dark UI scaffolds for all 12 features.

### Phase 3
- [x] Extended domain models & `MangaProvider`, TTL cache, `MangaDexMapper` (`es-la → es → en`), complete `MangaDexProvider` (search, filters, pagination clamp, popular/updated/new/recent feeds, details, stats, chapter feeds, At-Home resolver with `429` retry & `403` stop, health reporting), Riverpod catalog providers, mocked tests.

### Phase 4
- [x] Image cache & LRU manager (`lib/core/storage/image_cache_service.dart`): app-private `img_cache/` + `.nomedia`, offline local file shortcut, Dio media fetch with At-Home `X-Cache` health reporting, storage size calculation, LRU eviction, clear cache, `formatStorageBytes`.
- [x] Persistent settings (`lib/features/settings/settings_providers.dart`, `settings_screen.dart`): Drift-backed reader mode, RTL/LTR, `data`/`data-saver`, keep screen awake, volume keys, chapter languages (`es-la`/`es`/`en`), content ratings (`safe`/`suggestive`/`erotica`), Wi-Fi-only downloads, temp cache limit (`250 MB`–`2 GB`), live cache size & clear confirmation, About/Attribution preserved.
- [x] Reader engine (`lib/features/reader/reader_providers.dart`, `reader_page_view.dart`, `reader_screen.dart`): vertical continuous & paginated modes, RTL/LTR swipe/tap-zones/scrubber, immersive fullscreen chrome, pinch-to-zoom, volume-key paging, prefetch window (+2/-1), per-page loading/retry/server refresh, prev/next chapter navigation & end footer, debounced automatic progress save/restore + app lifecycle flush + history logging + per-manga prefs.
- [x] Library (`lib/features/library/library_screen.dart`): Reading (`Leyendo`), Plan to Read (`Pendiente`), Completed (`Completado`), On Hold (`En pausa`), Dropped (`Abandonado`) filters, search, sort (`Reciente`, `Título`, `No leídos`), status sheet, favorite toggle, remove, resume.
- [x] Favorites (`lib/features/favorites/favorites_view.dart`): dedicated Drift-backed favorites list with quick unfavorite, details navigation, resume shortcut.
- [x] History (`lib/features/history/history_screen.dart`) & Continue Reading (`lib/features/home/home_screen.dart`): date-grouped history (`Hoy`, `Ayer`, `Anteriores`), progress bars, resume, single delete, clear-all confirmation, live Continue Reading card on Home.
- [x] Cache management (`lib/features/downloads/downloads_screen.dart`): temp cache summary + clear button, offline chapter open & delete.
- [x] Dependencies: promoted already-locked `crypto: ^3.0.8` to direct dependency in `pubspec.yaml` (zero new downloads).
- [x] Verification: `flutter analyze` → **No issues found!**; `flutter test` → **16/16 passed**.
- [x] Release APK (`flutter build apk --release`, zero compilation errors):
  - **Path:** `/home/antigravity/overwachos98/Manga/build/app/outputs/flutter-apk/app-release.apk`
  - **Size:** `62,492,645` bytes (`62.5 MB` / `59.6 MiB`)
  - **Version:** `1.0.0+1` (`versionName=1.0.0`, `versionCode=1`, `applicationId=app.vineta.reader`, `minSdk=24`, `targetSdk=36`)
  - **Signing:** debug key (placeholder in `android/app/build.gradle.kts`)
  - **SHA-256:** `691cf16b5ce54d0a20e9eb4485b3c4a721d33ba01be3792f59850b410b3d0a1a`

## Planned Feature Checklist (12/12 preserved)
- [x] Home (`Inicio`) — live Continue Reading + MangaDex carousels (`recent`, `popular`, `new`) wired
- [x] Explore (`Explorar`) — live MangaDex search, filters (sort/status/rating/language/genres), pagination wired
- [x] Manga details (`Detalles`) — live MangaDex details, attribution, favorite toggle, and chapter feed wired
- [x] Vertical reader (`Lector vertical`)
- [x] Paginated reader (`Lector paginado`)
- [x] Reading direction (`RTL / LTR`)
- [x] Library (`Biblioteca`) — Reading, Plan to Read, Completed, On Hold, Dropped
- [x] Favorites (`Favoritos`)
- [x] History (`Historial`)
- [x] Reading progress (`Progreso`)
- [~] Offline cache (`Caché sin conexión`) — LRU temp cache + reader fallback + delete done; download queue next
- [x] Settings (`Ajustes`) & About/Attribution

## Review Findings & Plan (No Code Modified Yet)

### 1. Missing Spanish Chapters — Verified Root Causes
Empirical checks against live `api.mangadex.org` + code review confirmed **both** MangaDex data availability and implementation gaps (not a single cause):
1. **Unavailable/removed chapters on MangaDex (`isUnavailable: true`) — major external cause:**
   - *Solo Leveling* (`32d76d19-...`): `total=0` available in `es-la` and `es-la+es`, vs `total=618` with `includeUnavailable=1` (`100/100` sampled are `isUnavailable`).
   - *Sono Bisque Doll* (`aa6c76f7-...`): `1` available in `es-la`, `3` in `es-la+es`, vs `total=237` with `includeUnavailable=1` (`97/100` sampled are `isUnavailable`).
   - `getMangaFeed` omits `includeUnavailable`, so MangaDex hides removed chapters by default (while popular catalog results still list those titles).
2. **Default language filter (`es-la` only):** `ApiConstants.defaultChapterLanguages = ['es-la']` excludes Castilian `es` chapters that often fill gaps (e.g., *Sono Bisque Doll* goes from `1` → `3` available chapters with `es-la+es`).
3. **Pagination truncation bug in Details (our code):** `mangaFeedProvider` defaults to `limit=100` and `MangaDetailScreen` hardcodes `offset=0` with no paging. Verified on *Kage no Jitsuryokusha* (`77bee52c-...`): `total=170` available `es-la` chapters, but Details only returns `100` (`35`–`79.2`), silently hiding chapters `1`–`34`.
4. **Ordering & duplicate-group gaps (our code):**
   - `getMangaFeed` sorts `order[chapter]` before `order[volume]` and omits explicit `contentRating[]`.
   - `chapterSiblingsProvider` fetches `limit=500` without deduplicating multi-group uploads for the same chapter number (Next/Prev can land on a duplicate copy of the same chapter) and truncates feeds `> 500`.
5. **Minor mapper gaps:** `MangaDexMapper.mapChapter` defaults missing `translatedLanguage` to `'es-la'` and does not expose `isUnavailable`.

**Implemented (verified):**
1. Full pagination via `fetchAllMangaChapters` + `mangaAllChaptersProvider` (up to `total` / 10,000 cap, zero silent truncation) with chapter count in Details.
2. `es-la` + `es` support & priority, plus one-tap **"Incluir es"** prompt in `MangaDetailScreen` when `es-la` is active without `es`.
3. `deduplicateAndSortChapters` (available > non-external > `es-la → es → en` > has pages > newest; numeric sorting) + ascending/descending toggle.
4. `resolveChapterSiblings` wired into `chapterSiblingsProvider` (follows deduplicated numeric list, even from non-winning duplicate IDs, skipping unavailable chapters).
5. `ChapterSummary.isUnavailable` mapped in `MangaDexMapper` (with `'unknown'` language fallback) + `contentRating[]` / `includeUnavailable` passed in `getMangaFeed` + Details banner/toggle to view or hide unavailable chapters.
6. Verification: `flutter analyze` → **No issues found!**; `flutter test` → **19/19 passed** (added `test/chapter_fixes_test.dart`).

### 2. Multiple Sources — Architecture Review & Plan
Note: The existing abstraction (ADR-007) is named **`MangaProvider`** (not `MangaSource`) in `lib/data/providers/manga_provider.dart`. It is already mostly decoupled, with 4 concrete leaks to clean up before adding new sources:
1. **Hardcoded provider wiring:** `core_providers.dart` hardcodes `MangaDexProvider(client)` with no registry or `activeSourceId` setting.
2. **Domain model leak:** `MangaSummary.coverUrl()` and `RecentChapterUpdate.coverUrl()` hardcode `ApiConstants.mangaDexUploadsUrl`.
3. **Database keying:** `MangaCache` already has a `source` column (default `'mangadex'`), but `LibraryEntries`, `ChaptersCache`, `ReadingProgress`, `ReadingHistory`, `MangaReaderPrefs`, and `CachedChapters` key only on raw `mangaId`/`chapterId` (collision risk across sources).
4. **MangaDex-specific media pipeline:** `ImageCacheService` unconditionally calls `reportAtHomeResult(...)`, and `MangaDexHttpClient` owns MangaDex base URL/rate limits.

**Planned Multi-Source Design (minimal & backwards-compatible):**
1. **Source registry & capabilities:** Introduce `SourceDescriptor` (`id`, `name`, `supportsFilters`, `supportsRatings`, `baseUrl`, `isNsfwCapable`) and `SourceRegistry` (`Map<String, MangaProvider>`) in `lib/data/providers/`. Keep `MangaDexProvider` as default `'mangadex'`.
2. **Settings selector:** Add `SettingsKeys.activeSourceId` (default `'mangadex'`) to `AppSettingsState`/`AppSettingsController` and a **Fuente de catálogo** picker in `SettingsScreen` (Content section). Watching `activeSourceId` in `mangaProvider` switches Home/Explore automatically and invalidates catalog queries.
3. **Decouple cover URLs & media reporting:** Store provider-resolved `coverUrl` strings on `MangaSummary`/`RecentChapterUpdate` (keeping existing `coverUrl()` helper backwards-compatible for MangaDex). Guard MangaDex@Home reporting strictly to MangaDex At-Home URLs.
4. **Safe cross-source IDs:** Keep existing MangaDex rows intact (zero breaking migration); namespace non-MangaDex IDs as `<sourceId>:<nativeId>` (or add `source` column in a later Drift v2 migration) and route `getMangaDetails`/`getMangaFeed`/`getChapterPages` by each item's `source` so Library/History/Progress continue opening mixed-source titles seamlessly.
5. **Adding compliant sources later:** Implement `MangaProvider` per source (e.g., official/open APIs like ComicK-style legal catalogs, Webtoon/MangaPlus official external-link catalogs, or local CBZ/folder archives) with source-specific `Dio` client + rate limiter; never scrape DMCA'd or copyrighted sites.

## Next Step
- MangaDex chapter fixes complete. **Awaiting user approval** before multi-source refactor or Phase 5 offline download queue.
