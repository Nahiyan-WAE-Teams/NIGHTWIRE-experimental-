class_name CompatibilityManager
extends RefCounted
## Validates episode schema_version and min_engine_version against the running engine.


static func parse_semver(version: String) -> Dictionary:
	var clean := version.strip_edges()
	var parts := clean.split(".")
	if parts.size() < 2 or parts.size() > 3:
		return {"ok": false, "error": "Invalid semantic version '%s'" % version}
	var nums: Array[int] = []
	for part in parts:
		if not part.is_valid_int():
			return {"ok": false, "error": "Non-numeric version segment '%s' in '%s'" % [part, version]}
		var val := part.to_int()
		if val < 0:
			return {"ok": false, "error": "Negative version segment in '%s'" % version}
		nums.append(val)
	while nums.size() < 3:
		nums.append(0)
	return {
		"ok": true,
		"major": nums[0],
		"minor": nums[1],
		"patch": nums[2],
	}


static func compare_semver(a: String, b: String) -> int:
	var pa := parse_semver(a)
	var pb := parse_semver(b)
	if not pa.get("ok", false) or not pb.get("ok", false):
		return 0
	for key in ["major", "minor", "patch"]:
		var va: int = pa[key]
		var vb: int = pb[key]
		if va < vb:
			return -1
		if va > vb:
			return 1
	return 0


static func is_schema_supported(schema_version: String) -> bool:
	return EpisodeSchema.SUPPORTED_SCHEMA_VERSIONS.has(schema_version)


static func is_engine_compatible(min_engine_version: String) -> Dictionary:
	var parsed := parse_semver(min_engine_version)
	if not parsed.get("ok", false):
		return {"ok": false, "error": parsed.get("error", "Invalid min_engine_version")}
	if compare_semver(EpisodeSchema.ENGINE_VERSION, min_engine_version) < 0:
		return {
			"ok": false,
			"error": "Requires engine >= %s (current engine is %s)" % [min_engine_version, EpisodeSchema.ENGINE_VERSION],
		}
	return {"ok": true}


static func check_manifest_compatibility(manifest: Dictionary) -> Dictionary:
	var schema_ver := str(manifest.get("schema_version", ""))
	if not is_schema_supported(schema_ver):
		return {
			"ok": false,
			"field": "schema_version",
			"error": "Unsupported schema_version '%s'. Supported: %s" % [schema_ver, ", ".join(EpisodeSchema.SUPPORTED_SCHEMA_VERSIONS)],
		}
	var min_engine := str(manifest.get("min_engine_version", "0.1.0"))
	var eng_res := is_engine_compatible(min_engine)
	if not eng_res.get("ok", false):
		return {
			"ok": false,
			"field": "min_engine_version",
			"error": eng_res.get("error", "Incompatible engine version"),
		}
	return {"ok": true}
