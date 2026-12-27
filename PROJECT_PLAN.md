# Viñeta — Project Plan

> **Tagline:** Lector de manga minimalista para Android en español latinoamericano (`es-419`).  
> **Phase:** 1 — Planning, Research & Architecture (awaiting approval before Phase 2).  
> **Repository:** `https://github.com/overwachos98/Manga` (note: currently public; recommended to switch to private).

---

## 1. Vision & Scope

Viñeta is an Android-first Flutter manga reader with a modern, minimalist dark UI, zero user accounts, and no custom backend for MVP. All library state, favorites, history, reading progress, settings, and offline cache live locally on-device in SQLite (Drift) and app-private storage. Initial catalog and chapter delivery come directly from the public **MangaDex API**, respecting its Acceptable Usage Policy, rate limits, attribution, and copyright rules.

### MVP Constraints
- **Platform:** Android first (Flutter `3.50.0` / Dart `3.14.0`, Material 3 dark base).
- **Locale:** Spanish Latin American (`es-419`) UI copy via Flutter `intl`/`l10n` (`es-la` default chapter language with optional `es` fallback).
- **State & Architecture:** Riverpod + GoRouter + Drift/SQLite + Dio; feature-first Clean Architecture behind a provider abstraction (`MangaProvider`) so additional legal/licensed sources can be added later.
- **No Accounts / No Backend:** All persistence is local; no login, no analytics SDK, no ads, no monetization.
- **Compliance:** Explicit MangaDex & scanlation-group credit, mandatory non-spoofed `User-Agent`, strict client-side rate limiting, MangaDex@Home health reporting, content-rating filtering (default `safe` + `suggestive`, never bypassing restrictions), external-chapter links honored (open in browser instead of scraping), and DMCA/removal awareness.

---

## 2. Design System (Viñeta Dark)

| Token | Hex | Usage |
|---|---|---|
| Background | `#0E0F12` | Scaffold & reader canvas |
| Surface | `#17191F` | Cards, sheets, bottom nav, app bars |
| Border | `#262933` | Subtle 1dp dividers, card strokes, inputs |
| Text Primary | `#F1F2F4` | Headings, titles, primary labels |
| Text Secondary | `#9BA1B0` | Subtitles, metadata, timestamps, hints |
| Accent (Jade) | `#4DA89B` | Active nav, CTAs, progress bars, focus states |

- **Typography:** Clean sans-serif (Inter or system Roboto fallback on Android) with crisp hierarchy and tabular numerals for chapter/page counters.
- **Shape & Elevation:** Flat surface contrast with `1px` `#262933` borders instead of heavy shadows; `12dp` card radius, `8dp` chips/thumbnails.
- **Motion:** Subtle fade/slide transitions; zero visual clutter while reading.

---

## 3. Planned Features (Full MVP Scope)

Every feature below is mandatory in the MVP plan and must not be removed during implementation.

