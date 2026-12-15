class_name SafeAreaContainer
extends MarginContainer
## Applies Android display safe-area insets (status bar, cutouts, gesture nav bar)
## while preserving clean portrait layout on desktop preview.

@export var respect_top: bool = true
@export var respect_bottom: bool = true
@export var respect_sides: bool = true
@export var extra_top_padding: int = 0
@export var extra_bottom_padding: int = 0


func _ready() -> void:
	_apply_safe_area()
	_apply_safe_area.call_deferred()
	get_viewport().size_changed.connect(_apply_safe_area)


func _apply_safe_area() -> void:
	var safe_rect: Rect2i = DisplayServer.get_display_safe_area()
	var win_size: Vector2i = DisplayServer.window_get_size()
	var viewport_size := get_viewport_rect().size
	if win_size.x <= 0 or win_size.y <= 0 or safe_rect.size.x <= 0 or safe_rect.size.y <= 0 or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		add_theme_constant_override("margin_top", extra_top_padding)
		add_theme_constant_override("margin_left", 0)
		add_theme_constant_override("margin_right", 0)
		add_theme_constant_override("margin_bottom", extra_bottom_padding)
		return

	var scale_x := viewport_size.x / float(win_size.x)
	var scale_y := viewport_size.y / float(win_size.y)

	var top_inset := int(round(safe_rect.position.y * scale_y)) if respect_top else 0
	var left_inset := int(round(safe_rect.position.x * scale_x)) if respect_sides else 0
	var right_inset := int(round((win_size.x - safe_rect.end.x) * scale_x)) if respect_sides else 0
	var bottom_inset := int(round((win_size.y - safe_rect.end.y) * scale_y)) if respect_bottom else 0

	add_theme_constant_override("margin_top", maxi(0, top_inset) + extra_top_padding)
	add_theme_constant_override("margin_left", maxi(0, left_inset))
	add_theme_constant_override("margin_right", maxi(0, right_inset))
	add_theme_constant_override("margin_bottom", maxi(0, bottom_inset) + extra_bottom_padding)
