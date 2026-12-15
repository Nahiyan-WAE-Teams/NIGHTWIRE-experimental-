# NIGHTWIRE — Android Build & Media Plugin Guide

## Engine & Export Baseline

- **Target Engine:** Godot 4.3 (`config/features=PackedStringArray("4.3", "Mobile")`)
- **Renderer:** `mobile` (fallback to `gl_compatibility` only if mid-range Android testing requires it)
- **Viewport:** Portrait (`540x960` logical base, `canvas_items` stretch, `expand` aspect, `window/handheld/orientation=1`)
- **Android Safe Areas:** Handled via `ui/components/safe_area_container.gd` using `DisplayServer.get_display_safe_area()`.

---

## Real Android Media Playback (Media3 / ExoPlayer)

Per Specification Section 3.3, Godot's built-in video playback is not relied upon for Android H.264/AAC MP4 footage.
- `autoloads/media_playback_service.gd` routes video requests through `media/android_media_bridge.gd`.
- On Android, `android_media_bridge.gd` checks `Engine.has_singleton("NightwireMediaPlugin")` (a Godot Android v2 plugin wrapping **AndroidX Media3 / ExoPlayer**).
- If the plugin is not present (e.g., desktop editor preview without native plugin), `MediaPlaybackService` reports `media_playback_failed` explicitly instead of substituting a fake static image + timer.

---

## Exporting Externally in Godot 4

Because Godot 4 and Android SDK/NDK are not installed in the authoring container, perform APK export locally:

1. Open `NIGHTWIRE/project.godot` in **Godot 4.3+**.
2. Install Android Export Templates (`Editor -> Manage Export Templates`).
3. Configure Android SDK path, keystore, and `export_presets.cfg` (`Project -> Export -> Add -> Android`).
4. Build and install the `NightwireMediaPlugin` AAR into `NIGHTWIRE/android/plugins/` (Phase 7).
5. Export APK/AAB and verify on physical Android hardware (portrait safe areas, keyboard, background/pause audio focus, ExoPlayer MP4 playback, offline launch).
