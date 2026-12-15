class_name EpisodeRepository
extends RefCounted
## Repository boundary for fetching episode catalog, manifests, and packages.
## Implementation of live network calls awaits confirmed backend endpoints (Phase 9).

var _api_client: ApiClient


func _init(api_client: ApiClient = null) -> void:
	_api_client = api_client


func is_online_delivery_configured() -> bool:
	return _api_client != null and _api_client.is_configured()
