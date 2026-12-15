# NIGHTWIRE — Episode Package Format Specification (`v1.0`)

An episode is an independent, untrusted data package delivered as `manifest.json` + `episode.json` + referenced `media/` assets. **No executable code is ever allowed in an episode package.**

---

## 1. Compatibility & Manifest (`manifest.json`)

```json
{
  "schema_version": "1.0",
  "episode_id": "ep_001",
  "version": "1.0.0",
  "min_engine_version": "0.1.0",
  "title": "Episode Title",
  "subtitle": "Optional Subtitle",
  "summary": "Catalog description",
  "offline_policy": "required_only",
  "episode_file": "episode.json",
  "episode_sha256": "<optional_hex>",
  "media": [
    {
      "id": "avatar_npc1",
      "path": "media/avatars/npc1.png",
      "type": "image",
      "required": true,
      "size_bytes": 12345,
      "sha256": "<optional_hex>"
    }
  ]
}
```

### Path Safety Rules
- All asset paths must be relative, POSIX-style, non-empty, and must **not** contain `..`, leading `/`, backslashes `\`, `res://`, `user://`, or null bytes.

---

## 2. Top-Level `episode.json` Structure

```json
{
  "schema_version": "1.0",
  "episode_id": "ep_001",
  "version": "1.0.0",
  "min_engine_version": "0.1.0",
  "start_node": "node_intro",
  "characters": {},
  "chats": {},
  "calls": {},
  "evidence": {},
  "puzzles": {},
  "apps": {},
  "achievements": {},
  "nodes": {}
}
```

---

## 3. Core Entities

- **Characters (`characters.<id>`):** `id`, `display_name`, `hidden_name`, `reveal_condition`, `avatar_media_id`, `banner_media_id`, `status_quote`, `details` (`[{label, value, condition}]`), `gallery` (`[{id, media_id, is_public, unlock_condition}]`), `initial_trust`, `chat_ids`.
- **Chats (`chats.<id>`):** `id`, `type` (`direct` | `group`), `title`, `participant_ids`, `avatar_media_id`, `initially_unlocked`, `initial_subtitle` (`New chat request` etc.), `is_online`.
- **Calls (`calls.<id>`):** `id`, `character_id`, `call_type` (`voice` | `video`), `direction` (`incoming` | `outgoing`), `audio_media_id`, `video_media_id`, `ring_media_id`, `subtitles` (`[{start_sec, end_sec, text}]`), `redial_delay_sec`, `max_redials`, `on_accept_node`, `on_decline_node`, `on_complete_node`, `on_max_decline_node`.
- **Evidence (`evidence.<id>`):** `id`, `title`, `category`, `tags`, `summary`, `notes`, `media_id`, `unlock_condition`.
- **Puzzles (`puzzles.<id>`):** `id`, `minigame_type` (`code_decryptor` | `clue_matching` | `evidence_ordering` | `sequence_pattern` | `timed_decision` | `branching_investigation`), `title`, `config` (type-specific JSON), `on_solve_effects`, `on_solve_node`, `on_fail_node`.
- **Apps (`apps.<id>`):** `id`, `app_type` (`calls` | `evidence` | `gallery` | `minigame` | `custom_feed`), `title`, `icon_media_id`, `initially_unlocked`, `deep_link_target`.
- **Achievements (`achievements.<id>`):** `id`, `title`, `description`, `scope` (`episode` | `general`), `reward_coins`, `reward_gems`.

---

## 4. Story Graph Nodes (`nodes.<id>`)

Supported `type` values:
1. **`message_sequence`** (automatic or delayed): Delivers `events` (`{chat_id, sender_id, message_type, text, media_id, typing_sec, delay_sec, condition, effects}`), then advances to `next_node` (if condition passes) or stops if `choices` are present.
2. **`choice_prompt`** (blocking): Waits for player selection in `chat_id` from `choices` (`[{id, text, condition, effects, next_node}]`).
3. **`call_event`** (blocking): Triggers `call_id` (incoming/outgoing voice/video call with redial state machine).
4. **`puzzle_gate`** (blocking): Presents `puzzle_id` via `MinigameRegistry`.
5. **`branch`** (automatic): Evaluates ordered `branches` (`[{condition, effects, next_node}]`) and optional `fallback_node`.
6. **`ending`** (terminal): Marks episode completion (`ending_id`, `title`, `summary`, `effects`).

---

## 5. Safe Condition & Effect Expressions

### Condition Grammar (`ConditionEvaluator`)
Supported boolean operators: `AND`, `OR`, `NOT`, parentheses `( ... )`.
Supported comparisons: `==`, `!=`, `>=`, `<=`, `>`, `<`.
Supported predicates/functions:
- `flag("flag_name")` -> bool
- `has_evidence("evidence_id")` -> bool
- `trust("character_id")` -> number
- `choice("choice_id")` -> bool
- `puzzle_solved("puzzle_id")` -> bool
- `objective_done("objective_id")` -> bool
- `var("var_name")` -> number/string/bool

### Structured Effects (`EffectExecutor`)
Array of effect objects:
- `{"op": "set_flag", "flag": "..."}` / `clear_flag`
- `{"op": "add_evidence", "evidence_id": "..."}` / `remove_evidence`
- `{"op": "modify_trust", "character_id": "...", "delta": 1}`
- `{"op": "set_var", "name": "...", "value": ...}`
- `{"op": "unlock_profile", "character_id": "..."}`
- `{"op": "unlock_gallery", "character_id": "...", "gallery_id": "..."}`
- `{"op": "unlock_chat", "chat_id": "..."}`
- `{"op": "unlock_app", "app_id": "..."}`
- `{"op": "complete_objective", "objective_id": "..."}`
- `{"op": "award_achievement", "achievement_id": "..."}`
- `{"op": "award_currency", "currency": "coins"|"gems", "amount": 10}`
- `{"op": "push_notification", "title": "...", "body": "...", "chat_id": "..."}`
