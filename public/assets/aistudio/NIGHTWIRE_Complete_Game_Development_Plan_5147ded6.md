# NIGHTWIRE

## Complete Game Development Plan and Build Specification

**Document purpose:** This is the master implementation brief for the AI
development agent building NIGHTWIRE. It consolidates the agreed product
direction, engine choice, architecture, episode system, UI/UX reference
rules, media handling, persistence, backend integration, testing, and
delivery requirements.

**Project name:** NIGHTWIRE\
**Target platform:** Android\
**Engine:** Godot 4.x\
**Primary language:** GDScript\
**Rendering target:** Godot Mobile renderer where stable; use
Compatibility renderer if device compatibility or performance testing
requires it.\
**Product model:** A reusable story-game engine that downloads and plays
independent episode packages from an external backend.

------------------------------------------------------------------------

# 1. Mission and product vision

Build **NIGHTWIRE** as a polished Android interactive-story and
investigation game. The application is the player-facing runtime. Story
episodes are separate content packages delivered by an external backend.

The engine must be reusable. It should not be hardcoded around one
story, one cast, one set of characters, or one episode. The same
installed game should be able to load many different episodes, each with
its own characters, profiles, conversations, media, evidence, puzzles,
choices, branches, and endings.

The central architectural principle is:

> **Build the game engine once. Deliver stories as data. The app loads
> and presents them.**

A new episode that uses capabilities already supported by the engine
should be deliverable without changing or updating the Android
application. A genuinely new gameplay capability may require an engine
update.

The app must feel like a complete, coherent product rather than an
episode-authoring tool.

## 1.1 Product priorities

1.  Preserve the existing game's visual identity and interaction
    patterns, using the supplied screen recordings and screenshots as
    the source of truth.
2.  Build the runtime in Godot 4, not as a continuation of the old
    Kotlin/Jetpack Compose application.
3.  Make episodes independent, downloadable, verifiable, cacheable, and
    playable offline after download.
4.  Make all story-specific content data-driven.
5.  Support persistent player progress and deterministic story replay.
6.  Support realistic messaging, calls, audio, video, notifications,
    character profiles, and investigation mechanics.
7.  Keep the project modular, testable, and extensible.
8.  Do not invent a new UI direction or redesign screens without
    explicit approval.

------------------------------------------------------------------------

# 2. Non-negotiable build rules

The development agent must follow these rules throughout the project.

## 2.1 Engine and technology

-   Use **Godot 4.x**.
-   Use **GDScript** as the primary game and application scripting
    language.
-   Target Android first.
-   Do not silently continue or fall back to the old Kotlin/Jetpack
    Compose application.
-   Do not build the new runtime in Unity, Unreal Engine, Flutter, React
    Native, or a web framework.
-   Keep any old Kotlin project as a reference/migration source until
    its required assets and behaviors have been accounted for.
-   Do not delete old project files or assets before confirming that
    they are no longer needed.
-   Keep the Godot project clearly separated from the legacy Android
    project if both must remain in the repository.
-   Record the exact Godot version and any Android plugin versions used.

## 2.2 UI and UX reference rules

The developer will receive screen recordings and screenshots of the
existing game's UI and UX.

**Those recordings and screenshots are the primary visual and behavioral
reference.**

The developer must:

-   Watch every supplied recording fully before implementing the
    relevant screens.
-   Inspect the recordings frame by frame when needed to understand
    transitions, timing, gestures, animations, and screen states.
-   Use the supplied material to identify screen layout, spacing,
    typography, colors, icons, image treatment, navigation, overlays,
    transitions, and interaction behavior.
-   Reproduce the existing visual language and user experience as
    faithfully as practical in Godot.
-   Preserve the existing screen structure, navigation model,
    interaction flow, and visual personality.
-   Recreate animations and transitions shown in the reference instead
    of replacing them with static screens.
-   Match mobile proportions and Android safe areas. The result must be
    designed for a phone screen, not a desktop mock-up.
-   Test touch targets, scrolling, keyboard behavior, and screen
    transitions on an Android-sized viewport.
-   Ask for clarification when a recording does not reveal a behavior
    clearly. Do not invent a major interaction and present it as
    approved.
-   Maintain a reference checklist mapping each observed screen and
    interaction to its Godot implementation.

The developer must **not**:

-   Redesign the UI.
-   Replace the existing style with a generic game template.
-   create a desktop-first interface and squeeze it into a phone.
-   Add new decorative panels, menus, buttons, tabs, cards, or
    navigation systems without a requirement.
-   Remove existing animations or interaction details merely to make
    implementation easier.
