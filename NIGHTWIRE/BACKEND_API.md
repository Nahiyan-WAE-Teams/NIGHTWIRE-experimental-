# NIGHTWIRE — Backend API Contract

**Status:** Pending backend confirmation (per Specification Section 8.1).

`backend/api_client.gd`, `backend/episode_repository.gd`, and `backend/sync_repository.gd` define clean repository interfaces without hardcoding unverified production URLs or fabricating live responses.

---

## Expected Delivery Endpoints (To Be Confirmed)

```text
GET /v1/episodes
GET /v1/episodes/{episode_id}/manifest
GET /v1/episodes/{episode_id}/versions/{version}/episode.json
GET /v1/episodes/{episode_id}/media/{asset_path}
```

## Optional Account & Cloud Sync Endpoints (To Be Confirmed)

```text
POST /v1/auth/...
GET  /v1/player/profile
PUT  /v1/player/profile
GET  /v1/player/saves/{episode_id}
PUT  /v1/player/saves/{episode_id}
```

## Offline & Conflict Rules

- Guest/local play works without authentication or network access.
- Downloaded, verified episodes launch offline from `user://episodes/`.
- Cloud sync is optional and resolves conflicts by comparing save revision/timestamps without silently overwriting newer local progress with older remote saves.
