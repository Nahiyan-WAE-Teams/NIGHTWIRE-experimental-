@tool
class_name SlantedPanel
extends Control
## Signature slanted top-edge panel observed across Messenger, Profile, Apps,
## Chat footer, and Choice drawer in the reference screen recordings.

@export var fill_color: Color = Color("#FFFFFF"):
	set(value):
		fill_color = value
		queue_redraw()

@export var slant_height: float = 18.0:
	set(value):
		slant_height = maxf(0.0, value)
		queue_redraw()

@export var slant_up_right: bool = true:
	set(value):
		slant_up_right = value
		queue_redraw()

@export var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.14):
	set(value):
		shadow_color = value
		queue_redraw()

@export var shadow_offset_y: float = -3.0:
	set(value):
		shadow_offset_y = value
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return

	var left_y := slant_height if slant_up_right else 0.0
	var right_y := 0.0 if slant_up_right else slant_height

	if shadow_color.a > 0.0:
		var shadow_pts := PackedVector2Array([
			Vector2(0.0, left_y + shadow_offset_y),
			Vector2(w, right_y + shadow_offset_y),
			Vector2(w, h),
			Vector2(0.0, h),
		])
		draw_colored_polygon(shadow_pts, shadow_color)

	var pts := PackedVector2Array([
		Vector2(0.0, left_y),
		Vector2(w, right_y),
		Vector2(w, h),
		Vector2(0.0, h),
	])
	draw_colored_polygon(pts, fill_color)
