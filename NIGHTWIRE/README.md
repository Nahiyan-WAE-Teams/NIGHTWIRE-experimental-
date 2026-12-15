# NIGHTWIRE

**NIGHTWIRE** is a data-driven interactive story and investigation game built with **Godot 4** and **GDScript**, targeting **Android (portrait)**.

> **Core architectural rule:** Build the game engine once. Deliver stories as data. The app validates, caches, runs, and saves independent episode packages without hardcoding story content.

---

## Project Status & Environment Notice

- **Target Engine:** Godot 4.3+ (`Mobile` renderer, portrait mobile viewport)
- **Primary Language:** GDScript
- **Current Build Stage:** Phases 0–4 authored (documentation, Godot 4 foundation, schema & `EpisodeVerifier`, `EpisodeRuntime`, `SaveManager`, media/catalog/backend interfaces, and GDScript unit test suite + fixtures).
- **Environment Limitation:** The authoring environment does not contain the Godot 4 binary, GDScript CLI runner, Android SDK/NDK, or Godot Android export templates. All `.gd`, `.tscn`, `.godot`, and fixture files are **authored and pending external execution/verification** in Godot 4.

---

## Opening the Project in Godot 4

1. Install **Godot 4.3** (or newer Godot 4.x) with Android export templates.
2. Open Godot Project Manager and click **Import**.
3. Select `NIGHTWIRE/project.godot`.
4. To run the headless/scene unit test suite from Godot:
   - Open `res://tests/test_runner.tscn` and press **Run Current Scene (F6)**, or run via CLI:
     ```bash
     godot --headless --path NIGHTWIRE --scene res://tests/test_runner.tscn
     ```
5. To launch the base application shell:
   - Press **Play (F5)** (`res://ui/main.tscn`), configured for a portrait mobile viewport (`540x960` base, `canvas_items` stretch with `expand` aspect and Android safe-area handling).

---

## Directory Structure

```text
NIGHTWIRE/
├── project.godot
├── README.md
├── ARCHITECTURE.md
├── IMPLEMENTATION_STATUS.md
├── UI_REFERENCE_CHECKLIST.md
├── EPISODE_FORMAT.md
├── BACKEND_API.md
├── ANDROID_BUILD.md
├── TEST_PLAN.md
├── CHANGELOG.md
│
├── autoloads/      # Global singletons (EventBus, AppLogger, EpisodeRuntime, SaveManager, etc.)
├── engine/         # Schema, Parser, EpisodeVerifier, ConditionEvaluator, EffectExecutor, StoryGraph, MinigameRegistry
├── backend/        # API client & repository interfaces (awaiting confirmed backend contract)
├── media/          # MediaProvider & replaceable Android Media3/ExoPlayer bridge
├── ui/             # Presentation layer (theme palette, slanted panel & safe-area components, main shell)
├── assets/         # Generic UI assets only (no episode-specific media)
├── tests/          # GDScript unit test runner, test suites, and isolated episode fixtures
└── android/        # Android plugin directory for Media3/ExoPlayer bridge
```

See `IMPLEMENTATION_STATUS.md` for exact completion status and `UI_REFERENCE_CHECKLIST.md` for the reference video mapping.
