@tool
class_name NightwireIcon
extends Control
## Crisp resolution-independent vector icons matching the reference UI style.

enum IconKind {
	SLIDERS,
	ORBIT,
	BACK,
	PROFILE,
	SEND,
	CHAT_TAB,
	PROFILE_TAB,
	APPS_TAB,
	SHOP_TAB,
	COIN,
	GEM,
	STAR,
	STAR_FILLED,
	BELL,
	SOUND,
	PHONE,
	VIDEO,
	HANGUP,
	CHEVRON_RIGHT,
	CLOSE,
	EDIT,
	AWARD,
	CHECK,
	NEW_MESSAGES,
	NIGHTWIRE_EMBLEM,
}

@export var icon_kind: IconKind = IconKind.CHAT_TAB:
	set(v):
		icon_kind = v
		queue_redraw()

@export var icon_color: Color = Color("#FFFFFF"):
	set(v):
		icon_color = v
		queue_redraw()

@export var stroke_width: float = 2.0:
	set(v):
		stroke_width = maxf(1.0, v)
		queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 2.0:
		return
	var c := size * 0.5
	var r := s * 0.38
	var sw := stroke_width

	match icon_kind:
		IconKind.SLIDERS:
			for i in 3:
				var y := c.y + (float(i) - 1.0) * (r * 0.68)
				draw_line(Vector2(c.x - r, y), Vector2(c.x + r, y), icon_color, sw, true)
				var kx := c.x + (0.35 * r if i == 1 else -0.35 * r)
				draw_circle(Vector2(kx, y), sw * 1.45, icon_color)
		IconKind.ORBIT:
			draw_arc(c, r * 0.72, 0.4, TAU - 0.3, 28, icon_color, sw, true)
			draw_arc(c, r * 0.25, 0.0, TAU, 20, icon_color, sw, true)
			draw_circle(c + Vector2(r * 0.55, -r * 0.52), sw * 1.35, icon_color)
		IconKind.BACK:
			var pts := PackedVector2Array([
				Vector2(c.x + r * 0.35, c.y - r * 0.65),
				Vector2(c.x - r * 0.35, c.y),
				Vector2(c.x + r * 0.35, c.y + r * 0.65),
			])
			draw_polyline(pts, icon_color, sw * 1.15, true)
		IconKind.CHEVRON_RIGHT:
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.25, c.y - r * 0.55),
				Vector2(c.x + r * 0.35, c.y),
				Vector2(c.x - r * 0.25, c.y + r * 0.55),
			])
			draw_polyline(pts, icon_color, sw * 1.15, true)
		IconKind.PROFILE, IconKind.PROFILE_TAB:
			draw_arc(Vector2(c.x, c.y - r * 0.32), r * 0.36, 0.0, TAU, 24, icon_color, sw, true)
			draw_arc(Vector2(c.x, c.y + r * 0.78), r * 0.72, PI + 0.35, TAU - 0.35, 24, icon_color, sw, true)
		IconKind.SEND:
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.8, c.y - r * 0.7),
				Vector2(c.x + r * 0.85, c.y),
				Vector2(c.x - r * 0.8, c.y + r * 0.7),
				Vector2(c.x - r * 0.45, c.y),
			])
			draw_colored_polygon(pts, icon_color)
		IconKind.CHAT_TAB:
			var rect := Rect2(c.x - r * 0.85, c.y - r * 0.68, r * 1.7, r * 1.2)
			draw_rect(rect, icon_color, false, sw)
			var tail := PackedVector2Array([
				Vector2(c.x - r * 0.45, c.y + r * 0.52),
				Vector2(c.x - r * 0.72, c.y + r * 0.88),
				Vector2(c.x - r * 0.05, c.y + r * 0.52),
			])
			draw_polyline(tail, icon_color, sw, true)
			draw_line(Vector2(c.x - r * 0.45, c.y - r * 0.22), Vector2(c.x + r * 0.45, c.y - r * 0.22), icon_color, sw * 0.85, true)
			draw_line(Vector2(c.x - r * 0.45, c.y + r * 0.12), Vector2(c.x + r * 0.25, c.y + r * 0.12), icon_color, sw * 0.85, true)
		IconKind.APPS_TAB:
			var gap := r * 0.22
			var box := r * 0.68
			for gx in [-1.0, 1.0]:
				for gy in [-1.0, 1.0]:
					var bx := c.x + (gap * 0.5 if gx > 0.0 else -(gap * 0.5 + box))
					var by := c.y + (gap * 0.5 if gy > 0.0 else -(gap * 0.5 + box))
					draw_rect(Rect2(bx, by, box, box), icon_color, false, sw)
		IconKind.SHOP_TAB:
			var roof := PackedVector2Array([
				Vector2(c.x - r * 0.85, c.y - r * 0.15),
				Vector2(c.x - r * 0.65, c.y - r * 0.68),
				Vector2(c.x + r * 0.65, c.y - r * 0.68),
				Vector2(c.x + r * 0.85, c.y - r * 0.15),
			])
			draw_polyline(roof, icon_color, sw, true)
			draw_line(Vector2(c.x - r * 0.85, c.y - r * 0.15), Vector2(c.x + r * 0.85, c.y - r * 0.15), icon_color, sw, true)
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.15, r * 1.36, r * 0.82), icon_color, false, sw)
		IconKind.COIN:
			draw_circle(c, r * 0.85, Color("#F5B82E"))
			draw_arc(c, r * 0.85, 0.0, TAU, 24, Color("#D69116"), 1.6, true)
			draw_arc(c, r * 0.52, 0.0, TAU, 20, Color("#FFE28A"), 1.2, true)
		IconKind.GEM:
			var pts := PackedVector2Array([
				Vector2(c.x, c.y - r * 0.9),
				Vector2(c.x + r * 0.78, c.y - r * 0.2),
				Vector2(c.x, c.y + r * 0.9),
				Vector2(c.x - r * 0.78, c.y - r * 0.2),
			])
			draw_colored_polygon(pts, Color("#9F6BFF"))
			draw_polyline(pts, Color("#D9BFFF"), 1.3, true)
		IconKind.STAR, IconKind.STAR_FILLED:
			var pts := PackedVector2Array()
			for i in 10:
				var ang := -PI * 0.5 + float(i) * (PI / 5.0)
				var rad := r * 0.88 if i % 2 == 0 else r * 0.38
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			if icon_kind == IconKind.STAR_FILLED:
				draw_colored_polygon(pts, icon_color)
			else:
				pts.append(pts[0])
				draw_polyline(pts, icon_color, sw * 0.9, true)
		IconKind.BELL:
			draw_arc(Vector2(c.x, c.y - r * 0.1), r * 0.52, PI, TAU, 20, icon_color, sw, true)
			draw_line(Vector2(c.x - r * 0.52, c.y - r * 0.1), Vector2(c.x - r * 0.68, c.y + r * 0.45), icon_color, sw, true)
			draw_line(Vector2(c.x + r * 0.52, c.y - r * 0.1), Vector2(c.x + r * 0.68, c.y + r * 0.45), icon_color, sw, true)
			draw_line(Vector2(c.x - r * 0.68, c.y + r * 0.45), Vector2(c.x + r * 0.68, c.y + r * 0.45), icon_color, sw, true)
			draw_circle(Vector2(c.x, c.y + r * 0.68), sw, icon_color)
		IconKind.SOUND:
			var cone := PackedVector2Array([
				Vector2(c.x - r * 0.65, c.y - r * 0.28),
				Vector2(c.x - r * 0.25, c.y - r * 0.28),
				Vector2(c.x + r * 0.25, c.y - r * 0.65),
				Vector2(c.x + r * 0.25, c.y + r * 0.65),
				Vector2(c.x - r * 0.25, c.y + r * 0.28),
				Vector2(c.x - r * 0.65, c.y + r * 0.28),
			])
			draw_colored_polygon(cone, icon_color)
			draw_arc(Vector2(c.x + r * 0.22, c.y), r * 0.45, -0.75, 0.75, 12, icon_color, sw, true)
			draw_arc(Vector2(c.x + r * 0.22, c.y), r * 0.75, -0.75, 0.75, 12, icon_color, sw, true)
		IconKind.PHONE:
			draw_arc(c + Vector2(r * 0.2, r * 0.2), r * 0.8, PI * 1.05, PI * 1.55, 16, icon_color, sw * 2.1, true)
		IconKind.HANGUP:
			draw_arc(Vector2(c.x, c.y + r * 0.35), r * 0.85, PI * 1.15, PI * 1.85, 18, icon_color, sw * 2.2, true)
		IconKind.VIDEO:
			draw_rect(Rect2(c.x - r * 0.8, c.y - r * 0.45, r * 1.05, r * 0.9), icon_color, false, sw)
			var lens := PackedVector2Array([
				Vector2(c.x + r * 0.25, c.y - r * 0.2),
				Vector2(c.x + r * 0.82, c.y - r * 0.48),
				Vector2(c.x + r * 0.82, c.y + r * 0.48),
				Vector2(c.x + r * 0.25, c.y + r * 0.2),
			])
			draw_polyline(lens, icon_color, sw, true)
		IconKind.CLOSE:
			draw_line(Vector2(c.x - r * 0.55, c.y - r * 0.55), Vector2(c.x + r * 0.55, c.y + r * 0.55), icon_color, sw, true)
			draw_line(Vector2(c.x + r * 0.55, c.y - r * 0.55), Vector2(c.x - r * 0.55, c.y + r * 0.55), icon_color, sw, true)
		IconKind.EDIT:
			draw_line(Vector2(c.x - r * 0.6, c.y + r * 0.6), Vector2(c.x + r * 0.55, c.y - r * 0.55), icon_color, sw, true)
			draw_line(Vector2(c.x - r * 0.65, c.y + r * 0.65), Vector2(c.x - r * 0.2, c.y + r * 0.65), icon_color, sw, true)
		IconKind.AWARD:
			draw_circle(Vector2(c.x, c.y - r * 0.12), r * 0.62, Color("#F5B82E"))
			draw_arc(Vector2(c.x, c.y - r * 0.12), r * 0.62, 0.0, TAU, 24, icon_color, sw * 0.8, true)
		IconKind.CHECK:
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.6, c.y),
				Vector2(c.x - r * 0.15, c.y + r * 0.48),
				Vector2(c.x + r * 0.65, c.y - r * 0.45),
			])
			draw_polyline(pts, icon_color, sw * 1.2, true)
		IconKind.NEW_MESSAGES:
			draw_circle(c, r * 0.72, icon_color)
			draw_line(Vector2(c.x - r * 0.3, c.y - r * 0.12), Vector2(c.x + r * 0.3, c.y - r * 0.12), NightwirePalette.BG_DARK_CANVAS, sw * 0.8, true)
			draw_line(Vector2(c.x - r * 0.3, c.y + r * 0.18), Vector2(c.x + r * 0.18, c.y + r * 0.18), NightwirePalette.BG_DARK_CANVAS, sw * 0.8, true)
		IconKind.NIGHTWIRE_EMBLEM:
			# Stylized geometric diamond signal flame behind title wordmark
			var outer := PackedVector2Array([
				Vector2(c.x, c.y - r * 1.05),
				Vector2(c.x + r * 0.75, c.y - r * 0.1),
				Vector2(c.x + r * 0.18, c.y + r * 1.05),
				Vector2(c.x - r * 0.75, c.y + r * 0.08),
			])
			draw_colored_polygon(outer, Color("#E5532D"))
			var inner := PackedVector2Array([
				Vector2(c.x, c.y - r * 0.58),
				Vector2(c.x + r * 0.38, c.y - r * 0.05),
				Vector2(c.x, c.y + r * 0.58),
				Vector2(c.x - r * 0.38, c.y + r * 0.05),
			])
			draw_colored_polygon(inner, Color("#F5B82E"))
