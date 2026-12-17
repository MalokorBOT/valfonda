extends Control
## Mappa attorno al villaggio: oasi, cerchi dei druidi, accampamenti di predoni, marce in corso.
## Trascina per spostarti, tocca una casella per i dettagli.

signal tile_pressed(cell: Vector2i)

const I := preload("res://scripts/ui/icons.gd")
const R := 10

var tile := 66.0
var offset := Vector2.ZERO  # spostamento in pixel rispetto al centro
var _press := Vector2.ZERO
var _dragging := false
var _last := Vector2.ZERO
var _font: Font
var selected := Vector2i(999, 999)

func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func cell_to_px(cell: Vector2i) -> Vector2:
	return size / 2.0 + offset + Vector2(cell) * tile

func px_to_cell(p: Vector2) -> Vector2i:
	var v := (p - size / 2.0 - offset) / tile
	return Vector2i(int(round(v.x)), int(round(v.y)))

func center() -> void:
	offset = Vector2.ZERO
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press = ev.position
			_last = ev.position
			_dragging = true
		else:
			_dragging = false
			if ev.position.distance_to(_press) < 18:
				var c := px_to_cell(ev.position)
				if abs(c.x) <= R and abs(c.y) <= R:
					selected = c
					tile_pressed.emit(c)
		accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		tile = clamp(tile * (1.1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 0.9), 36.0, 120.0)
		queue_redraw()
	elif ev is InputEventMouseMotion and _dragging:
		offset += ev.position - _last
		_last = ev.position
		var lim := R * tile
		offset = offset.clamp(Vector2(-lim, -lim), Vector2(lim, lim))
		queue_redraw()
		accept_event()
	elif ev is InputEventMagnifyGesture:
		tile = clamp(tile * ev.factor, 36.0, 120.0)
		queue_redraw()

func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	var s: Dictionary = Game.state
	if s.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.12, 0.10))
	var half := tile / 2.0
	for y in range(-R, R + 1):
		for x in range(-R, R + 1):
			var p := cell_to_px(Vector2i(x, y))
			if p.x < -tile or p.y < -tile or p.x > size.x + tile or p.y > size.y + tile:
				continue
			var h := hash(Vector2i(x, y)) % 100
			var g := Color(0.22, 0.33, 0.18).lerp(Color(0.28, 0.38, 0.20), h / 100.0)
			draw_rect(Rect2(p - Vector2(half, half), Vector2(tile, tile)), g)
			draw_rect(Rect2(p - Vector2(half, half), Vector2(tile, tile)), Color(0, 0, 0, 0.12), false, 1.0)
			if h < 12:
				draw_circle(p + Vector2(tile * 0.2, -tile * 0.15), tile * 0.12, Color(0.16, 0.28, 0.14))
				draw_circle(p + Vector2(-tile * 0.15, tile * 0.18), tile * 0.09, Color(0.16, 0.28, 0.14))
	# oasi
	for o in s.oases:
		var p := cell_to_px(Vector2i(int(o.x), int(o.y)))
		if o.druid:
			draw_circle(p, tile * 0.4, Color(0.30, 0.22, 0.40))
			for i in 7:
				var a := TAU * i / 7.0
				draw_rect(Rect2(p + Vector2(cos(a), sin(a)) * tile * 0.28 - Vector2(3, 6), Vector2(6, 12)), Color(0.75, 0.72, 0.80))
			draw_circle(p, tile * 0.1, Color(0.70, 0.50, 1.0))
		else:
			draw_circle(p, tile * 0.38, Color(0.18, 0.45, 0.50))
			draw_circle(p + Vector2(-tile * 0.06, -tile * 0.05), tile * 0.24, Color(0.30, 0.62, 0.70))
			I.draw(self, o.res, Rect2(p - Vector2(tile, tile) * 0.18, Vector2(tile, tile) * 0.36))
		var alive := 0
		for k in o.beasts:
			alive += int(o.beasts[k])
		for i in int(o.level):
			draw_circle(p + Vector2(-tile * 0.3 + i * tile * 0.13, tile * 0.36), tile * 0.05, Color(0.95, 0.3, 0.25) if alive > 0 else Color(0.5, 0.5, 0.5))
		if o.owner:
			draw_arc(p, tile * 0.44, 0, TAU, 32, Color(1.0, 0.8, 0.25), 3.0)
	# accampamenti
	for c in s.camps:
		var p := cell_to_px(Vector2i(int(c.x), int(c.y)))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-tile * 0.32, tile * 0.25), p + Vector2(0, -tile * 0.3), p + Vector2(tile * 0.32, tile * 0.25)]), Color(0.65, 0.20, 0.18))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-tile * 0.08, tile * 0.25), p + Vector2(0, tile * 0.02), p + Vector2(tile * 0.08, tile * 0.25)]), Color(0.15, 0.08, 0.06))
		draw_line(p + Vector2(0, -tile * 0.3), p + Vector2(0, -tile * 0.45), Color(0.4, 0.3, 0.2), 2.0)
		draw_rect(Rect2(p + Vector2(0, -tile * 0.45), Vector2(tile * 0.16, tile * 0.09)), Color(0.1, 0.1, 0.1))
		draw_string(_font, p + Vector2(-tile * 0.5, tile * 0.48), "Liv. %d" % int(c.level), HORIZONTAL_ALIGNMENT_CENTER, tile, 14, Color(1, 0.85, 0.8))
	# il tuo villaggio
	var vp := cell_to_px(Vector2i.ZERO)
	draw_circle(vp, tile * 0.45, Color(0.85, 0.70, 0.35, 0.35))
	I._house(self, vp, tile * 0.8, Color(0.75, 0.25, 0.2))
	# marce
	var now := Game.now()
	for m in s.marches:
		var tp := cell_to_px(Vector2i(int(m.x), int(m.y)))
		var a: Vector2 = vp
		var b: Vector2 = tp
		var col := Color(0.45, 0.85, 0.45)
		if m.dir == "back":
			a = tp
			b = vp
			col = Color(0.55, 0.75, 1.0)
		elif m.dir == "incoming":
			a = tp
			b = vp
			col = Color(1.0, 0.35, 0.3)
		var prog: float = clamp((now - float(m.depart)) / max(1.0, float(m.arrive) - float(m.depart)), 0.0, 1.0)
		draw_dashed_line(a, b, col, 3.0, 10.0)
		draw_circle(a.lerp(b, prog), 8.0, col)
	# selezione
	if abs(selected.x) <= R:
		var sp := cell_to_px(selected)
		draw_rect(Rect2(sp - Vector2(half, half), Vector2(tile, tile)), Color(1, 1, 1, 0.9), false, 3.0)
	# bordo del mondo
	var tl := cell_to_px(Vector2i(-R, -R)) - Vector2(half, half)
	draw_rect(Rect2(tl, Vector2(tile, tile) * (2 * R + 1)), Color(0.9, 0.8, 0.5, 0.6), false, 3.0)
