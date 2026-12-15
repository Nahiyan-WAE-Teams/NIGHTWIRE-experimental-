class_name AtmosphericFogLayer
extends ColorRect
## Lightweight Android-optimized horizontal volumetric fog overlay.
## Renders a seamless, continuously looping multi-layer canvas_item shader
## strictly above background art and beneath foreground HUD/text.

const FOG_SHADER_PATH := "res://ui/shaders/atmospheric_fog.gdshader"

@export var fog_color: Color = Color(0.56, 0.65, 0.70, 1.0):
	set(value):
		fog_color = value
		_sync_shader_params()

@export_range(0.0, 1.0, 0.01) var fog_intensity: float = 0.24:
	set(value):
		fog_intensity = value
		_sync_shader_params()

@export_range(10.0, 120.0, 1.0) var loop_duration: float = 48.0:
	set(value):
		loop_duration = maxf(value, 1.0)
		_sync_shader_params()

var _shader_mat: ShaderMaterial = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(0.0, 0.0, 0.0, 0.0)

	if ResourceLoader.exists(FOG_SHADER_PATH):
		var shader_res: Shader = ResourceLoader.load(FOG_SHADER_PATH) as Shader
		if shader_res != null:
			_shader_mat = ShaderMaterial.new()
			_shader_mat.shader = shader_res
			material = _shader_mat
			_sync_shader_params()


func has_active_shader() -> bool:
	return _shader_mat != null and _shader_mat.shader != null


func _sync_shader_params() -> void:
	if _shader_mat == null:
		return
	_shader_mat.set_shader_parameter("fog_color", fog_color)
	_shader_mat.set_shader_parameter("fog_intensity", fog_intensity)
	_shader_mat.set_shader_parameter("loop_duration", loop_duration)
