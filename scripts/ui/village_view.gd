extends Control
## Villaggio esterno: 18 campi attorno al borgo. Tocca un campo per potenziarlo.

signal field_pressed(index: int)
signal center_pressed

const I := preload("res://scripts/ui/icons.gd")
const RING_INNER := 6

var _press_pos := Vector2.ZERO
var _font: Font

func _ready() -> void:
	_font = get_theme_default_font()
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func plot_positions() -> Array:
	var c := size / 2.0
	var m: float = min(size.x, size.y * 0.92)
	var out := []
	for i in 18:
		var inner := i < RING_INNER
		var n := RING_INNER if inner else 18 - RING_INNER
		var k := i if inner else i - RING_INNER
		var a := -PI / 2 + TAU * k / n + (0.0 if inner else PI / n)
		var rad := Vector2(m * 0.25, m * 0.25 * 1.08) if inner else Vector2(m * 0.42, m * 0.42 * 1.12)
		out.append(c + Vector2(cos(a) * rad.x, sin(a) * rad.y))
	return out

func plot_radius() -> float:
	return min(size.x, size.y) * 0.068

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press_pos = ev.position
		elif ev.position.distance_to(_press_pos) < 24:
			_tap(ev.position)

func _tap(p: Vector2) -> void:
	var pos := plot_positions()
	var r := plot_radius() * 1.35
	for i in pos.size():
		if p.distance_to(pos[i]) <= r:
			field_pressed.emit(i)
			return
	if p.distance_to(size / 2.0) < min(size.x, size.y) * 0.14:
		center_pressed.emit()

func _draw() -> void:
	var s: Dictionary = Game.state
	if s.is_empty():
		return
	var c := size / 2.0
	var m: float = min(size.x, size.y)
	# prato e sentieri
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.20, 0.30, 0.17))
	for i in 40:
		var h := hash(i * 7919)
		var p := Vector2((h % 1000) / 1000.0 * size.x, ((h / 1000) % 1000) / 1000.0 * size.y)
		draw_circle(p, 6 + (h % 9), Color(0.24, 0.36, 0.20))
	for i in 6:
		var a := -PI / 2 + TAU * i / 6.0 + PI / 6.0
		draw_line(c, c + Vector2(cos(a), sin(a)) * m * 0.6, Color(0.42, 0.36, 0.24), m * 0.025)
	draw_circle(c, m * 0.15, Color(0.42, 0.36, 0.24))
	# borgo centrale con palizzata
	var wall := int(s.buildings.get("wall", 0))
	draw_circle(c, m * 0.13, Color(0.30, 0.42, 0.24))
	var posts := 26
	for i in posts:
		var a := TAU * i / posts
		var p := c + Vector2(cos(a), sin(a)) * m * 0.13
		draw_circle(p, m * (0.012 + 0.002 * min(wall, 5)), Color(0.45, 0.30, 0.15) if wall > 0 else Color(0.35, 0.30, 0.22, 0.6))
	I._house(self, c + Vector2(0, -m * 0.02), m * 0.13, Color(0.75, 0.25, 0.2))
	I._house(self, c + Vector2(-m * 0.075, m * 0.05), m * 0.07, Color(0.55, 0.40, 0.25))
	I._house(self, c + Vector2(m * 0.075, m * 0.05), m * 0.07, Color(0.45, 0.45, 0.50))
	var label := "Tocca per entrare"
	draw_string(_font, c + Vector2(-80, m * 0.115), label, HORIZONTAL_ALIGNMENT_CENTER, 160, 17, Color(1, 1, 1, 0.8))
	# campi
	var pos := plot_positions()
	var r := plot_radius()
	var building := {}
	for q in s.queue:
		if q.kind == "field":
			building[int(q.target)] = q
	var now := Game.now()
	for i in 18:
		var f: Dictionary = s.fields[i]
		var p: Vector2 = pos[i]
		var base: Color = {"wood": Color(0.25, 0.45, 0.20), "clay": Color(0.62, 0.38, 0.25), "iron": Color(0.42, 0.44, 0.48), "crop": Color(0.70, 0.60, 0.25)}[f.type]
		draw_circle(p + Vector2(0, 4), r * 1.05, Color(0, 0, 0, 0.25))
		draw_circle(p, r * 1.05, base.darkened(0.25))
		draw_circle(p, r, base)
		I.draw(self, f.type, Rect2(p - Vector2(r, r) * 0.75, Vector2(r, r) * 1.5))
		# badge del livello
		var bp := p + Vector2(r * 0.72, r * 0.72)
		var lvl := int(f.level)
		var txt := str(lvl)
		var bw: float = max(r * 0.55, 12.0 + txt.length() * 10.0)
		draw_circle(bp, bw * 0.62, Color(0.12, 0.12, 0.10))
		draw_circle(bp, bw * 0.55, Color(0.95, 0.85, 0.55) if lvl > 0 else Color(0.6, 0.6, 0.55))
		draw_string(_font, bp + Vector2(-bw / 2, 8), txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 22, Color(0.12, 0.10, 0.08))
		if building.has(i):
			var q: Dictionary = building[i]
			var prog: float = clamp((now - float(q.start)) / max(1.0, float(q.end) - float(q.start)), 0.0, 1.0)
			draw_arc(p, r * 1.18, -PI / 2, -PI / 2 + TAU * prog, 40, Color(1.0, 0.80, 0.25), 6.0)
			draw_arc(p, r * 1.18, -PI / 2 + TAU * prog, -PI / 2 + TAU, 40, Color(0, 0, 0, 0.35), 6.0)

func _process(_d: float) -> void:
	if is_visible_in_tree():
		queue_redraw()
