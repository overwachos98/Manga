# YOMIKA — Project State

- **Last updated:** 2026-12-28
- **Current phase:** Phase 4 — Reader, Library, Favorites, History, Progress & Settings
- **Phase status:** Completed — **waiting for user approval before Phase 5**
- **Next phase:** Phase 5 — Live Discovery UI Binding (Home, Explore, Manga Details) & Offline Download Queue

## Environment & Repository Status
- **Local workspace:** `/home/antigravity/overwachos98/Manga`
- **GitHub remote:** `https://github.com/overwachos98/Manga.git` (`origin`, branch `main`)
- **Repository visibility:** `PUBLIC` (`isPrivate: false`). Recommended to switch to private on GitHub if desired.
- **Flutter SDK:** `3.50.0` (stable) | **Dart SDK:** `3.14.0`
- **Android config:** `applicationId = "app.vineta.reader"`, `minSdk = 24`, `INTERNET` permission, `label = "YOMIKA"`, `allowBackup = "false"`.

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

**Implemented (verified):**
1. Added `SourceDescriptor`, `RegisteredSource`, and `SourceRegistry` in `lib/data/providers/source_registry.dart` with MangaDex registered as default `'mangadex'` (no unapproved third-party providers added).
2. Added `SettingsKeys.activeSourceId` (`'content.active_source_id'`, default `'mangadex'`) in `AppSettingsState`/`AppSettingsController` and **Fuente de catálogo** picker in `SettingsScreen`.
3. Wired `sourceRegistryProvider`, `activeSourceIdProvider`, dynamic `mangaProvider`, and `mangaProviderForIdProvider` in `core_providers.dart`; routed details, stats, feeds, siblings, and reader pages by owning source ID.
4. Decoupled `MangaSummary.coverUrl()` and `RecentChapterUpdate.coverUrl()` via optional `coverImageUrl` and guarded MangaDex@Home reporting via `reportAtHome` flag on `ImageCacheService.getImageBytes`.
5. Backwards-compatible ID namespacing (`namespacedId` / `parseNamespacedId`): existing MangaDex IDs remain unprefixed so Library, Favorites, History, Progress, and Cache stay intact.
6. Verification: `flutter analyze` → **No issues found!**; `flutter test` → **22/22 passed** (added `test/source_registry_test.dart`).

### 3. ZonaTMO.org Evaluation — Blocked (Not Implemented)
- **Target:** Official domain `https://zonatmo.org/` only (`zonatmo.net` / `zonatmo.to` excluded).
- **Access blocker:** `GET https://zonatmo.org/` and `/sitemap.xml` return **HTTP 403** (`server: cloudflare`, `error code: 1005` — ASN/IP blocked). No bypass attempted.
- **Usage restrictions / permissions:** `robots.txt` serves Cloudflare Managed Content (`Content-Signal: search=yes,ai-train=no,use=reference`, disallowing AI/training crawlers and agents). No official public API, Terms of Service, or redistribution permissions could be verified (`site:zonatmo.org` returned no results).
- **Architecture note:** Viñeta uses `MangaProvider` (not `MangaSource`) + `SourceRegistry`. `ChapterPages.urlsFor` currently assumes MangaDex's `baseUrl/quality/hash/file` format and would need a small extension for direct page URLs if an accessible/permitted source is added later.
- **Action taken:** Source **not** implemented. MangaDex and all existing features remain unchanged.

