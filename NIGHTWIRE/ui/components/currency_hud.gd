class_name CurrencyHud
extends HBoxContainer
## Top-right coins and gems indicator. Sized to remain legible on compact Android displays.

var _coins_label: Label
var _gems_label: Label
var _pill: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	custom_minimum_size = Vector2(224, 48)

	_pill = PanelContainer.new()
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101522", 0.94)
	style.border_color = Color(1.0, 1.0, 1.0, 0.16)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	_pill.add_theme_stylebox_override("panel", style)
	add_child(_pill)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pill.add_child(row)

	var coin_icon := NightwireIcon.new()
	coin_icon.icon_kind = NightwireIcon.IconKind.COIN
	coin_icon.custom_minimum_size = Vector2(26, 26)
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(coin_icon)

	_coins_label = _make_amount_label()
	row.add_child(_coins_label)

	var separator := ColorRect.new()
	separator.color = Color(1.0, 1.0, 1.0, 0.18)
	separator.custom_minimum_size = Vector2(1, 22)
	separator.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(separator)

	var gem_icon := NightwireIcon.new()
	gem_icon.icon_kind = NightwireIcon.IconKind.GEM
	gem_icon.custom_minimum_size = Vector2(26, 26)
	gem_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(gem_icon)

	_gems_label = _make_amount_label()
	row.add_child(_gems_label)

	EventBus.player_profile_updated.connect(_on_profile_updated)
	refresh_from_save()


func _make_amount_label() -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.custom_minimum_size = Vector2(28, 0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func refresh_from_save() -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	_coins_label.text = str(int(prof.get("coins", 0)))
	_gems_label.text = str(int(prof.get("gems", 0)))


func _on_profile_updated(profile: Dictionary) -> void:
	_coins_label.text = str(int(profile.get("coins", 0)))
	_gems_label.text = str(int(profile.get("gems", 0)))
