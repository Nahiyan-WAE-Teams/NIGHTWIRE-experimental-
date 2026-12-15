class_name AvatarView
extends Control
## Circular portrait avatar component with optional ring border, online indicator,
## cached episode texture loading, and clean deterministic silhouette fallback.

@export var avatar_diameter: float = 48.0:
	set(v):
		avatar_diameter = maxf(20.0, v)
		custom_minimum_size = Vector2(avatar_diameter, avatar_diameter)
		queue_redraw()

@export var ring_color: Color = Color("#FFFFFF")
@export var ring_width: float = 0.0:
	set(v):
		ring_width = maxf(0.0, v)
		queue_redraw()

@export var show_online_dot: bool = false:
	set(v):
		show_online_dot = v
		queue_redraw()

var _texture: Texture2D = null
var _label_text: String = "?"
var _accent_color: Color = Color("#3D455C")


func _ready() -> void:
	custom_minimum_size = Vector2(avatar_diameter, avatar_diameter)


func configure(display_label: String, local_image_path: String = "", seed_id: String = "") -> void:
	_label_text = _extract_initials(display_label)
	_accent_color = _color_from_seed(seed_id if not seed_id.is_empty() else display_label)
	_texture = null

	if not local_image_path.is_empty() and FileAccess.file_exists(local_image_path):
		var img := Image.load_from_file(local_image_path)
		if img != null and not img.is_empty():
			_texture = ImageTexture.create_from_image(img)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var rad := minf(size.x, size.y) * 0.5

	if ring_width > 0.0:
		draw_circle(c, rad, ring_color)
	var inner_r := maxf(4.0, rad - ring_width)

	draw_circle(c, inner_r, _accent_color)

	if _texture != null:
		# Draw cropped square centered in circle; clipped cleanly by circular border ring
		var rect := Rect2(c.x - inner_r, c.y - inner_r, inner_r * 2.0, inner_r * 2.0)
		draw_texture_rect(_texture, rect, false)
		if ring_width > 0.0:
			draw_arc(c, rad - ring_width * 0.5, 0.0, TAU, 36, ring_color, ring_width, true)
	else:
		# Draw clean silhouette or initials matching placeholder profile in videos
		if _label_text == "?" or _label_text == "+":
			draw_circle(Vector2(c.x, c.y - inner_r * 0.18), inner_r * 0.3, Color("#8D95AB"))
			draw_arc(Vector2(c.x, c.y + inner_r * 0.72), inner_r * 0.56, PI + 0.35, TAU - 0.35, 24, Color("#8D95AB"), inner_r * 0.32, true)
		else:
			var font: Font = ThemeDB.fallback_font
			var fsize := int(round(inner_r * 0.8))
			var tsize := font.get_string_size(_label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
			draw_string(font, Vector2(c.x - tsize.x * 0.5, c.y + tsize.y * 0.28), _label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color("#FFFFFF"))

	if show_online_dot:
		var dot_r := maxf(4.5, rad * 0.22)
		var dot_c := Vector2(c.x + rad * 0.68, c.y + rad * 0.68)
		draw_circle(dot_c, dot_r + 1.5, NightwirePalette.SURFACE_WHITE)
		draw_circle(dot_c, dot_r, NightwirePalette.ACCENT_ONLINE_GREEN)


func _extract_initials(text: String) -> String:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return "?"
	if trimmed.begins_with("+"):
		return trimmed.substr(trimmed.length() - 2, 2)
	var parts := trimmed.split(" ", false)
	if parts.size() >= 2:
		return (parts[0].substr(0, 1) + parts[1].substr(0, 1)).to_upper()
	return trimmed.substr(0, min(2, trimmed.length())).to_upper()


func _color_from_seed(seed_str: String) -> Color:
	var h := seed_str.hash()
	var palette := [
		Color("#4B5570"),
		Color("#3B5168"),
		Color("#5A4969"),
		Color("#4A635D"),
		Color("#684B4B"),
	]
	return palette[absi(h) % palette.size()]