-   invent a new color palette, typography system, or visual identity.
-   Add UI for episode authoring, episode uploading, or content
    publishing inside the game.
-   Treat the recordings as loose inspiration. They are implementation
    references.

If an existing UI behavior cannot be reproduced exactly because of a
Godot or Android limitation, document the limitation and propose the
closest faithful implementation before changing the experience.

## 2.3 Architecture and content rules

-   Keep engine code separate from episode content.
-   Do not hardcode character names, story text, episode-specific IDs,
    evidence, puzzles, media filenames, or story outcomes into reusable
    engine logic.
-   Do not make the engine depend on one sample story.
-   All episode-specific content must be loaded from a validated episode
    package.
-   Keep player progress separate from downloaded episode files.
-   Keep the episode schema versioned and extensible.
-   Validate downloaded content before making it the active playable
    version.
-   Never destroy a previously working episode version or player save
    because an update failed.
-   No fake success states. Clearly label features that are implemented,
    partially implemented, mocked, or not tested.

## 2.4 Development discipline

-   Work in small, verifiable stages.
-   Before implementing a major system, state its purpose, dependencies,
    files, and acceptance tests.
-   Do not claim a build or feature works unless it has actually been
    run and verified in the available environment.
-   Do not hide environment limitations.
-   Do not generate large amounts of disconnected placeholder code and
    call the project complete.
-   Keep a current implementation checklist and a known-issues list.
-   Prefer reusable systems over one-off story-specific code.
-   Do not change an approved requirement without explaining why and
    receiving approval.

------------------------------------------------------------------------

# 3. Engine selection and technical direction

## 3.1 Required engine: Godot 4

Use Godot 4 with GDScript.

Reasons:

-   Suitable for a 2D, interface-driven interactive story game.
-   Lightweight compared with a full 3D engine.
-   Good fit for Android deployment and touch-driven screens.
-   Scene and node system supports modular screens and reusable
    components.
-   GDScript is practical for a data-driven runtime.
-   Open-source and does not require a paid engine subscription for this
    project.

Do not introduce 3D systems unless a future approved feature requires
them.

## 3.2 Renderer

Start with the Godot Mobile renderer if the target devices support it
reliably. Use Compatibility renderer if testing shows better
compatibility or stability on the target Android device range.

The game should prioritize:

-   stable frame pacing;
-   low memory use;
-   quick screen transitions;
-   efficient image and video handling;
-   reliable operation on mid-range Android devices.

Do not chase visual effects that harm performance or differ from the
supplied reference.

## 3.3 Android media playback

The game needs real audio and video playback, including video-call
footage and other episode media.

Do not treat a static image plus a fake timer as completed video
playback.

Godot's built-in video support may not provide the required MP4
H.264/AAC playback path on Android. The preferred direction is:

-   Android **Media3 / ExoPlayer** for hardware-decoded MP4 playback;
-   a small, modular Godot Android plugin bridge;
-   a GDScript-facing media service API so the rest of the game does not
    depend directly on plugin internals.

Keep the playback service replaceable. If the plugin approach proves
unsuitable, test an alternative before restructuring the entire game.

Prototype MP4 playback on a real Android device early, before building
all call and video features around it.

Audio playback should also be tested on actual Android hardware,
including pause/resume, app backgrounding, interruption, and audio focus
behavior.

------------------------------------------------------------------------

# 4. Product architecture

The game consists of five major layers.

1.  **Presentation layer:** Existing screens and interactions recreated
    in Godot.
2.  **Game runtime layer:** Executes story nodes, choices, conditions,
    events, and state changes.
3.  **Episode content layer:** Downloaded episode packages containing
    story data and media references.
4.  **Persistence layer:** Stores player profile, preferences, progress,
    and episode save slots.
5.  **Backend and delivery layer:** Provides episode catalog, manifests,
    package files, media files, and optional account/cloud
    synchronization.

The presentation layer must not contain story-specific logic. The
episode runtime must not know the details of individual UI scenes. The
backend must not be required for an already downloaded episode to
continue playing.

## 4.1 Suggested project structure

Use a clean, documented structure similar to the following. The exact
names may change if Godot conventions or implementation needs justify
it, but responsibilities must remain separated.

