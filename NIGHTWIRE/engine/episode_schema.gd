class_name EpisodeSchema
extends RefCounted
## Central schema constants and untrusted-input path/ID sanitizers for NIGHTWIRE episodes.

const ENGINE_VERSION := "0.1.0"
const SUPPORTED_SCHEMA_VERSIONS: Array[String] = ["1.0"]

const OFFLINE_POLICIES: Array[String] = ["required_only", "all_media", "on_demand"]
const MEDIA_TYPES: Array[String] = ["image", "audio", "video"]
const CHAT_TYPES: Array[String] = ["direct", "group"]
const MESSAGE_TYPES: Array[String] = ["text", "image", "audio", "system"]
const CALL_TYPES: Array[String] = ["voice", "video"]
const CALL_DIRECTIONS: Array[String] = ["incoming", "outgoing"]
const NODE_TYPES: Array[String] = [
	"message_sequence",
	"choice_prompt",
	"call_event",
	"puzzle_gate",
	"branch",
	"ending",
]
const BLOCKING_NODE_TYPES: Array[String] = [
	"choice_prompt",
	"call_event",
	"puzzle_gate",
	"ending",
]
const MINIGAME_TYPES: Array[String] = [
	"code_decryptor",
	"clue_matching",
	"evidence_ordering",
	"sequence_pattern",
	"timed_decision",
	"branching_investigation",
]
const APP_TYPES: Array[String] = ["calls", "evidence", "gallery", "minigame", "custom_feed"]
const ACHIEVEMENT_SCOPES: Array[String] = ["episode", "general"]
const EFFECT_OPS: Array[String] = [
	"set_flag",
	"clear_flag",
	"add_evidence",
	"remove_evidence",
	"modify_trust",
	"set_var",
	"unlock_profile",
	"unlock_gallery",
	"unlock_chat",
	"unlock_app",
	"complete_objective",
	"award_achievement",
	"award_currency",
	"push_notification",
	"goto_node",
]


static func is_valid_id(id_str: Variant) -> bool:
	if typeof(id_str) != TYPE_STRING:
		return false
	var s: String = id_str
	if s.is_empty() or s.length() > 128:
		return false
	for i in s.length():
		var code := s.unicode_at(i)
		var is_alpha := (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
		var is_digit := code >= 48 and code <= 57
		var is_punct := code == 95 or code == 45 or code == 46 # _ - .
		if not (is_alpha or is_digit or is_punct):
			return false
	return true


static func is_safe_relative_path(path_val: Variant) -> bool:
	if typeof(path_val) != TYPE_STRING:
		return false
	var p: String = path_val
	if p.is_empty() or p.length() > 260:
		return false
	if p.begins_with("/") or p.begins_with("\\"):
		return false
	if p.contains("\\") or p.contains(":") or p.contains("\u0000"):
		return false
	if p.begins_with("res://") or p.begins_with("user://") or p.begins_with("file://"):
		return false
	var segments := p.split("/", false)
	if segments.is_empty():
		return false
	for seg in segments:
		if seg == ".." or seg == "." or seg.is_empty():
			return false
	return true
