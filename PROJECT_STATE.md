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

## Next Step
- **Phase 5 remaining:** offline download queue (if approved). Home, Explore, and Manga Details live bindings are complete.