### 4. ManhwaWeb Provider — Implemented (Verified)
- **Source:** `lib/data/providers/manhwaweb/manhwaweb_provider.dart` registered in `sourceRegistryProvider` as `'manhwaweb'` (MangaDex remains default `'mangadex'`).
- **API migration:** Reference Railway host (`manhwawebbackend-production.up.railway.app`) returns 404; live public API uses `https://api.manhwaweb.com` (`/manhwa/nuevos`, `/latest/new-manhwa`, `/manhwa/library`, `/manhwa/see/{slug}`, `/chapters/see_new/{slug}`). Verified HTTP 200 without Cloudflare bypass.
- **Minimal shared updates:** Added optional `ChapterPages.directUrls` (MangaDex path unchanged), optional `headers` on `ImageCacheService.getImageBytes`, and host-scoped `Referer: https://manhwaweb.com/` on `VinetaCoverImage` and `readerPageBytesProvider` (disabling MangaDex@Home reporting for ManhwaWeb images).
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test` → **29/29 passed** (added `test/manhwaweb_provider_test.dart`).

### 5. Release APK Build (`50244c6`) — Built; Asset Upload Blocked
- **Source commit:** `50244c6` (`main`, zero application source files modified)
- **Build command:** `flutter build apk --release` (succeeded in `206.1s` using a temporary, removed out-of-repo Gradle init script routing Maven Central to `https://maven-central.storage-download.googleapis.com/maven2/` after `repo.maven.apache.org` returned HTTP 429)
- **Artifact:** `/home/antigravity/overwachos98/Manga/build/app/outputs/flutter-apk/app-release.apk`
- **Size:** `62,607,585` bytes (`62.6 MB` / `59.7 MiB`)
- **Version:** `1.0.0+1` (debug signing placeholder in `android/app/build.gradle.kts`)
- **SHA-256:** `75b08ed63fa5329eee6336526d9fae9963d5ffcdd1878ea7626c4485ccbc3da4`
- **Draft GitHub Release:** Created as draft (`id: 500261083`, `tag: v1.0.0-50244c6`, `https://github.com/overwachos98/Manga/releases/tag/untagged-a0a291f5a499f6a38b0b`; repo visibility is `PUBLIC`).
- **Upload blocker:** Uploading `app-release.apk` to `uploads.github.com` failed with `HTTP 401: Bad credentials` (while `api.github.com` and `git push` succeeded), and `attach_project_resource` has an 8 MB limit (`8,388,608` bytes).

### 6. Branding Update (`YOMIKA` / `Colección`) — Implemented (Verified)
- Renamed user-visible branding from `Viñeta` to `YOMIKA` (`app_es.arb`, `app_es_419.arb`, regenerated `app_localizations*.dart`, and `android:label="YOMIKA"` in `AndroidManifest.xml`).
- Renamed `Biblioteca`/`biblioteca` to `Colección`/`colección` across navigation, Spanish localizations, and `library_screen.dart` hardcoded labels.
- Preserved `applicationId` (`app.vineta.reader`), `vineta.sqlite`, internal Dart identifiers, and stored user data unchanged.
- **Verification:** `flutter gen-l10n` succeeded; `flutter analyze` → **No issues found!**; `flutter test test/widget_test.dart` → **1/1 passed** (no APK built).

### 7. Home Screen Improvements (`Favoritos` + Grid/List + Explore Feeds) — Implemented (Verified)
- Home now displays **Favoritos** first (with cover images resolved via `mangaDetailsProvider` + `mangaCache` title fallback), followed by **Continuar leyendo** and **Recién agregados**.
- Added persistent Grid/List view toggle (`SettingsKeys.homeViewMode` = `'home.view_mode'` in Drift `app_settings`, default `'grid'`, zero schema migration).
  - **Grid:** 3-column `VinetaMangaCard` covers with titles (`childAspectRatio: 0.56`).
  - **List:** left thumbnail cover (`52x74`), right title, latest reading progress from `AppDatabase.watchAllProgress()` (`latestProgressByMangaProvider`), linear progress bar, and quick resume button.
- Moved **Actualizados recientemente** and **Populares** carousels to `ExploreScreen` (shown on initial discovery view before searching/paging), sharing `MangaFeedCarouselSection` in `vineta_widgets.dart`.
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/widget_test.dart test/source_registry_test.dart` → **5/5 passed** (2/2 widget + 3/3 source registry; no APK built).

### 8. Collection Reading Progress — Implemented (Verified)
- Added `completedChaptersByMangaProvider` (derived from `AppDatabase.watchAllProgress()` where `isCompleted == true`, zero schema changes) and `calculateMangaReadingProgress` helper in `lib/features/library/library_screen.dart`.
- Reused `mangaAllChaptersProvider` (same `AllChaptersArgs` as Details) and `appSettingsProvider` to compute unique completed chapters vs `availableChapters.length` (matching duplicate scanlation group IDs via `rawChapters` chapter number and excluding unavailable chapters).
- Updated `ListTile` subtitle via `_LibraryEntryProgressSubtitle` (preserving existing Collection layout) to show `$status · read/total (percent%)` and a `LinearProgressIndicator`.
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/library_progress_test.dart` → **2/2 passed** (no APK built).

