class_name LoadingSpinner
extends Control
## Crisp 8-dot rotating spinner matching the Title Screen loading indicator in Video 5 (00:08-00:12).

@export var spinner_color: Color = Color("#FFFFFF")
@export var dot_radius: float = 3.2
@export var ring_radius: float = 14.0

var _angle: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(36, 36)


func _process(delta: float) -> void:
	if visible:
		_angle = fmod(_angle + delta * 5.2, TAU)
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var count := 8
	for i in count:
		var a := _angle + float(i) * (TAU / float(count))
		var alpha := 0.20 + 0.80 * (float(i) / float(count - 1))
		var col := Color(spinner_color.r, spinner_color.g, spinner_color.b, alpha)
		var p := c + Vector2(cos(a), sin(a)) * ring_radius
		draw_circle(p, dot_radius, col)
