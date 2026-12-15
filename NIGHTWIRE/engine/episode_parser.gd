class_name EpisodeParser
extends RefCounted
## Parses raw JSON episode and manifest files into validated Dictionary payloads.


static func parse_json_string(json_text: String, source_name: String = "json") -> Dictionary:
	var json := JSON.new()
	var err := json.parse(json_text)
	if err != OK:
		return {
			"ok": false,
			"error": {
				"code": "JSON_SYNTAX_ERROR",
				"object_type": source_name,
				"object_id": "",
				"field": "line_%d" % json.get_error_line(),
				"message": "JSON parse error in %s at line %d: %s" % [source_name, json.get_error_line(), json.get_error_message()],
			},
		}
	if typeof(json.data) != TYPE_DICTIONARY:
		return {
			"ok": false,
			"error": {
				"code": "INVALID_ROOT_TYPE",
				"object_type": source_name,
				"object_id": "",
				"field": "root",
				"message": "%s root must be a JSON object" % source_name,
			},
		}
	return {"ok": true, "data": json.data}


static func parse_json_file(file_path: String, source_name: String = "file") -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {
			"ok": false,
			"error": {
				"code": "FILE_NOT_FOUND",
				"object_type": source_name,
				"object_id": "",
				"field": "path",
				"message": "Required file missing: %s" % source_name,
			},
		}
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {
			"ok": false,
			"error": {
				"code": "FILE_READ_ERROR",
				"object_type": source_name,
				"object_id": "",
				"field": "path",
				"message": "Unable to read file: %s" % source_name,
			},
		}
	var text := file.get_as_text()
	file.close()
	return parse_json_string(text, source_name)
