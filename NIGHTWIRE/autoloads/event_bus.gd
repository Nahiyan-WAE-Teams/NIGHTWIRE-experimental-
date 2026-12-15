extends Node
## Central signal bus decoupling runtime, persistence, media, delivery, and presentation layers.

# Episode loading & catalog lifecycle
signal episode_load_started(episode_id: String, version: String)
signal episode_ready(episode_id: String, version: String, metadata: Dictionary)
signal episode_load_failed(episode_id: String, reason: String)
signal catalog_updated(episodes: Array)
signal package_download_progress(episode_id: String, progress: float)

# Story runtime state & events
signal runtime_updated(snapshot: Dictionary)
signal message_delivered(chat_id: String, message: Dictionary)
signal choices_available(chat_id: String, choices: Array)
signal typing_state_changed(chat_id: String, character_id: String, is_typing: bool)
signal notification_pushed(payload: Dictionary)
signal evidence_unlocked(evidence_id: String, evidence_data: Dictionary)
signal objective_completed(objective_id: String)
signal puzzle_requested(puzzle_id: String, puzzle_config: Dictionary)
signal puzzle_completed(puzzle_id: String, solved: bool)
signal achievement_awarded(achievement_id: String, achievement_data: Dictionary)
signal episode_completed(ending_id: String, ending_data: Dictionary)

# Calls & media
signal call_state_changed(call_id: String, state: String, call_data: Dictionary)
signal subtitle_updated(text: String)
signal media_playback_started(media_id: String, media_type: String)
signal media_playback_finished(media_id: String, media_type: String)
signal media_playback_failed(media_id: String, reason: String)
signal media_cached(episode_id: String, media_id: String, local_path: String)

# Persistence & sync
signal save_updated(episode_id: String, slot_id: String)
signal save_synced(episode_id: String, slot_id: String)
signal player_profile_updated(profile: Dictionary)

# Error reporting (player-safe messages)
signal error_reported(context: String, user_message: String)
