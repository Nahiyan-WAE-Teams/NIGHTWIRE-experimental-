class_name ShopScreen
extends Control
## Purple diamond-patterned Shop overlay matching Video 3 (00:42-00:46).
## Per Spec 6.7, no unapproved real-money IAP purchases are fabricated.

signal back_requested
signal coming_soon_requested(message: String)


class PatternBackdrop extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#421E6B"))
		var step := 44.0
		var tint := Color("#4D247D")
		var rows := int(ceil(size.y / step)) + 2
		var cols := int(ceil(size.x / step)) + 2
		for r in rows:
			for c in cols:
				var cx := float(c) * step + (step * 0.5 if r % 2 == 1 else 0.0)
				var cy := float(r) * step
				var pts := PackedVector2Array([
					Vector2(cx, cy - 12.0),
					Vector2(cx + 12.0, cy),
					Vector2(cx, cy + 12.0),
					Vector2(cx - 12.0, cy),
				])
				draw_colored_polygon(pts, tint)


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := PatternBackdrop.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var safe := SafeAreaContainer.new()
	safe.extra_top_padding = 12
	safe.extra_bottom_padding = 24
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(safe)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 12)
	safe.add_child(root_col)

	var top_pad := MarginContainer.new()
	top_pad.add_theme_constant_override("margin_left", 10)
	top_pad.add_theme_constant_override("margin_right", 14)
	root_col.add_child(top_pad)

	var top_row := HBoxContainer.new()
	top_pad.add_child(top_row)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(48, 48)
	back_btn.flat = true
	back_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back_btn.pressed.connect(func() -> void: back_requested.emit())
	top_row.add_child(back_btn)

	var back_ico := NightwireIcon.new()
	back_ico.icon_kind = NightwireIcon.IconKind.BACK
	back_ico.icon_color = NightwirePalette.TEXT_WHITE
	back_ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_btn.add_child(back_ico)

	var title := Label.new()
	title.text = "Store"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	title.add_theme_font_size_override("font_size", 20)
	top_row.add_child(title)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(48, 48)
	top_row.add_child(sp)

	var body_pad := MarginContainer.new()
	body_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 18)
	body_pad.add_theme_constant_override("margin_right", 18)
	root_col.add_child(body_pad)

	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	body_pad.add_child(cards)

	cards.add_child(_build_showcase_card("Cosmetics & Profile Themes", "Avatar frames, banners, and bonus rewards earned through episodes.", NightwirePalette.ACCENT_GOLD))
	cards.add_child(_build_showcase_card("Episode Bonus Vault", "Unlock coins and achievements as you complete investigations.", Color("#A66BFF")))


func _build_showcase_card(title_txt: String, desc_txt: String, border_col: Color) -> PanelContainer:
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color("#57298A")
	st.border_color = border_col
	st.set_border_width_all(2)
	st.set_corner_radius_all(18)
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 18
	st.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", st)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	card.add_child(v)

	var t := Label.new()
	t.text = title_txt
	t.add_theme_color_override("font_color", border_col)
	t.add_theme_font_size_override("font_size", 18)
	v.add_child(t)

	var d := Label.new()
	d.text = desc_txt
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	d.add_theme_font_size_override("font_size", 14)
	v.add_child(d)

	var btn := Button.new()
	btn.text = "Coming soon"
	btn.custom_minimum_size = Vector2(140, 48)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color("#3EC668")
	bst.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", bst)
	btn.add_theme_stylebox_override("hover", bst)
	btn.add_theme_stylebox_override("pressed", bst)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", NightwirePalette.TEXT_WHITE)
	btn.pressed.connect(func() -> void: coming_soon_requested.emit("Store offerings coming soon"))
	v.add_child(btn)

	return card
