@tool
class_name TitleBackdrop
extends Control
## Atmospheric twilight portrait backdrop matching the mood/framing of the Title Screen
## reference when an episode does not override key art with a downloaded image.

var _custom_texture: Texture2D = null


func set_custom_image_path(path: String) -> void:
	_custom_texture = null
	if not path.is_empty() and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			_custom_texture = ImageTexture.create_from_image(img)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	if _custom_texture != null:
		draw_texture_rect(_custom_texture, Rect2(Vector2.ZERO, size), false)
		draw_rect(Rect2(0.0, h * 0.55, w, h * 0.45), Color(0.03, 0.04, 0.07, 0.72))
		return

	# Deep twilight vertical gradient
	var steps := 24
	for i in steps:
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var y0 := h * t0
		var seg_h := h * (t1 - t0) + 1.0
		var col := Color("#161E2B").lerp(Color("#090C12"), t0)
		if t0 < 0.45:
			col = Color("#1B2838").lerp(Color("#324254"), t0 / 0.45)
		else:
			col = Color("#324254").lerp(Color("#080A10"), (t0 - 0.45) / 0.55)
		draw_rect(Rect2(0.0, y0, w, seg_h), col)

	# Atmospheric mist glow in upper-center
	draw_circle(Vector2(w * 0.52, h * 0.30), w * 0.55, Color(0.70, 0.78, 0.88, 0.08))
	draw_circle(Vector2(w * 0.48, h * 0.28), w * 0.34, Color(0.82, 0.88, 0.96, 0.08))

	# Distant ridge
	var ridge := PackedVector2Array([
		Vector2(0.0, h * 0.62),
		Vector2(w * 0.18, h * 0.53),
		Vector2(w * 0.42, h * 0.57),
		Vector2(w * 0.70, h * 0.49),
		Vector2(w, h * 0.58),
		Vector2(w, h),
		Vector2(0.0, h),
	])
	draw_colored_polygon(ridge, Color("#111722"))

	# Pine tree silhouettes
	var tree_specs := [
		[0.08, 0.76, 0.24, 0.09],
		[0.21, 0.74, 0.30, 0.11],
		[0.37, 0.78, 0.22, 0.08],
		[0.64, 0.77, 0.25, 0.09],
		[0.80, 0.73, 0.33, 0.12],
		[0.93, 0.76, 0.23, 0.09],
	]
	for spec in tree_specs:
		var tx := w * float(spec[0])
		var base_y := h * float(spec[1])
		var th := h * float(spec[2])
		var tw := w * float(spec[3])
		var tree := PackedVector2Array([
			Vector2(tx, base_y - th),
			Vector2(tx + tw, base_y),
			Vector2(tx - tw, base_y),
		])
		draw_colored_polygon(tree, Color("#0A0D14"))

	# Foreground dark vignette for crisp title & Start Story legibility
	draw_rect(Rect2(0.0, h * 0.64, w, h * 0.36), Color("#07090F"))