``` text
NIGHTWIRE/
├── project.godot
├── export_presets.cfg
├── README.md
├── CHANGELOG.md
├── IMPLEMENTATION_STATUS.md
├── ARCHITECTURE.md
├── UI_REFERENCE_CHECKLIST.md
│
├── autoloads/
│   ├── event_bus.gd
│   ├── episode_catalog_manager.gd
│   ├── media_cache_manager.gd
│   ├── episode_runtime.gd
│   ├── save_manager.gd
│   └── media_playback_service.gd
│
├── engine/
│   ├── episode_schema.gd
│   ├── episode_parser.gd
│   ├── episode_verifier.gd
│   ├── condition_evaluator.gd
│   ├── effect_executor.gd
│   ├── story_graph.gd
│   ├── minigame_registry.gd
│   └── compatibility_manager.gd
│
├── backend/
│   ├── api_client.gd
│   ├── episode_repository.gd
│   └── sync_repository.gd
│
├── media/
│   ├── media_provider.gd
│   └── android_media_bridge.gd
│
├── ui/
│   ├── screens/
│   ├── components/
│   ├── overlays/
│   └── theme/
│
├── assets/
│   ├── fonts/
│   ├── icons/
│   ├── textures/
│   ├── audio/
│   └── generic/
│
├── tests/
│   ├── test_episode_verifier.gd
│   ├── test_episode_runtime.gd
│   ├── test_save_manager.gd
│   ├── test_condition_evaluator.gd
│   └── fixtures/
│
└── android/
    └── plugins/
```

Episode-specific portraits, backgrounds, voice recordings, videos, and
other story media should normally live in downloaded episode packages,
not in the engine's generic assets folder.

------------------------------------------------------------------------

# 5. Core reusable systems

## 5.1 Event bus

Create a central signal-based event bus for communication between
independent systems.

Potential signals:

-   `episode_ready`
-   `episode_load_started`
-   `episode_load_failed`
-   `runtime_updated`
-   `typing_state_changed`
-   `notification_pushed`
-   `call_state_changed`
-   `media_playback_started`
-   `media_playback_finished`
-   `media_playback_failed`
-   `media_cached`
-   `save_updated`
-   `save_synced`
-   `error_reported`

Signals should communicate events, not become a substitute for clear
ownership of data.

## 5.2 Episode catalog manager

Responsibilities:

-   Fetch the available episode catalog from the backend.
-   Display episode metadata to the existing game UI.
-   Check installed and available versions.
-   Retrieve episode manifests.
-   Download episode data and media.
-   Verify package hashes.
-   Stage updates safely.
-   Activate a new package only after validation succeeds.
-   Retain the previous valid version until the new version is confirmed
    usable.
-   Support retry and interrupted-download recovery.
-   Work gracefully when offline.

## 5.3 Media cache manager

Responsibilities:

-   Download episode media.
-   Store it under app-private storage.
-   Verify hashes where supplied.
-   Track media metadata and cache status.
-   Load cached files when offline.
-   Avoid downloading the same asset repeatedly.
-   Handle interrupted downloads safely.
-   Support storage cleanup without deleting assets used by active or
    saved episodes.

Suggested storage layout:

``` text
user://
├── episodes/
│   └── <episode_id>/
│       ├── versions/
│       │   └── <version>/
│       │       ├── episode.json
│       │       ├── manifest.json
│       │       └── media/
│       └── active_version
│
├── saves/
│   ├── player_profile.json
│   └── episodes/
│       └── <episode_id>/
│           └── <save_slot>.json
│
├── cache/
└── logs/
```

Use safe file writes and temporary `.part` files for downloads. Verify
completed files before activation.

## 5.4 Episode parser and verifier

The game must include a **programmatic EpisodeVerifier**. This is an
internal engine component, not an episode-authoring screen.

Validate at minimum:

-   JSON syntax;
-   required top-level structure;
-   supported schema version;
-   minimum compatible engine version;
-   required fields and data types;
-   unique IDs;
-   valid references between characters, chats, messages, media,
    evidence, nodes, puzzles, and achievements;
-   valid media paths and file references;
-   supported node and event types;
-   valid condition and effect expressions;
-   choice destinations;
-   graph reachability;
-   invalid or accidental automatic-node cycles;
-   unsupported features;
-   package manifest and hash consistency.

Return useful structured errors that identify the relevant object and
field. Do not merely return `invalid episode`.

Validation must happen before the package is activated.

## 5.5 Episode runtime

The runtime executes episode content without embedding the story itself.

It should support:

-   automatic story nodes;
-   player-blocking nodes;
-   timed message delivery;
-   typing delays and typing indicators;
-   message choices;
-   conditions;
-   state effects;
-   branching;
-   flags;
-   trust and relationship variables;
-   evidence collection;
-   puzzle outcomes;
-   calls and redial behavior;
-   notifications;
-   unlockable profiles and media;
-   achievements;
-   episode completion and endings;
-   deterministic replay from saved choice history.

