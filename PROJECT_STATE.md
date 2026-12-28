# Viñeta — Project State

- **Last updated:** 2026-12-27
- **Current phase:** Phase 3 — MangaDex API Integration
- **Phase status:** Completed — **waiting for user approval before Phase 4**
- **Next phase:** Phase 4 — UI Catalog Wiring (Home, Explore, Manga Details) & Reader Engine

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
- [x] Flutter Android scaffold, `es-419` l10n (`app_es_419.arb` + `app_es.arb` fallback), Viñeta dark theme, Drift SQLite schema v1 (10 tables + indexes), GoRouter shell, Riverpod core providers, and minimalist dark UI scaffolds for all 12 features.

### Phase 3
- [x] Extended domain models & `MangaProvider` (`lib/data/providers/manga_provider.dart`): `MangaTag`, `MangaStatistics`, `MangaSort`, `MangaQuery`, `RecentChapterUpdate`, `MangaSummary` (with `altTitles`, `demographic`, `lastChapter`, `updatedAt`, cover URLs), `ChapterPages` (`isExpired`, `urlsFor`), guarded `PagedResult.hasMore`.
- [x] Bounded TTL memory cache (`lib/data/providers/mangadex/mangadex_cache.dart`).
- [x] Pure JSON → domain mapper (`lib/data/providers/mangadex/mangadex_mapper.dart`) with Spanish prioritization (`es-la → es → en → first available`).
- [x] Complete `MangaDexProvider` (`lib/data/providers/mangadex/mangadex_provider.dart`):
  - Search & multi-facet filters (tags include/exclude, status, demographic, year, content rating, sort, languages) + `offset + limit <= 10,000` clamp.
  - Feeds: popular (`followedCount`), recently updated (`latestUploadedChapter`), newly added (`createdAt`), recent chapters (`GET /chapter` with manga & scanlation group expansion).
  - Manga details (`GET /manga/{id}`), tags (`GET /manga/tag`, 7-day TTL), statistics (`GET /statistics/manga/{id}`, 15-min TTL).
  - Chapter lists (`GET /manga/{id}/feed` asc/desc, language prioritization, scanlation group attribution, `externalUrl`).
  - Image URL resolution (`GET /at-home/server/{id}`, opaque `baseUrl`, `data`/`data-saver`, 12-min TTL cache, `forceRefresh`, `reportImageResult` hook).
  - Compliance: bounded `429` retry honoring `X-RateLimit-Retry-After`; immediate stop on `403`; media headers strip `Authorization`/`Via` and keep `User-Agent`.
- [x] Riverpod catalog providers (`lib/features/catalog/catalog_providers.dart`).
- [x] Mocked integration tests (`test/mangadex_integration_test.dart`).
- [x] Verification: `flutter analyze` → **No issues found!**; `flutter test` → **12/12 passed**.

## Planned Feature Checklist (12/12 preserved)
- [~] Home (`Inicio`) — API providers ready (`popular`, `recentlyUpdated`, `new`, `recentChapters`); UI binding next
- [~] Explore (`Explorar`) — `ExploreQueryController` + filters/pagination API ready; UI binding next
- [~] Manga details (`Detalles`) — details, stats, tags, chapter feed & attribution API ready; UI binding next
- [~] Vertical reader (`Lector vertical`) — At-Home URL resolver ready; engine pending Phase 4
- [~] Paginated reader (`Lector paginado`) — At-Home URL resolver ready; engine pending Phase 4
- [~] Reading direction (`RTL / LTR`) — route/toggle scaffold ready; engine pending Phase 4
- [~] Library (`Biblioteca`) — Drift-wired tabs & status chips; polish Phase 5
- [~] Favorites (`Favoritos`) — Drift-wired `FavoritesView`; polish Phase 5
- [~] History (`Historial`) — Drift-wired `HistoryScreen`; polish Phase 5
- [~] Reading progress (`Progreso`) — Drift table & APIs ready; reader integration Phase 4
- [~] Offline cache (`Caché sin conexión`) — Drift tables & `DownloadsScreen` wired; queue Phase 6
- [~] Settings (`Ajustes`) & About/Attribution — UI & Drift settings table ready; persistence Phase 5

## Next Step
- **Phase 4 is NOT started.** Awaiting user approval.
