class_name ApiClient
extends Node
## HTTPS REST client interface for episode delivery and optional cloud sync.
## Base URL and endpoints await Phase 9 backend contract confirmation.

var base_url: String = ""


func configure(endpoint_base_url: String) -> void:
	base_url = endpoint_base_url.strip_edges().trim_suffix("/")


func is_configured() -> bool:
	return base_url.begins_with("https://")