The runtime should expose clean APIs and signals to the UI. UI scenes
should not manually interpret the episode JSON.

## 5.6 Condition evaluator and effect executor

Conditions determine whether an event, message, choice, profile detail,
evidence item, or branch is available.

Support a documented, safe expression grammar. Example concepts:

-   flag is true or false;
-   player has evidence;
-   relationship or trust score meets a threshold;
-   a previous choice was selected;
-   a puzzle is solved;
-   a chapter or objective is complete;
-   multiple conditions combined with AND / OR / NOT.

Effects update episode state. Example concepts:

-   set or clear a flag;
-   add or remove evidence;
-   change trust or relationship values;
-   unlock a profile or gallery item;
-   award a currency or achievement;
-   mark an objective complete;
-   move the story to a node.

Do not use arbitrary code execution from episode JSON. Episode packages
are data, not executable scripts.

## 5.7 Minigame registry

Create a registry of reusable minigame types. Episodes should configure
supported minigames through data.

Initial candidates:

-   four-digit code/decryptor;
-   clue matching;
-   evidence ordering;
-   simple pattern or sequence puzzles;
-   timed decision;
-   branching investigation task.

Do not hardcode one episode's answer or puzzle layout into the engine.
Make puzzle configuration and outcomes data-driven.

New minigame types may require an engine update. New configurations of
existing minigames should not.

------------------------------------------------------------------------

# 6. Episode package and schema design

## 6.1 Episode package principle

An episode is an independent content package. It contains story data,
metadata, and references to its own media.

The schema must be versioned and extensible. Do not treat an early
schema version as permanent or assume every future episode will have
exactly the same fields.

A package should contain:

-   episode metadata;
-   schema and compatibility information;
-   characters and profiles;
-   conversations and chat groups;
-   messages and message events;
-   choices and branches;
-   media manifest;
-   evidence and investigation content;
-   puzzle/minigame configurations;
-   notifications;
-   achievements and unlockables;
-   story graph and endings.

A manifest should describe package version, file list, sizes, hashes,
and media metadata. Keep package content and large media files separable
so media can be downloaded and cached efficiently.

## 6.2 Character profiles

Each character may define:

-   stable character ID;
-   display name;
-   hidden or revealable name;
-   avatar;
-   profile banner or background;
-   status quote;
-   biography/details;
-   gallery items;
-   unlock conditions;
-   relationship or trust state if relevant;
-   associated chat IDs;
-   optional voice/call identity settings.

The engine must support any number of characters within reasonable
device limits. Do not hardcode a fixed cast.

Character profile screens should follow the supplied UI recordings,
including the banner, avatar placement, revealable details, gallery, and
lightbox behavior where shown.

## 6.3 Messaging and group conversations

Support:

-   one-to-one chats;
-   group chats;
-   sender identity;
-   text messages;
-   image messages;
-   audio/voice-note messages;
-   system messages;
-   typing indicators;
-   configurable typing speed and pauses;
-   timed delivery;
-   unread counts and badges;
-   read state;
-   message choices;
-   attachments and media viewers;
-   conversation history and saved state.

Chat content must be episode-defined. Do not put sample story dialogue
in engine code.

## 6.4 Calls and communication

Support the communication types required by episode content and the
reference UI:

-   incoming voice calls;
-   outgoing voice calls;
-   incoming video calls;
-   outgoing video calls if required by the reference;
-   call decline and accept;
-   ringing state;
-   live call duration;
-   mute state;
-   call log;
-   voice notes;
-   timed subtitles;
-   configurable redial behavior;
-   call-related choices and story events.

Call behavior must be driven by episode data where appropriate,
including redial delay, maximum retries, media references, and subtitle
timing.

Video calls must play actual supplied video when the episode provides
it. A static background and timer are not a substitute for video
playback.

## 6.5 Evidence and investigation

Support:

-   evidence list and evidence board;
-   categories and clue tags;
-   summaries and notes;
-   image/audio/video attachments;
-   evidence detail inspector;
-   evidence unlock conditions;
-   evidence-based choices and branches;
-   progress indicators;
-   investigation objectives.

Evidence content and availability must be defined by the episode.

## 6.6 Notifications and in-game apps

Support episode-configurable in-game apps and tools. Do not hardcode a
fixed set of story apps if different episodes may need different tools.

Support:

-   in-game notifications;
-   notification history where required;
-   app/tool availability;
-   unread indicators;
-   app-specific content and interactions;
-   deep links into chats, evidence, profiles, or other screens.

The episode determines which supported apps appear and what content they
contain. The engine provides the reusable functionality.

## 6.7 Achievements, player profile, and customization