### 9. Collection Offline-Download Distinction — Implemented (Verified)
- Added `downloadedChapterCountsByMangaProvider` in `lib/features/library/library_screen.dart` reusing `cachedChaptersProvider` (`CachedChapters` table, counting only `status == 'completed'`; temporary image cache ignored).
- Updated `_LibraryEntryProgressSubtitle` to show an accent offline badge (`offline_pin_rounded` + `N cap. descargado(s)`) only for manga with completed offline chapters; saved-only entries show no badge.
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/library_progress_test.dart` → **2/2 passed** (no APK built).

### 10. Collection Sorting Improvements — Implemented (Verified)
- Replaced `_LibrarySort` with `LibrarySort` (`recentlyAdded`, `title`, `progress`, `recentlyRead`) and pure `sortLibraryEntries` helper in `lib/features/library/library_screen.dart`.
- Updated `PopupMenuButton` with `CheckedPopupMenuItem` options (`Recién agregado`, `Título (A–Z)`, `Progreso de lectura`, `Leído recientemente`), default `recentlyAdded`, case-insensitive title sorting, unknown progress/unread timestamps ordered last, and reuse of existing `appSettingsProvider`, `completedChaptersByMangaProvider`, and `mangaAllChaptersProvider` (search, status filters, and offline indicators preserved).
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/library_progress_test.dart` → **4/4 passed** (no APK built).

### 11. Collection Grid/List View Toggle — Implemented (Verified)
- Added persistent `SettingsKeys.libraryViewMode` (`'library.view_mode'`, default `'list'`, independent of `homeViewMode`) in `lib/core/constants/app_constants.dart` and `AppSettingsState`/`AppSettingsController`.
- Added `_LibraryViewModeToggle` and `_LibraryGridItem` (3-column `GridView`, `childAspectRatio: 0.56`, reusing `VinetaMangaCard` and `mangaDetailsProvider` with compact reading-progress bar/`%`, offline pin count badge, and long-press actions) in `lib/features/library/library_screen.dart`. Home untouched.
- Preserved sorting, search, status filters, reading progress, and offline indicators in both views.
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/library_progress_test.dart` → **6/6 passed** (no APK built).

### 12. Minimal Offline Chapter Downloads — Implemented (Verified)
- Added `ChapterDownloadService` (`lib/features/downloads/chapter_download_service.dart`) reusing `CachedChapters`/`CachedPages`, `AppDatabase`, `MangaProvider.getChapterPages`, and `MangaDexHttpClient.mediaDio` (zero schema changes, zero new pub dependencies). Saves complete pages persistently under `<appSupportDir>/offline_chapters/<sha256>/.nomedia` with per-page progress, `CancelToken` cancellation with partial cleanup, retry on failure, and full delete cleanup.
- Added native Android Wi-Fi/Ethernet check (`ACCESS_NETWORK_STATE` + `MethodChannel("app.vineta.reader/network")` in `MainActivity.kt`) enforcing existing `wifiOnlyDownloads` setting (`WifiRequiredException`).
- Added minimal trailing download/progress/cancel/retry/delete controls in `MangaDetailScreen._ChapterTile`, wired `DownloadsScreen` to `ChapterDownloadService` with `LinearProgressIndicator` & Spanish status labels, and updated `ReaderScreen`/`offlineChapterPagesProvider` to verify local files exist and automatically open completed downloads offline without internet.
- **Verification:** `flutter analyze` → **No issues found!**; `flutter test test/chapter_download_test.dart test/phase4_features_test.dart test/library_progress_test.dart` → **13/13 passed** (no APK built).

## Next Step
- Minimal offline chapter downloads committed on `main` (no APK build yet). Release APK (`50244c6`) draft upload blocker remains unchanged prior to Phase 5.
