# Viñeta — Technical Decisions (ADR Summary)

> **Phase:** 1 — Planning, Research & Architecture.  
> **Toolchain verified in VM:** Flutter `3.50.0` (stable), Dart `3.14.0`.

---

## ADR-001: Flutter + Dart (Android First)
- **Decision:** Build natively with Flutter (`3.50.0`) and Dart (`3.14.0`), targeting Android first (minimum SDK 24 / Android 7.0+).
- **Rationale:** Single modern codebase, predictable custom dark rendering for the reader, smooth pinch/scroll performance, straightforward future multi-platform expansion.

## ADR-002: State Management — Riverpod
- **Decision:** Use `flutter_riverpod` (`AsyncNotifier`, `Notifier`, `Provider`) with repository-injected providers.
- **Rationale:** Compile-safe DI, automatic disposal (`autoDispose`) for heavy reader/page state, seamless async caching and test overrides.

## ADR-003: Navigation — GoRouter
- **Decision:** Use `go_router` with `StatefulShellRoute.indexedStack` for the 4 root tabs (`Inicio`, `Explorar`, `Biblioteca`, `Ajustes`) and full-screen routes for Details, History, Downloads, and Reader.
- **Rationale:** Preserves scroll/filter state per tab, supports clean typed routes and Android predictive back handling.

## ADR-004: Local Persistence — Drift / SQLite
- **Decision:** Use `drift` with `sqlite3_flutter_libs` and `path_provider`.
- **Rationale:** Type-safe relational SQL, reactive `watch()` streams for Riverpod, migrations, reliable offline state for library, history, progress, cache index, and settings without any backend.

### Core Schema (MVP)
- `manga_cache` — `id`, `source`, `title`, `alt_titles_json`, `description`, `status`, `year`, `content_rating`, `demographic`, `cover_file`, `authors_json`, `tags_json`, `updated_at`, `fetched_at`
- `chapters_cache` — `id`, `manga_id`, `volume`, `chapter_number`, `title`, `language`, `scanlation_group`, `scanlation_group_id`, `external_url`, `publish_at`, `pages_count`, `fetched_at`
- `library_entries` — `manga_id` (PK), `status` (`reading`/`plan_to_read`/`completed`/`on_hold`/`dropped`), `is_favorite`, `added_at`, `last_read_at`, `last_chapter_id`, `unread_count`
- `reading_progress` — `chapter_id` (PK), `manga_id`, `page_index`, `total_pages`, `scroll_offset`, `is_completed`, `updated_at`
- `reading_history` — `id` (AI), `manga_id`, `chapter_id`, `page_index`, `total_pages`, `read_at`
- `manga_reader_prefs` — `manga_id` (PK), `reader_mode` (`vertical`/`paginated`), `direction` (`rtl`/`ltr`), `quality` (`data`/`data_saver`)
- `cached_chapters` — `chapter_id` (PK), `manga_id`, `quality`, `status` (`queued`/`downloading`/`paused`/`completed`/`failed`), `downloaded_pages`, `total_pages`, `bytes_size`, `error_message`, `created_at`, `completed_at`
- `cached_pages` — `(chapter_id, page_index)` (PK), `file_name`, `local_path`, `bytes_size`
- `search_history` — `query` (PK), `searched_at`
- `app_settings` — `key` (PK), `value_json`

## ADR-005: Networking — Dio + Rate-Limit & Retry Pipeline
- **Decision:** Use `dio` with two isolated clients:
  1. `apiDio` (`https://api.mangadex.org`) — metadata, search, feeds, statistics, `/at-home/server/{id}`.
  2. `mediaDio` (dynamic `baseUrl` / `https://uploads.mangadex.org`) — cover art & chapter pages. **Zero auth headers ever sent to image/At-Home hosts.**
