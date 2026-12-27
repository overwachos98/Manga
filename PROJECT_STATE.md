# Viñeta — Project State

- **Last updated:** 2026-12-27
- **Current phase:** Phase 2 — Flutter Foundation, Drift Schema & Basic UI
- **Phase status:** Completed — **waiting for user approval before Phase 3**
- **Next phase:** Phase 3 — Discovery & Catalog (Home, Explore, Manga Details)

## Environment & Repository Status
- **Local workspace:** `/home/antigravity/overwachos98/Manga`
- **GitHub remote:** `https://github.com/overwachos98/Manga.git` (`origin`, branch `main`)
- **Repository visibility:** `PUBLIC` (`isPrivate: false`). Recommended to switch to private on GitHub if desired.
- **Flutter SDK:** `3.50.0` (stable) | **Dart SDK:** `3.14.0`
- **Android config:** `applicationId = "app.vineta.reader"`, `minSdk = 24`, `INTERNET` permission, `label = "Viñeta"`, `allowBackup = "false"`.

## Completed Deliverables
### Phase 1
- [x] `PROJECT_PLAN.md`
- [x] `TECHNICAL_DECISIONS.md`
- [x] `PROJECT_STATE.md`

### Phase 2
- [x] Flutter Android scaffold (`pubspec.yaml`, minimal dependencies: `flutter_riverpod`, `go_router`, `dio`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `intl`, `flutter_localizations`, `material_ui`; dev: `build_runner`, `drift_dev`).
- [x] Localization (`l10n.yaml`, `lib/l10n/app_es_419.arb`, `app_es.arb` fallback, generated `AppLocalizations`).
- [x] Viñeta dark theme (`lib/app/theme.dart`) using exact hex tokens (`#0E0F12`, `#17191F`, `#262933`, `#F1F2F4`, `#9BA1B0`, `#4DA89B`).
- [x] Drift SQLite schema v1 (`lib/core/database/tables.dart`, `app_database.dart`, generated `app_database.g.dart`) — all 10 tables + indexes + typed methods.
- [x] Dio MangaDex client (`lib/core/network/mangadex_http_client.dart`, `rate_limiter.dart`, `app_exception.dart`) — HTTPS-only, `User-Agent`, no `Via`/auth on media, sliding-window rate limits (`3 req/s` global, `35/min` at-home), `429`/`403` mapping, At-Home health report hook.
- [x] Provider abstraction (`lib/data/providers/manga_provider.dart`) + MangaDex v5.13.1 skeleton (`lib/data/providers/mangadex/mangadex_provider.dart`).
- [x] GoRouter shell & all MVP routes (`lib/app/router.dart`) + minimalist dark screens for all 12 planned features.
- [x] Verification: `flutter analyze` → **No issues found!** (`lib/l10n/app_localizations*.dart` excluded from generated deprecation infos); `flutter test` → **4/4 passed**.

## Planned Feature Checklist (12/12 preserved in architecture & UI shell)
- [~] Home (`Inicio`) — shell/UI ready; Phase 3 API wiring pending
- [~] Explore (`Explorar`) — shell/UI ready; Phase 3 search/filters pending
- [~] Manga details (`Detalles`) — route/UI scaffold + attribution; Phase 3 pending
- [~] Vertical reader (`Lector vertical`) — route + toggle scaffold; Phase 4 pending
- [~] Paginated reader (`Lector paginado`) — route + toggle scaffold; Phase 4 pending
- [~] Reading direction (`RTL / LTR`) — route + toggle scaffold; Phase 4 pending
- [~] Library (`Biblioteca`) — Drift-wired tabs & status chips; full polish Phase 5
- [~] Favorites (`Favoritos`) — Drift-wired `FavoritesView`; full polish Phase 5
- [~] History (`Historial`) — Drift-wired `HistoryScreen`; full polish Phase 5
- [~] Reading progress (`Progreso`) — Drift table & save/watch APIs ready; Phase 4 UI
- [~] Offline cache (`Caché sin conexión`) — Drift tables & `DownloadsScreen` wired; Phase 6 queue
- [~] Settings (`Ajustes`) & About/Attribution — UI & Drift settings table ready; Phase 5 persistence

## Notes & Next Step
- Generated `sqlite3_flutter_libs 0.6.0+eol` resolved cleanly for Drift 2.36 (can be removed once verified on Android build in Phase 7).
- **Phase 3 is NOT started.** Awaiting user approval to begin Phase 3 (Home, Explore, Manga Details with live MangaDex API).