| # | Feature | Core Capabilities | Data / API |
|---|---|---|---|
| 1 | **Home (`Inicio`)** | Hero/Continue Reading shortcut, recently updated `es-la` chapters, popular titles carousel, newly added titles, pull-to-refresh, skeleton loading, empty/error states with retry. | `GET /manga`, `GET /chapter`, Drift `reading_progress` |
| 2 | **Explore (`Explorar`)** | Debounced search (title), multi-facet filter sheet (genres/tags include & exclude, status, demographic, publication year, content rating, sort order, chapter language `es-la`/`es`), infinite pagination (`offset + limit <= 10,000`), recent local search history. | `GET /manga`, `GET /manga/tag`, Drift `search_history` |
| 3 | **Manga Details (`Detalles`)** | High-res cover + ambient dark header, localized title & alt titles, synopsis (expandable, `es-la` > `es` > `en` fallback), authors/artists, status/year/rating/tags, Library & Favorite toggles, Resume/Start Reading CTA, chapter list with sort (asc/desc), language/group filter, read/unread badges, download/cache action, **MangaDex & scanlation group attribution**, external link handling (`externalUrl`), "Open on MangaDex" action. | `GET /manga/{id}`, `GET /manga/{id}/feed`, `GET /statistics/manga/{id}`, Drift |
| 4 | **Vertical Reader (`Lector vertical`)** | Continuous webtoon/long-strip scrolling (`ListView.builder` with preloading window), pinch-to-zoom, tap-zone overlay (top/bottom chrome auto-hide), page indicator, chapter end transition (next/prev chapter), `data` / `data-saver` toggle, retry failed page + refresh `/at-home/server/{id}`, optional keep screen awake. | `GET /at-home/server/{id}`, `POST api.mangadex.network/report`, disk cache |
| 5 | **Paginated Reader (`Lector paginado`)** | Discrete page-by-page `PageView` with smooth snapping, pinch-to-zoom (`InteractiveViewer`), double-tap zoom, tap zones (prev / menu / next), hardware volume-key option (Android), page scrubber slider, chapter end transition, error retry per page. | Same reader pipeline & cache layer |
| 6 | **Reading Direction (`RTL / LTR`)** | Per-manga override and global default for **Right-to-Left (Manga)**, **Left-to-Right (Comic)**, and **Vertical (Webtoon)**. Swaps tap zones, swipe direction, and scrubber progression accurately. | Drift `manga_reader_prefs` & `app_settings` |
| 7 | **Library (`Biblioteca`)** | Saved manga grid/list toggle, reading status tabs/filters (`Leyendo`, `Pendiente`, `Completado`, `En pausa`, `Abandonado`), sort (recently updated, last read, title, unread count), unread badges, search within library, manual refresh of new chapter counts (rate-limited). | Drift `library_entries` + cached metadata |
| 8 | **Favorites (`Favoritos`)** | Dedicated favorites view/filter (accessible inside Library and quick-toggle on Manga Details), persistent favorite flag independent of reading status, sort and quick resume. | Drift `library_entries.is_favorite` |
| 9 | **History (`Historial`)** | Chronological reading log grouped by date (`Hoy`, `Ayer`, anteriores), displays cover, manga title, chapter number/title, timestamp, page progress bar, resume action, delete single entry, clear all history confirmation. | Drift `reading_history` |
| 10 | **Reading Progress (`Progreso`)** | Auto-save current page, total pages, scroll offset (vertical), and completed flag per chapter (debounced + on app pause/exit); mark chapter read/unread individually or mark previous chapters read; per-manga "Continue chapter X · page Y" banner on Home, Details, and Library. | Drift `reading_progress` |
| 11 | **Offline Cache (`Caché sin conexión`)** | Download individual chapters or queued batch into app-private storage (never exposing copyrighted media as shared gallery files); queue manager (pause/resume/cancel/retry, respects rate limit); automatic temporary image cache with LRU size limit; offline-only filter & seamless reader fallback when offline; delete chapter/manga cache and inspect storage used. | `path_provider` + Drift `cached_chapters` / `cached_pages` + Dio |
| 12 | **Settings (`Ajustes`)** | Default reader mode (vertical/paginated), default direction (RTL/LTR), image quality (`data` vs `data-saver`), preferred chapter languages (`es-la`, `es`), content-rating filters (`safe`, `suggestive`, `erotica` opt-in, `pornographic` off by default), Wi-Fi-only downloads toggle, cache size limit & clear cache, keep screen awake, volume-key paging, library/history export-import (local JSON backup, optional enhancement), **About / Licenses / MangaDex Attribution / Copyright & Takedown notice**. | Drift `app_settings` |

---

## 4. Information Architecture & Routes (`GoRouter`)

Bottom Navigation (4 primary tabs via `StatefulShellRoute.indexedStack`):
1. `/home` — Inicio
2. `/explore` — Explorar
3. `/library` — Biblioteca (tabs: `Todo`, `Favoritos`, estado de lectura)
4. `/settings` — Ajustes

Secondary & Full-Screen Routes:
- `/history` — Historial (accessible from Home & Library header)
- `/downloads` — Descargas / Caché sin conexión (accessible from Library & Settings)
- `/manga/:mangaId` — Manga Details
- `/reader/:chapterId` — Reader (`extra` / query params: `mangaId`, `startPage`, `isOffline`)
- `/settings/about` — Attribution, API compliance, OSS licenses, privacy note

