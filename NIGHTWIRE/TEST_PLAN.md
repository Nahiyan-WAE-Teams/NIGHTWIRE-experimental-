# NIGHTWIRE — Test Plan

## 1. Automated GDScript Unit Tests (`res://tests/test_runner.tscn`)

*(Authored in GDScript; requires Godot 4.3+ to execute.)*

- **`test_episode_verifier.gd`**
  - Valid multi-cast fixture (`valid_minimal_episode`) passes with 0 errors.
  - Second independent valid fixture (`valid_alt_episode`) passes with 0 errors.
  - Malformed JSON fails with structured parse error.
  - Unsupported `schema_version` / incompatible `min_engine_version` fails cleanly.
  - Duplicate IDs (characters, chats, nodes) fail with object/field diagnostics.
  - Broken cross-references (missing sender, missing chat, missing media ID, missing choice destination) fail cleanly.
  - Path traversal (`../secret.png`, `/etc/passwd`, `res://hack`) is rejected.
  - Invalid condition / effect syntax is rejected.
  - Unreachable nodes and automatic-node cycles (`message_sequence -> message_sequence` without blocking) are detected.
- **`test_condition_evaluator.gd`**
  - Evaluates `flag()`, `has_evidence()`, `trust()`, `choice()`, `puzzle_solved()`, `objective_done()`, `var()`.
  - Supports `AND`, `OR`, `NOT`, parentheses, and numeric/equality comparisons.
  - Rejects malformed or unsafe expressions.
- **`test_episode_runtime.gd`**
  - Loads two distinct fixtures without story-specific code.
  - Executes automatic nodes, blocking choice prompts, conditions, trust/flag/evidence effects, call redials, minigames, and multiple endings.
  - Deterministic replay from saved choice history reproduces identical state.
- **`test_save_manager.gd`**
  - Save/load round trip preserves player profile, current node, choice history, flags, trust, evidence, and unlocked items.
  - Corrupted primary save recovers automatically from `.bak`.
  - Episode version update preserves existing player progress without wiping state.

## 2. Integration & Device Tests (Pending Phase 9–10 + Physical Android)

- Catalog & manifest fetch, `.part` interrupted download recovery, SHA-256 verification, atomic package activation, and rollback to previous valid version.
- Offline episode launch after download.
- Physical Android UI parity against all reference recordings, safe-area insets, audio focus/backgrounding, and Media3/ExoPlayer MP4 video playback.
