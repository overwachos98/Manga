# Viñeta — Project State

- **Last updated:** 2026-12-27
- **Current phase:** Phase 1 — Planning, Research & Architecture
- **Phase status:** Completed — **waiting for user approval before Phase 2**
- **Next phase:** Phase 2 — Project Bootstrap & Core Foundation (DO NOT START until approved)

## Environment & Repository Status
- **Local workspace:** `/home/antigravity/overwachos98/Manga`
- **GitHub remote:** `https://github.com/overwachos98/Manga.git` (`origin`, branch `main`)
- **Repository visibility:** `PUBLIC` (`isPrivate: false` via `gh repo view`). User requested a private backup repository; no visibility change was made automatically.
- **Flutter SDK:** `3.50.0` (stable, `/opt/flutter/bin/flutter`)
- **Dart SDK:** `3.14.0` (`/opt/flutter/bin/dart`)

## Phase 1 Deliverables
- [x] `PROJECT_PLAN.md` — vision, Viñeta dark design system, all 12 planned features, routes, folder structure, phased roadmap, risks.
- [x] `TECHNICAL_DECISIONS.md` — ADRs, Drift/SQLite schema, Dio interceptors, MangaDex API v5.13.1 compliance & At-Home health reporting rules, `es-419` strategy, storage/privacy, dependencies, open decisions.
- [x] `PROJECT_STATE.md` — current progress, blockers/notes, and backup log.

## Planned Feature Checklist (0% implemented — Phase 1 docs only)
- [ ] Home (`Inicio`)
- [ ] Explore (`Explorar`)
- [ ] Manga details (`Detalles`)
- [ ] Vertical reader (`Lector vertical`)
- [ ] Paginated reader (`Lector paginado`)
- [ ] Reading direction (`RTL / LTR`)
- [ ] Library (`Biblioteca`)
- [ ] Favorites (`Favoritos`)
- [ ] History (`Historial`)
- [ ] Reading progress (`Progreso`)
- [ ] Offline cache (`Caché sin conexión`)
- [ ] Settings (`Ajustes`)

## Notes & Blockers
- **Repo privacy:** Switch `overwachos98/Manga` to private on GitHub if desired (currently public).
- **Pending user approval:** Approve Phase 1 docs and confirm open decisions in `TECHNICAL_DECISIONS.md` (content rating defaults, `es-la` vs `es-la`+`es`, package ID `app.vineta.reader`).
- **Scope guard:** No Phase 2 code or Flutter scaffold has been generated yet.