---

## 5. Folder Structure (Feature-First Clean Architecture)

```text
lib/
  app/                 # App widget, Material 3 dark theme, GoRouter, l10n
  core/
    constants/         # Colors, spacing, API constants, User-Agent
    database/          # Drift database, tables, DAOs, migrations
    network/           # Dio client, rate-limit interceptor, retry, connectivity
    providers/         # Shared Riverpod providers
    storage/           # Cache manager, file paths, disk usage calculator
    utils/             # Formatters, language fallback, error mapping
    widgets/           # Shared minimalist UI components (cover, skeleton, badges)
  features/
    home/
    explore/
    manga_detail/
    reader/
    library/
    favorites/         # Dedicated view/controller backed by library table
    history/
    downloads/         # Offline cache & download queue
    settings/
  data/
    providers/
      manga_provider.dart          # Provider interface
      mangadex/                    # DTOs, mappers, MangaDex API & At-Home client
  l10n/                # app_es_419.arb (primary)
```

---

## 6. Phased Delivery Roadmap

- **Phase 1 — Planning, Research & Architecture** *(current — awaiting approval)*  
  Define scope, design system, MangaDex compliance rules, stack decisions, schema, and roadmap.
- **Phase 2 — Project Bootstrap & Core Foundation**  
  Initialize Flutter Android project, configure `es-419` l10n, Viñeta dark theme, GoRouter shell, Drift schema/migrations, Dio client with `User-Agent` + token-bucket rate limiter, and MangaDex DTOs/repository.
- **Phase 3 — Discovery & Catalog (Home, Explore, Manga Details)**  
  Implement Home feeds, Explore search/filters/pagination, Manga Details, chapter feed with language/group attribution, external link handling, and error/empty/skeleton states.
- **Phase 4 — Reader Engine (Vertical, Paginated, RTL/LTR, Progress)**  
  Implement MangaDex@Home resolver, network health reporter, dual reader modes, RTL/LTR, zoom, tap zones, volume keys, chapter transitions, and debounced reading progress.
- **Phase 5 — Personalization (Library, Favorites, History, Settings)**  
  Implement Library statuses/sorting/refresh, Favorites, History log, Settings persistence, and About/Attribution/Licenses screens.
- **Phase 6 — Offline Cache & Download Queue**  
  Implement chapter downloads, pause/resume/cancel/retry queue, LRU temp cache, Wi-Fi-only rule, storage breakdown, and offline reader fallback.
- **Phase 7 — Hardening, QA & Release Prep**  
  Unit/widget/integration tests, rate-limit/429 backoff tests, Android edge cases (back gesture, process death, display cutouts, dark splash, app icon), performance profiling, and signed APK/AAB build guide.

---

## 7. Risks & Mitigations

| Risk | Mitigation |
|---|---|
| MangaDex IP throttling (`429`) or temp ban (`403`) | Client-side token bucket (`<= 3–4 req/s` global, `<= 35 req/min` on `/at-home/server/{id}`), respect `X-RateLimit-Retry-After`, exponential backoff with jitter, stop on repeated `403`, response caching. |
| Expired `/at-home/server/{id}` base URLs (15 min TTL) | Store fetch timestamp; proactively refresh before expiry and retry once on image `403`/`404`. |
| Unhealthy MangaDex@Home node | Report every third-party node image result to `POST https://api.mangadex.network/report`; request a fresh `baseUrl` on failure. |
| Missing `es-la` chapters on a title | Default filter `es-la`, optional `es` toggle, clear empty state and synopsis fallback (`es-la` → `es` → `en`). |
| Copyright / scanlation removal / external-only chapters | Respect `externalUrl` (launch external browser, never scrape); never bundle copyrighted images; store offline cache inside app-private directory only; no ads/paywalls; clear attribution & takedown guidance. |
| Large image memory pressure on low-RAM Android devices | Decode with bounded `cacheWidth`/`cacheHeight`, dispose off-screen images, prefer `data-saver` toggle, cap LRU cache. |
| Public repository exposure | Flagged in `PROJECT_STATE.md`; repo contains no secrets/API keys and should be toggled private on GitHub. |