Where present in the approved UI reference, support:

-   player profile;
-   player display name and avatar;
-   bio;
-   level and awards;
-   achievements;
-   customization such as avatar, frame, or background;
-   currencies and shop;
-   preferences and settings.

Do not invent monetization or add purchase flows without explicit
product approval. If currencies or shop features exist in the reference,
preserve their intended behavior and keep their data separate from
episode story state.

------------------------------------------------------------------------

# 7. Player saves and progress

Player progress must survive app restarts, episode updates, and offline
use.

Store at least:

-   player profile and preferences;
-   active episode and version;
-   current story node;
-   message delivery/read state where relevant;
-   selected choices and choice history;
-   flags and variables;
-   trust and relationship values;
-   collected evidence;
-   puzzle progress and results;
-   unlocked characters, profiles, and gallery items;
-   achievements;
-   episode completion and ending state;
-   timestamps and save format version.

## 7.1 Save compatibility

-   Save data must be versioned.
-   Episode package updates must not overwrite player saves.
-   If an episode update changes content IDs, provide a migration
    strategy or retain compatibility aliases.
-   Do not silently reset progress after an update.
-   Write saves atomically to avoid corruption.
-   Keep backup or recovery behavior for the previous valid save.
-   Support multiple save slots if the product design requires them.
-   Deterministic replay should use saved choices and state, not random
    uncontrolled outcomes.

## 7.2 Guest and account behavior

-   Guest/local mode must work without an account.
-   The game should be usable offline after episode download.
-   Optional sign-in can enable cloud synchronization.
-   Cloud sync must not be required to play.
-   Resolve sync conflicts deliberately. Do not blindly overwrite a
    newer local save with an older remote save.
-   Do not block the player from accessing locally saved progress
    because the backend is unavailable.

------------------------------------------------------------------------

# 8. Backend and episode delivery

The backend is responsible for publishing and serving episode packages.
The game is responsible for discovering, downloading, validating,
caching, and playing them.

The game must not contain an episode upload or publishing workflow.

## 8.1 Suggested API responsibilities

The exact backend contract will be supplied or finalized separately. A
possible API shape is:

``` text
GET /v1/episodes
GET /v1/episodes/{episode_id}/manifest
GET /v1/episodes/{episode_id}/versions/{version}/episode.json
GET /v1/episodes/{episode_id}/media/{asset_path}
```

Optional account and sync endpoints may include:

``` text
POST /v1/auth/...
GET  /v1/player/profile
PUT  /v1/player/profile
GET  /v1/player/saves/{episode_id}
PUT  /v1/player/saves/{episode_id}
```

Do not assume these endpoints exist. Confirm the actual backend contract
before implementing network calls.

## 8.2 Safe episode update sequence

1.  Fetch the episode catalog.
2.  Compare available and installed versions.
3.  Fetch the selected episode manifest.
4.  Check engine/schema compatibility.
5.  Download the package into a staging directory.
6.  Download required media or schedule media downloads according to the
    package policy.
7.  Verify file sizes and hashes.
8.  Run EpisodeVerifier.
9.  Confirm required media is available according to the episode's
    offline policy.
10. Atomically activate the new package.
11. Retain the previous valid version until activation and basic load
    checks succeed.
12. Keep player saves untouched.

If any step fails, keep the previous playable version and show a useful
error or retry option.

## 8.3 Offline behavior

After an episode is downloaded and its required assets are cached:

-   the player can launch it without a network connection;
-   story progression and saves continue locally;
-   media plays from cache;
-   temporary network failures do not erase progress;
-   catalog refresh and cloud sync can wait until connectivity returns.

Clearly distinguish between required media and optional media in the
manifest.

------------------------------------------------------------------------

# 9. UI and UX implementation from supplied videos

This section is mandatory.

The developer will send screen recordings and screenshots showing the
current game experience. The implementation must be derived from those
materials.

## 9.1 Reference analysis workflow

Before building a screen:

1.  Watch the relevant recording from beginning to end.
2.  Identify every screen state and transition.
3.  Record visible layout and component hierarchy.
4.  Note typography, colors, spacing, corner radii, shadows, image
    crops, and icon style.
5.  Identify gestures, taps, scroll behavior, keyboard behavior, and
    back navigation.
6.  Note animation duration, easing, delays, and repeated/looping
    behavior where observable.
7.  Record empty, loading, unread, locked, revealed, active, and
    completed states where present.
8.  Create or update `UI_REFERENCE_CHECKLIST.md`.
9.  Implement the screen in Godot.
10. Compare the implementation against the reference recording.
11. Fix visible and behavioral mismatches before marking the screen
    complete.