- **Interceptors:**
  - Mandatory, truthful `User-Agent`: `Vineta/<version> (Android; non-commercial manga reader; https://github.com/overwachos98/Manga)`.
  - Never add `Via` headers.
  - Token-bucket rate limiter: global `<= 3 req/s` (conservative under MangaDex's `~5 req/s/IP` limit) and endpoint bucket `<= 35 req/min` for `GET /at-home/server/{id}` (limit is `40/min`).
  - `429` handling: honor `X-RateLimit-Retry-After`, apply bounded exponential backoff with jitter, surface friendly `es-419` UI message.
  - `403` DDoS/cooldown protection: halt automatic retries and notify user rather than hammering the API.
  - In-memory/SQLite TTL caching to prevent redundant requests (e.g., tags cached 7 days, manga metadata 6–24h, covers cached on disk).

## ADR-006: MangaDex API Integration & Compliance Rules
Source: `https://api.mangadex.org/docs/2-limitations/` and `https://api.mangadex.org/docs/04-chapter/retrieving-chapter/` (verified Dec 2026).

| Requirement | Implementation in Viñeta |
|---|---|
| TLS / HTTPS only | Reject plain HTTP for API and cover URLs. |
| Non-spoofed `User-Agent` | Set on `apiDio`, `mediaDio`, and report client. |
| No `Via` header / no proxy spoofing | Direct client connections from user's Android device. |
| Global limit `~5 req/s/IP` | Client-side queue capped at `3 req/s` with burst protection. |
| `/at-home/server/{id}` `40 req/min` | Separate limiter capped at `35 req/min`; refresh only on open or expired/failed URL (`15 min` guaranteed TTL). |
| Collection limit `offset + limit <= 10,000` | Enforce pagination guard; `limit <= 100` for searches, `<= 100–500` for feeds. |
| Image quality modes | Support both `data` (original) and `data-saver` (compressed); user-configurable. |
| Never hardcode At-Home `baseUrl` | Always treat `baseUrl` from `/at-home/server/{id}` as an opaque string as-is. |
| MangaDex@Home health reporting | For every image fetched from a `baseUrl` not containing `mangadex.org`, send `POST https://api.mangadex.network/report` (`Content-Type: application/json`) with `{ url, success, cached, bytes, duration }` where `cached` is true iff `X-Cache` starts with `HIT`. On failure, re-query `/at-home/server/{id}`. |
| Covers | `https://uploads.mangadex.org/covers/{mangaId}/{fileName}.256.jpg` (grid) / `.512.jpg` (details) / original (full view), cached locally. |
| No hotlinking / CORS | Native Android app fetches with Dio (not browser hotlinking). |
| Non-commercial & Attribution | Zero ads, zero subscriptions/paywalls. Credit MangaDex & scanlation groups on chapter list, reader header/end, and About screen. |
| Copyright & External Chapters | Honor `externalUrl` chapters by opening official URL externally (`url_launcher`); never scrape third-party sites. Store offline cached chapters inside app-private directory only (with `.nomedia`), never exported as public gallery files. Default content ratings to `safe` and `suggestive`; `erotica` opt-in; `pornographic` off by default. |
| No abusive bulk requests | Use reference expansion (`includes[]=cover_art`, `author`, `artist`, `scanlation_group`) and batch IDs instead of N+1 requests. |

## ADR-007: Provider Abstraction
- **Decision:** Keep MangaDex behind a clean `MangaProvider` interface in `lib/data/providers/`.
- **Rationale:** Decouples UI/domain from MangaDex DTOs and enables adding other compliant sources or local archive support post-MVP without rewriting features.

## ADR-008: Localization (`es-419`)
- **Decision:** Configure Flutter `gen-l10n` with `app_es_419.arb` as the sole MVP locale (neutral Latin American Spanish, avoiding region-locked slang).
- **Content language priority:** Chapter feed defaults to `es-la` (with toggle to include `es`). Metadata/synopsis fallback order: `es-la` → `es` → `en` → first available.

## ADR-009: Offline Storage & Reader Memory Strategy
- **Decision:** Store downloaded chapter pages in `<appSupportDir>/offline/<chapterId>/<index>.<ext>` with a `.nomedia` file; store temporary browse/read images in `<appCacheDir>/img_cache/` with an LRU cap (configurable, e.g., 250 MB / 500 MB / 1 GB / 2 GB).
- **Reader rendering:** Use `ListView.builder` (vertical) and `PageView.builder` (paginated) with a bounded prefetch window (+2/-1 pages), decoded image caching, and automatic cleanup on chapter exit.
- **No public media export:** Prevents casual redistribution of copyrighted chapter files and avoids Android scoped-storage permissions.

## ADR-010: Security & Privacy
- No accounts, no tokens, no cloud sync, no trackers/telemetry.
- Android `allowBackup` decision: configure carefully so large offline caches are excluded (`backup_rules.xml` / `data_extraction_rules.xml`).
- Validate URLs before launching externally (`https://` only).
- Zero secrets or credentials committed to Git.

## Key Planned Dependencies (to pin during Phase 2)
- `flutter_riverpod`, `go_router`, `dio`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`
- `flutter_localizations`, `intl`
- `url_launcher`, `connectivity_plus`, `wakelock_plus`, `package_info_plus`
- `cached_network_image` (or custom Drift/Dio image cache provider to ensure `User-Agent`, rate limit, and At-Home reporting apply to every request — **preferred: custom Dio-backed ImageProvider**)
- Dev: `build_runner`, `drift_dev`, `flutter_lints`, `mocktail`

## Open Decisions for User Approval (Before Phase 2)
1. **Default content ratings:** Confirm default `safe` + `suggestive` (with `erotica` opt-in in Settings, `pornographic` disabled by default).
2. **Default chapter language:** Confirm `es-la` only by default, or `es-la` + `es` (Castilian) both enabled by default.
3. **Repository visibility:** `overwachos98/Manga` is currently **public** on GitHub; please confirm if you will switch it to private in GitHub settings.
4. **App icon / package name:** Confirm placeholder Android package ID `app.vineta.reader` (changeable before release).
