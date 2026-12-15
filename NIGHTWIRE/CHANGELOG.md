# Changelog

## [0.1.0] - 2026-12-15
### Added
- Phase 0 documentation suite (`README.md`, `ARCHITECTURE.md`, `UI_REFERENCE_CHECKLIST.md`, `EPISODE_FORMAT.md`, `BACKEND_API.md`, `ANDROID_BUILD.md`, `TEST_PLAN.md`, `IMPLEMENTATION_STATUS.md`).
- Phase 1 Godot 4.3 foundation (`project.godot`, `EventBus`, `AppLogger`, `NightwirePalette`, `SlantedPanel`, `SafeAreaContainer`, base `ui/main.tscn` shell).
- Phase 2 episode schema, semver `CompatibilityManager`, `EpisodeParser`, and programmatic `EpisodeVerifier`.
- Phase 3 reusable `StoryGraph`, safe `ConditionEvaluator`, `EffectExecutor`, data-driven `MinigameRegistry`, and `EpisodeRuntime`.
- Phase 4 atomic & backup-protected `SaveManager` + `MediaCacheManager`, `EpisodeCatalogManager`, `MediaPlaybackService`, and backend repository interfaces.
- Isolated test fixtures (two distinct casts/stories) and GDScript unit test suite (`tests/test_runner.tscn`).
- Phase 5 screen binding replacing the runtime placeholder with full reference-faithful presentation (`SplashScreen`, `TitleScreen`, `VideoPlayerScreen`, `AppShell`, `MessengerScreen`, `ChatScreen`, `ChoiceDrawer`, `CharacterProfileScreen`, `PlayerProfileScreen`, `CustomizeProfileScreen`, `AppsScreen`, `ShopScreen`, `SettingsDrawer`, `CallScreen`, `NotificationBanner`), data-driven bundled starter catalog (`episodes/ep01_signal_zero`), and `TestPhase5UiFlow`.
