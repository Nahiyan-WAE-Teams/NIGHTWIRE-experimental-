# NIGHTWIRE — System Architecture

## 1. Architectural Principle

NIGHTWIRE separates reusable runtime machinery from downloadable story packages:

1. **Presentation Layer (`ui/`)** — Renders screens, transitions, overlays, and safe areas derived strictly from the supplied UI/UX recordings. Contains **zero** story-specific text, character names, puzzles, or JSON parsing.
2. **Game Runtime Layer (`autoloads/episode_runtime.gd`, `engine/`)** — Executes validated story graphs, timed message/typing delivery, choices, safe condition expressions, deterministic effects, calls/redials, evidence/objectives, and data-driven minigames.
3. **Episode Content Layer (`engine/episode_schema.gd`, `episode_parser.gd`, `episode_verifier.gd`)** — Parses and strictly validates untrusted episode packages before activation. No arbitrary code execution is permitted.
4. **Persistence Layer (`autoloads/save_manager.gd`)** — Stores player profile/preferences and per-episode save slots atomically under `user://saves/`, strictly isolated from `user://episodes/`.
5. **Backend & Delivery Layer (`autoloads/episode_catalog_manager.gd`, `media_cache_manager.gd`, `backend/`)** — Discovers episodes, fetches manifests, downloads packages/media to `.part` staging files, verifies hashes, validates via `EpisodeVerifier`, and atomically activates new versions while retaining the previous valid version for rollback.

---

## 2. Storage Layout (`user://`)

```text
user://
├── episodes/
│   └── <episode_id>/
│       ├── versions/
│       │   └── <version>/
│       │       ├── manifest.json
│       │       ├── episode.json
│       │       └── media/
│       ├── staging/
│       └── active_version
│
├── saves/
│   ├── player_profile.json
│   ├── player_profile.json.bak
│   └── episodes/
│       └── <episode_id>/
│           ├── slot_0.json
│           └── slot_0.json.bak
│
├── cache/
└── logs/
```

---

## 3. Data Flow

1. `EpisodeCatalogManager` downloads `manifest.json` + `episode.json` + required media into `staging/`.
2. `MediaCacheManager` verifies file sizes and SHA-256 hashes (where supplied) before moving `.part` files into `versions/<version>/`.
3. `EpisodeParser` + `EpisodeVerifier` validate schema compatibility, unique IDs, cross-references, path safety, condition/effect grammar, choice targets, reachability, and automatic-node cycle safety.
4. Only after validation passes does `EpisodeCatalogManager` atomically update `active_version`, preserving player saves in `user://saves/`.
5. `EpisodeRuntime` loads the active validated package and restores any existing `SaveManager` slot state (or begins at `start_node`).
6. UI screens subscribe to `EventBus` signals (`runtime_updated`, `typing_state_changed`, `notification_pushed`, `call_state_changed`, etc.) and dispatch player actions (`submit_choice`, `answer_call`, `decline_call`, `submit_minigame`, `mark_chat_read`) back to `EpisodeRuntime`.

---

## 4. Media Playback Abstraction

```text
UI Call/Video/Audio Screen
        │
        ▼
MediaPlaybackService (autoload)
        │
        ├── AudioStreamPlayer (Godot native WAV/OGG/MP3 voice notes & SFX)
        └── AndroidMediaBridge -> NightwireMediaPlugin (Android Media3 / ExoPlayer AAR)
```

UI scenes never interact directly with Android plugin singletons or fake video playback with static timers.
