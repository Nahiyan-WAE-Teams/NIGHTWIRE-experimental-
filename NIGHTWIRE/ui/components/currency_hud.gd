class_name CurrencyHud
extends HBoxContainer
## Top-right coins and gems indicator observed across Messenger, Chat, Profile, Apps, and Shop.

var _coins_label: Label
var _gems_label: Label
var _pill: PanelContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END

	_pill = PanelContainer.new()
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.14, 0.55)
	style.set_corner_radius_all(16)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	_pill.add_theme_stylebox_override("panel", style)
	add_child(_pill)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_pill.add_child(row)

	var coin_icon := NightwireIcon.new()
	coin_icon.icon_kind = NightwireIcon.IconKind.COIN
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_icon.custom_minimum_size = Vector2(24, 24)
	row.add_child(coin_icon)

	_coins_label = Label.new()
	_coins_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_coins_label.add_theme_font_size_override("font_size", 16)
	row.add_child(_coins_label)

	var gem_icon := NightwireIcon.new()
	gem_icon.icon_kind = NightwireIcon.IconKind.GEM
	gem_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_icon.custom_minimum_size = Vector2(24, 24)
	row.add_child(gem_icon)

	_gems_label = Label.new()
	_gems_label.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	_gems_label.add_theme_font_size_override("font_size", 16)
	row.add_child(_gems_label)

	EventBus.player_profile_updated.connect(_on_profile_updated)
	refresh_from_save()


func refresh_from_save() -> void:
	var prof: Dictionary = SaveManager.get_player_profile()
	_coins_label.text = str(int(prof.get("coins", 0)))
	_gems_label.text = str(int(prof.get("gems", 0)))


func _on_profile_updated(profile: Dictionary) -> void:
	_coins_label.text = str(int(profile.get("coins", 0)))
	_gems_label.text = str(int(profile.get("gems", 0)))