## 9.2 Screen-by-screen mapping

Create a table in `UI_REFERENCE_CHECKLIST.md` with:

-   screen name;
-   reference video/screenshot filename;
-   relevant timestamp or frame range;
-   observed behavior;
-   Godot scene/file;
-   implementation status;
-   differences or unresolved questions;
-   device test status.

Do not claim UI parity based only on a screenshot if the original
recording shows animations or interactions.

## 9.3 Mobile-first requirements

-   Design for portrait Android use unless the supplied reference
    explicitly shows otherwise.
-   Respect status bar, navigation bar, display cutouts, and safe areas.
-   Keep important controls reachable and touch-friendly.
-   Reproduce keyboard and text-input behavior.
-   Verify scrolling and nested scrolling.
-   Verify that dialogs, profile overlays, media viewers, and call
    screens fit the phone viewport.
-   Avoid desktop-style windows, sidebars, and oversized panels unless
    they are present in the reference.

------------------------------------------------------------------------

# 10. Migration from the existing project

The existing project is a Kotlin + Jetpack Compose Android application.
It is a reference source, not the target implementation.

Migration must be deliberate.

## 10.1 Inventory before migration

Inventory:

-   all screens;
-   navigation flows;
-   reusable components;
-   animations and transitions;
-   fonts and visual assets;
-   generic icons and textures;
-   sound effects;
-   story-independent logic;
-   story-specific sample content;
-   save format and player state;
-   permissions and Android integrations.

Create a migration matrix showing each feature as:

-   preserve;
-   rebuild in Godot;
-   replace with a Godot-native system;
-   implement through Android plugin;
-   exclude from final game.

## 10.2 Do not migrate episode authoring UI

Exclude from the player-facing NIGHTWIRE game:

-   EpisodeStudioScreen;
-   JSON file picker or paste interface;
-   in-game episode verifier screen;
-   episode authoring plan modal;
-   episode upload/publishing tools.

The engine must still have an internal programmatic EpisodeVerifier.
Removing the authoring UI does not mean removing validation.

## 10.3 Remove old story-specific defaults

Do not carry over hardcoded sample-story details as engine defaults.
Examples of unwanted hardcoding include:

-   sample character names;
-   sample passcodes;
-   sample character portraits;
-   story-specific text and dialogue;
-   sample evidence and puzzle answers.

These belong in episode data or test fixtures only.

------------------------------------------------------------------------

# 11. Security, reliability, and data handling

-   Treat downloaded episode packages as untrusted data.
-   Never execute code contained in an episode package.
-   Validate all IDs, paths, references, expressions, and media types.
-   Prevent path traversal and unsafe file writes.
-   Restrict downloads and storage to app-private locations.
-   Use HTTPS for backend communication.
-   Verify package hashes when provided.
-   Do not store passwords or sensitive authentication tokens in plain
    text.
-   Handle expired sessions and network errors safely.
-   Do not expose internal file paths or stack traces to players.
-   Keep useful diagnostic logs without collecting unnecessary personal
    information.
-   Make account/cloud sync optional unless a future approved
    requirement changes this.

------------------------------------------------------------------------

# 12. Performance and Android compatibility

Test on real Android devices, not only in the editor.

Priorities:

-   fast cold start;
-   low memory use;
-   smooth scrolling;
-   responsive transitions;
-   efficient image decoding and caching;
-   no repeated large media downloads;
-   stable audio/video playback;
-   correct pause/resume behavior;
-   safe handling of app backgrounding;
-   recovery after interrupted downloads;
-   correct keyboard and safe-area behavior.

Use sensible image sizes and compression. Avoid loading every episode
image and video into memory at once.

The project should define minimum Android version and target SDK based
on the actual Godot version and plugin requirements. Do not invent
compatibility claims without testing.

------------------------------------------------------------------------

# 13. Testing strategy

Testing must cover the engine independently of any one episode.

## 13.1 Unit tests

At minimum:

-   JSON parsing;
-   schema validation;
-   duplicate ID detection;
-   cross-reference validation;
-   condition evaluation;
-   effect execution;
-   story graph traversal;
-   automatic-node cycle detection;
-   choice resolution;
-   save/load round trip;
-   save migration;
-   media manifest validation;
-   package hash verification.

## 13.2 Integration tests

Test:

-   catalog fetch;
-   manifest fetch;
-   interrupted downloads;
-   retry and resume;
-   corrupted package rejection;
-   invalid episode rejection;
-   safe package activation;
-   rollback to previous version;
-   offline episode launch;
-   media cache reads;
-   save preservation after episode update;
-   optional cloud sync and conflict handling.

