# NIGHTWIRE — Implementation Status

**Honest Verification Notice:** The authoring container does not have Godot 4, GDScript runtime, Java/Gradle, or Android SDK/NDK installed. All authored GDScript, scenes, and fixtures are **authored but not yet executed** until opened/run in Godot 4 externally.

| Phase | Deliverable | Status | Notes |
| :--- | :--- | :--- | :--- |
| **Phase 0** | Reference Audit & Docs | **Completed (Videos 1–5)** | 5 reference videos inspected; docs created (`UI_REFERENCE_CHECKLIST.md`, `ARCHITECTURE.md`, etc.). Awaiting future recordings (video call, group chat, evidence, minigames) & legacy Kotlin source if available. |
| **Phase 1** | Godot 4 Foundation | **Authored (Not Executed)** | `project.godot`, `EventBus`, `AppLogger`, `NightwirePalette`, `SlantedPanel`, `SafeAreaContainer`, `ui/main.tscn`. Needs Godot 4 editor verification. |
| **Phase 2** | Episode Format & Verifier | **Authored (Not Executed)** | `episode_schema.gd`, `compatibility_manager.gd`, `episode_parser.gd`, `episode_verifier.gd`, fixtures, `test_episode_verifier.gd`. |
| **Phase 3** | Episode Runtime | **Authored (Not Executed)** | `story_graph.gd`, `condition_evaluator.gd`, `effect_executor.gd`, `minigame_registry.gd`, `episode_runtime.gd`, tests. |
| **Phase 4** | Persistence | **Authored (Not Executed)** | `save_manager.gd` (atomic `.tmp` + `.bak`, versioned format, update-safe state), `test_save_manager.gd`. |
| **Phase 5** | UI Migration & Screens | **Pending** | Foundation shell authored; full reference screens (Splash, Title, Messenger, Chat, Choice Drawer, Character Profile, Player Profile, Customize, Settings Drawer, Apps) next after foundation review. |
| **Phase 6** | Messaging & Characters | **Pending** | Runtime support authored; UI binding pending Phase 5. |
| **Phase 7** | Calls & Media | **Interfaces Authored / Plugin Pending** | `MediaPlaybackService` + `AndroidMediaBridge` authored; Android Media3/ExoPlayer AAR & Call/Video screens pending Phase 7 + Android SDK. |
| **Phase 8** | Investigation & Minigames | **Registry Authored / UI Pending** | `MinigameRegistry` authored; UI boards/inspectors awaiting reference recordings. |
| **Phase 9** | Backend & Delivery | **Interfaces Authored / Contract Pending** | `EpisodeCatalogManager`, `MediaCacheManager`, `backend/*` authored; awaiting confirmed backend API contract. |
| **Phase 10** | Android Build & Release | **Blocked on External Tooling** | Requires Godot 4.3+ export templates & physical Android hardware. |