## 13.3 UI tests and manual checks

For every screen shown in the reference recordings:

-   compare layout against reference;
-   verify all visible interactions;
-   verify animations and transitions;
-   verify navigation and back behavior;
-   verify loading, empty, locked, and error states;
-   verify touch behavior on a real Android device;
-   verify screen resizing and safe areas.

## 13.4 Sample episodes

Use fictional test episodes only as test fixtures and demonstrations.
They must not become hardcoded engine content.

Create at least one small test episode that exercises:

-   multiple characters;
-   character profiles;
-   direct and group chats;
-   message timing and typing;
-   image and audio messages;
-   a voice call;
-   a video playback test;
-   notifications;
-   evidence collection;
-   a puzzle;
-   conditional choices;
-   branching;
-   at least two possible endings;
-   save/load and replay.

A test episode should be deliberately small enough to diagnose engine
bugs.

------------------------------------------------------------------------

# 14. Development phases and acceptance criteria

Build in the following order. Do not skip ahead and claim the whole game
is complete.

## Phase 0: Reference and project audit

Tasks:

-   inspect all supplied videos and screenshots;
-   inventory the old project;
-   document screens, navigation, animations, and interactions;
-   confirm Godot version and Android export constraints;
-   confirm available backend API contract;
-   create architecture and migration documents.

Acceptance:

-   UI reference checklist exists;
-   migration matrix exists;
-   project structure is agreed;
-   technical risks are documented;
-   no UI redesign has been introduced.

## Phase 1: Godot foundation

Tasks:

-   create the Godot 4 project;
-   configure portrait Android viewport and safe areas;
-   establish theme and reusable UI foundations from the reference;
-   create event bus and application navigation foundation;
-   establish logging and error reporting;
-   keep project separate from legacy Kotlin code.

Acceptance:

-   project opens in the intended Godot version;
-   base scene runs;
-   mobile layout behaves correctly;
-   no legacy Kotlin fallback has been introduced.

## Phase 2: Episode format and verifier

Tasks:

-   define versioned episode schema;
-   implement parser;
-   implement EpisodeVerifier;
-   validate IDs, references, graph, conditions, effects, and media
    manifest;
-   create test fixtures.

Acceptance:

-   valid fixture passes;
-   malformed fixture fails with useful diagnostics;
-   unsupported schema is rejected clearly;
-   no episode-authoring UI exists in the game.

## Phase 3: Episode runtime

Tasks:

-   implement story graph;
-   implement automatic and blocking nodes;
-   implement condition evaluator and effect executor;
-   implement choices, flags, variables, and deterministic state;
-   expose runtime signals to UI.

Acceptance:

-   test episode progresses through branches correctly;
-   conditions and effects behave deterministically;
-   invalid destinations cannot crash the runtime.

## Phase 4: Persistence

Tasks:

-   implement player profile;
-   implement per-episode save slots;
-   implement atomic writes and backups;
-   implement versioned save format;
-   preserve progress across episode updates.

Acceptance:

-   app restart restores correct progress;
-   corrupted save can recover or report a useful error;
-   updating an episode does not reset progress.

## Phase 5: UI migration and screen implementation

Tasks:

-   implement screens according to supplied recordings;
-   reproduce navigation, components, animations, and interaction
    states;
-   connect screens to engine APIs;
-   keep story data out of UI scenes.

Acceptance:

-   every reference screen has a checklist entry;
-   screen interactions work;
-   visual differences are documented;
-   no unapproved redesign exists.

## Phase 6: Messaging and character systems

Tasks:

-   character profiles;
-   DM and group chat;
-   message types;
-   typing and timed delivery;
-   unread states;
-   galleries and unlocks.

Acceptance:

-   all content is loaded from episode data;
-   multiple test casts work without code changes;
-   profile and chat state persists correctly.

## Phase 7: Calls and media

Tasks:

-   audio playback;
-   voice notes;
-   incoming/outgoing calls;
-   call states and logs;
-   real MP4 video playback through Android Media3/ExoPlayer bridge;
-   timed subtitles and media synchronization.

Acceptance:

-   actual audio and video files play on a physical Android device;
-   pause/resume and interruption behavior is handled;
-   call events connect to story runtime;
-   no fake video implementation is presented as complete.

## Phase 8: Investigation and minigames

Tasks:

-   evidence board;
-   evidence inspector;
-   configurable in-game tools/apps;
-   reusable minigame registry;
-   puzzle state and outcomes.

Acceptance:

-   two different test episodes can configure different investigation
    content without engine code changes;
-   evidence and puzzle outcomes save correctly.

## Phase 9: Backend and episode delivery

Tasks:

-   catalog integration;
-   manifest retrieval;
-   package and media download;
-   hash verification;
-   staging and atomic activation;
-   retry and offline support.

Acceptance:

-   a new episode can be discovered and downloaded;
-   invalid updates do not replace the working version;
-   downloaded episodes launch offline;
-   no app update is needed for new content using existing engine
    features.

## Phase 10: Full Android testing and release preparation

Tasks:

-   export Android build;
-   test on real devices;
-   test low-memory and interrupted-network scenarios;
-   test media playback;
-   test saves and offline mode;
-   fix critical bugs;
-   prepare release and test documentation.

Acceptance:

-   installable Android build is produced and tested;
-   known limitations are documented;
-   core acceptance tests pass;
-   release notes and implementation status are current.

------------------------------------------------------------------------

# 15. Environment limitations and honesty requirements

The current AI development workspace may be able to author Godot project
files but may not contain the Godot editor, GDScript runtime, or Android
export templates.

If the environment cannot build or run a Godot Android APK:

-   still create the actual Godot project files;
-   do not switch back to Kotlin just to satisfy an available Android
    build command;
-   do not claim the Godot project was compiled or tested;
-   mark code as authored but not executed;
-   identify exactly what requires external Godot editor/export testing;
-   provide clear steps for opening and exporting the project in Godot
    4;
-   keep the project organized so it can be exported externally later.

The absence of an export tool is an environment limitation, not
permission to change the selected engine.

------------------------------------------------------------------------

# 16. Required project documentation

Maintain these documents:

-   `README.md`: project overview and how to open it.
-   `ARCHITECTURE.md`: systems, responsibilities, data flow, and
    dependencies.
-   `IMPLEMENTATION_STATUS.md`: completed, partial, untested, blocked,
    and planned work.
-   `UI_REFERENCE_CHECKLIST.md`: mapping from supplied
    videos/screenshots to implemented screens.
-   `EPISODE_FORMAT.md`: schema, fields, node types, conditions,
    effects, media manifest, and compatibility rules.
-   `BACKEND_API.md`: confirmed API contract and authentication
    behavior.
-   `ANDROID_BUILD.md`: Godot version, plugins, export setup, signing,
    and known limitations.
-   `TEST_PLAN.md`: unit, integration, UI, and device test cases.
-   `CHANGELOG.md`: meaningful project changes.

Documentation must describe what is actually implemented, not what the
developer hopes to implement later.

------------------------------------------------------------------------

# 17. Definition of done

NIGHTWIRE is not complete merely because the project opens or a few
screens look convincing.

The core product is ready for a serious test release only when:

-   it is a real Godot 4 project using GDScript;
-   the Android build can be exported and installed;
-   the existing UI/UX has been faithfully recreated from the supplied
    reference videos;
-   screens are connected to a reusable episode runtime;
-   the game can load independent episode packages;
-   the episode verifier rejects malformed or incompatible packages;
-   characters, profiles, chats, calls, media, evidence, puzzles,
    choices, and endings are data-driven;
-   actual audio and video playback works on Android hardware;
-   downloaded episodes can be played offline;
-   player progress survives restarts and episode updates;
-   failed downloads or updates do not destroy the last working episode;
-   a second test episode can use the same engine without story-specific
    code changes;
-   known limitations and untested areas are clearly documented.

------------------------------------------------------------------------

# 18. Final instruction to the development agent

Build **NIGHTWIRE**, not a generic demo and not a redesigned
interpretation of the old app.

Use **Godot 4 + GDScript**. Android is the target platform. The game is
a reusable episode player. The external backend delivers episode
packages. The engine validates, downloads, caches, runs, and saves them.

The supplied videos and screenshots define the expected UI and UX. Study
them carefully and reproduce their screens, interactions, transitions,
and animations. Do not redesign the interface or invent a new visual
system.

Do not put episode upload, authoring, or publishing tools inside the
game. Keep only the internal programmatic verifier required to protect
the runtime.

Keep story content out of engine code. Keep player saves separate from
episode packages. Preserve progress across updates. Make offline play
reliable. Use real Android media playback for MP4 video and audio.

Work in small stages, test each system, and report honestly what is
complete, what is only authored, what is untested, and what is blocked
by the current environment.

**First action:** inspect all supplied UI/UX recordings and screenshots,
audit the existing project, and produce the reference checklist,
migration matrix, final architecture, and phased implementation
checklist. Do not begin a UI redesign. Do not silently change the
engine. Do not start by generating a large pile of unverified code.
