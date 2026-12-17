class_name Icons
## Icone vettoriali disegnate in codice (nessun file grafico): stile semplice e coerente,
## sostituibili più avanti con illustrazioni definitive.

const COL := {
	"wood": Color(0.55, 0.36, 0.18), "wood2": Color(0.36, 0.62, 0.27),
	"clay": Color(0.78, 0.42, 0.26), "clay2": Color(0.62, 0.30, 0.18),
	"iron": Color(0.62, 0.66, 0.72), "iron2": Color(0.40, 0.43, 0.50),
	"crop": Color(0.93, 0.78, 0.30), "crop2": Color(0.70, 0.55, 0.15),
	"gold": Color(1.0, 0.80, 0.25), "gold2": Color(0.75, 0.52, 0.10),
	"dark": Color(0.12, 0.13, 0.11), "light": Color(0.95, 0.92, 0.84),
	"red": Color(0.85, 0.32, 0.25), "blue": Color(0.35, 0.60, 0.85), "purple": Color(0.62, 0.42, 0.85),
}

static func draw(ci: CanvasItem, kind: String, r: Rect2) -> void:
	var c := r.get_center()
	var s: float = min(r.size.x, r.size.y)
	match kind:
		"wood": _wood(ci, c, s)
		"clay": _clay(ci, c, s)
		"iron": _iron(ci, c, s)
		"crop": _crop(ci, c, s)
		"gold": _coin(ci, c, s)
		"fields": _fields(ci, c, s)
		"village": _house(ci, c, s, COL.clay)
		"map": _map(ci, c, s)
		"army": _shield(ci, c, s)
		"hero": _helmet(ci, c, s)
		"auction": _gavel(ci, c, s)
		"quest": _scroll(ci, c, s)
		"reports": _scroll(ci, c, s)
		"settings": _gear(ci, c, s)
		"clock": _clock(ci, c, s)
		"spear", "shield", "rider", "ram": _unit(ci, kind, c, s)
		"weapon": _sword(ci, c, s, COL.light)
		"armor": _shield(ci, c, s)
		"mount": _horse(ci, c, s)
		"scroll": _scroll(ci, c, s)
		_:
			if kind.begins_with("b_"):
				_building(ci, kind.substr(2), c, s)
			else:
				ci.draw_circle(c, s * 0.4, COL.light)

static func _wood(ci: CanvasItem, c: Vector2, s: float) -> void:
	# tronco con anelli
	var r := s * 0.36
	ci.draw_rect(Rect2(c.x - r * 1.1, c.y - r * 0.55, r * 1.6, r * 1.1), COL.wood)
	ci.draw_circle(c + Vector2(r * 0.55, 0), r * 0.56, Color(0.85, 0.66, 0.40))
	ci.draw_arc(c + Vector2(r * 0.55, 0), r * 0.36, 0, TAU, 20, COL.wood, max(1.0, s * 0.04))
	ci.draw_circle(c + Vector2(r * 0.55, 0), r * 0.12, COL.wood)
	ci.draw_circle(c + Vector2(-r * 0.6, -r * 0.65), r * 0.35, COL.wood2)

static func _clay(ci: CanvasItem, c: Vector2, s: float) -> void:
	var w := s * 0.34
	var h := s * 0.17
	var g := s * 0.03
	for row in 3:
		var n := 3 - row
		for i in n:
			var x := c.x - n * (w + g) / 2.0 + i * (w + g)
			var y := c.y + s * 0.22 - row * (h + g)
			ci.draw_rect(Rect2(x, y - h / 2, w, h), COL.clay if (i + row) % 2 == 0 else COL.clay2)

static func _iron(ci: CanvasItem, c: Vector2, s: float) -> void:
	var pts := PackedVector2Array([c + Vector2(-s * 0.38, s * 0.2), c + Vector2(-s * 0.24, -s * 0.12), c + Vector2(s * 0.24, -s * 0.12), c + Vector2(s * 0.38, s * 0.2)])
	ci.draw_colored_polygon(pts, COL.iron2)
	var top := PackedVector2Array([c + Vector2(-s * 0.24, -s * 0.12), c + Vector2(-s * 0.14, -s * 0.3), c + Vector2(s * 0.14, -s * 0.3), c + Vector2(s * 0.24, -s * 0.12)])
	ci.draw_colored_polygon(top, COL.iron)
	ci.draw_line(c + Vector2(-s * 0.08, -s * 0.25), c + Vector2(s * 0.1, -s * 0.25), Color(1, 1, 1, 0.7), max(1.0, s * 0.04))

static func _crop(ci: CanvasItem, c: Vector2, s: float) -> void:
	var stem: float = max(1.5, s * 0.05)
	ci.draw_line(c + Vector2(0, s * 0.4), c + Vector2(0, -s * 0.3), COL.crop2, stem)
	for i in 4:
		var y := -s * 0.25 + i * s * 0.14
		for side in [-1, 1]:
			var p: Vector2 = c + Vector2(side * s * 0.1, y)
			_ellipse(ci, p, Vector2(s * 0.09, s * 0.055), COL.crop, side * 0.6)
	_ellipse(ci, c + Vector2(0, -s * 0.34), Vector2(s * 0.05, s * 0.09), COL.crop, 0)

static func _ellipse(ci: CanvasItem, p: Vector2, rad: Vector2, col: Color, rot: float) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		pts.append(p + Vector2(cos(a) * rad.x, sin(a) * rad.y).rotated(rot))
	ci.draw_colored_polygon(pts, col)

static func _coin(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_circle(c, s * 0.4, COL.gold2)
	ci.draw_circle(c, s * 0.33, COL.gold)
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + TAU * i / 10.0
		var rr := s * (0.2 if i % 2 == 0 else 0.09)
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, COL.gold2)

static func _fields(ci: CanvasItem, c: Vector2, s: float) -> void:
	var q := s * 0.2
	ci.draw_rect(Rect2(c.x - q * 2, c.y - q * 2, q * 1.9, q * 1.9), COL.wood2)
	ci.draw_rect(Rect2(c.x + q * 0.1, c.y - q * 2, q * 1.9, q * 1.9), COL.crop)
	ci.draw_rect(Rect2(c.x - q * 2, c.y + q * 0.1, q * 1.9, q * 1.9), COL.clay)
	ci.draw_rect(Rect2(c.x + q * 0.1, c.y + q * 0.1, q * 1.9, q * 1.9), COL.iron)

static func _house(ci: CanvasItem, c: Vector2, s: float, roof: Color) -> void:
	ci.draw_rect(Rect2(c.x - s * 0.28, c.y - s * 0.05, s * 0.56, s * 0.38), Color(0.88, 0.80, 0.62))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.38, -s * 0.03), c + Vector2(0, -s * 0.38), c + Vector2(s * 0.38, -s * 0.03)]), roof)
	ci.draw_rect(Rect2(c.x - s * 0.07, c.y + s * 0.12, s * 0.14, s * 0.21), COL.wood)

static func _map(ci: CanvasItem, c: Vector2, s: float) -> void:
	var pts := PackedVector2Array([c + Vector2(-s * 0.4, -s * 0.3), c + Vector2(-s * 0.13, -s * 0.38), c + Vector2(s * 0.13, -s * 0.3), c + Vector2(s * 0.4, -s * 0.38),
		c + Vector2(s * 0.4, s * 0.3), c + Vector2(s * 0.13, s * 0.38), c + Vector2(-s * 0.13, s * 0.3), c + Vector2(-s * 0.4, s * 0.38)])
	ci.draw_colored_polygon(pts, Color(0.86, 0.80, 0.62))
	ci.draw_line(c + Vector2(-s * 0.13, -s * 0.38), c + Vector2(-s * 0.13, s * 0.3), COL.wood, max(1.0, s * 0.03))
	ci.draw_line(c + Vector2(s * 0.13, -s * 0.3), c + Vector2(s * 0.13, s * 0.38), COL.wood, max(1.0, s * 0.03))
	ci.draw_circle(c + Vector2(s * 0.24, -s * 0.05), s * 0.07, COL.red)

static func _shield(ci: CanvasItem, c: Vector2, s: float) -> void:
	var pts := PackedVector2Array([c + Vector2(-s * 0.32, -s * 0.34), c + Vector2(s * 0.32, -s * 0.34), c + Vector2(s * 0.3, s * 0.05), c + Vector2(0, s * 0.4), c + Vector2(-s * 0.3, s * 0.05)])
	ci.draw_colored_polygon(pts, COL.blue)
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), COL.light, max(1.0, s * 0.04))
	ci.draw_line(c + Vector2(0, -s * 0.3), c + Vector2(0, s * 0.32), COL.light, max(1.0, s * 0.04))

static func _helmet(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_circle(c + Vector2(0, s * 0.02), s * 0.32, COL.iron)
	ci.draw_rect(Rect2(c.x - s * 0.34, c.y + s * 0.02, s * 0.68, s * 0.32), COL.iron)
	ci.draw_rect(Rect2(c.x - s * 0.26, c.y + s * 0.02, s * 0.52, s * 0.08), COL.dark)
	ci.draw_rect(Rect2(c.x - s * 0.04, c.y + s * 0.02, s * 0.08, s * 0.26), COL.dark)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.05, -s * 0.3), c + Vector2(s * 0.05, -s * 0.3), c + Vector2(s * 0.12, -s * 0.46), c + Vector2(-s * 0.02, -s * 0.42)]), COL.red)

static func _gavel(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_line(c + Vector2(-s * 0.3, s * 0.32), c + Vector2(s * 0.1, -s * 0.08), COL.wood, max(2.0, s * 0.08))
	var head := PackedVector2Array([c + Vector2(-s * 0.02, -s * 0.34), c + Vector2(s * 0.14, -s * 0.44), c + Vector2(s * 0.4, -s * 0.06), c + Vector2(s * 0.24, s * 0.04)])
	ci.draw_colored_polygon(head, COL.gold2)
	ci.draw_rect(Rect2(c.x - s * 0.4, c.y + s * 0.3, s * 0.5, s * 0.1), COL.wood)

static func _scroll(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_rect(Rect2(c.x - s * 0.26, c.y - s * 0.32, s * 0.52, s * 0.64), Color(0.92, 0.86, 0.68))
	ci.draw_rect(Rect2(c.x - s * 0.32, c.y - s * 0.38, s * 0.64, s * 0.1), COL.crop2)
	ci.draw_rect(Rect2(c.x - s * 0.32, c.y + s * 0.28, s * 0.64, s * 0.1), COL.crop2)
	for i in 3:
		ci.draw_line(c + Vector2(-s * 0.16, -s * 0.14 + i * s * 0.13), c + Vector2(s * 0.16, -s * 0.14 + i * s * 0.13), COL.wood, max(1.0, s * 0.03))

static func _gear(ci: CanvasItem, c: Vector2, s: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		ci.draw_line(c, c + Vector2(cos(a), sin(a)) * s * 0.4, COL.iron, max(2.0, s * 0.13))
	ci.draw_circle(c, s * 0.28, COL.iron)
	ci.draw_circle(c, s * 0.11, COL.dark)

static func _clock(ci: CanvasItem, c: Vector2, s: float) -> void:
	ci.draw_circle(c, s * 0.38, COL.light)
	ci.draw_arc(c, s * 0.38, 0, TAU, 24, COL.dark, max(1.0, s * 0.05))
	ci.draw_line(c, c + Vector2(0, -s * 0.25), COL.dark, max(1.0, s * 0.06))
	ci.draw_line(c, c + Vector2(s * 0.18, 0), COL.dark, max(1.0, s * 0.06))

static func _sword(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	ci.draw_line(c + Vector2(-s * 0.28, s * 0.28), c + Vector2(s * 0.32, -s * 0.32), col, max(2.0, s * 0.09))
	ci.draw_line(c + Vector2(-s * 0.26, s * 0.06), c + Vector2(-s * 0.06, s * 0.26), COL.gold2, max(2.0, s * 0.08))
	ci.draw_line(c + Vector2(-s * 0.38, s * 0.38), c + Vector2(-s * 0.2, s * 0.2), COL.wood, max(2.0, s * 0.09))

static func _horse(ci: CanvasItem, c: Vector2, s: float) -> void:
	_ellipse(ci, c + Vector2(-s * 0.05, s * 0.06), Vector2(s * 0.26, s * 0.14), COL.wood, 0)
	ci.draw_line(c + Vector2(s * 0.15, 0), c + Vector2(s * 0.3, -s * 0.28), COL.wood, max(2.0, s * 0.12))
	_ellipse(ci, c + Vector2(s * 0.34, -s * 0.3), Vector2(s * 0.1, s * 0.06), COL.wood, 0.4)
	for x in [-0.24, -0.1, 0.06, 0.16]:
		ci.draw_line(c + Vector2(s * x, s * 0.12), c + Vector2(s * x, s * 0.4), COL.wood, max(1.5, s * 0.05))

static func _unit(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	match kind:
		"spear":
			ci.draw_line(c + Vector2(-s * 0.1, s * 0.4), c + Vector2(s * 0.18, -s * 0.4), COL.wood, max(2.0, s * 0.06))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.14, -s * 0.3), c + Vector2(s * 0.24, -s * 0.46), c + Vector2(s * 0.24, -s * 0.28)]), COL.iron)
			ci.draw_circle(c + Vector2(-s * 0.12, -s * 0.12), s * 0.12, Color(0.9, 0.75, 0.6))
			ci.draw_rect(Rect2(c.x - s * 0.24, c.y, s * 0.24, s * 0.32), COL.red)
		"shield":
			_shield(ci, c, s)
		"rider":
			_horse(ci, c + Vector2(0, s * 0.08), s * 0.9)
			ci.draw_circle(c + Vector2(-s * 0.04, -s * 0.24), s * 0.1, Color(0.9, 0.75, 0.6))
			ci.draw_rect(Rect2(c.x - s * 0.12, c.y - s * 0.14, s * 0.16, s * 0.16), COL.red)
		"ram":
			ci.draw_rect(Rect2(c.x - s * 0.36, c.y - s * 0.08, s * 0.72, s * 0.16), COL.wood)
			ci.draw_rect(Rect2(c.x + s * 0.28, c.y - s * 0.12, s * 0.12, s * 0.24), COL.iron)
			for x in [-0.22, 0.18]:
				ci.draw_circle(c + Vector2(s * x, s * 0.22), s * 0.1, COL.dark)

static func _building(ci: CanvasItem, id: String, c: Vector2, s: float) -> void:
	match id:
		"council": _house(ci, c, s, COL.red); ci.draw_rect(Rect2(c.x - s * 0.02, c.y - s * 0.5, s * 0.04, s * 0.16), COL.wood); ci.draw_rect(Rect2(c.x, c.y - s * 0.5, s * 0.14, s * 0.08), COL.gold)
		"store": _house(ci, c, s, COL.iron2); _clay(ci, c + Vector2(0, s * 0.12), s * 0.4)
		"granary": _house(ci, c, s, COL.crop2); _crop(ci, c + Vector2(0, s * 0.12), s * 0.4)
		"cellar": ci.draw_rect(Rect2(c.x - s * 0.34, c.y - s * 0.1, s * 0.68, s * 0.42), COL.dark); ci.draw_rect(Rect2(c.x - s * 0.18, c.y - s * 0.32, s * 0.36, s * 0.26), COL.wood); ci.draw_circle(c + Vector2(0, s * 0.1), s * 0.07, COL.gold)
		"barracks": _house(ci, c, s, COL.blue); _sword(ci, c + Vector2(0, s * 0.12), s * 0.4, COL.iron)
		"stable": _house(ci, c, s, COL.wood); _horse(ci, c + Vector2(0, s * 0.14), s * 0.4)
		"workshop": _house(ci, c, s, COL.iron2); _unit(ci, "ram", c + Vector2(0, s * 0.15), s * 0.4)
		"forge": _house(ci, c, s, COL.dark); ci.draw_circle(c + Vector2(0, s * 0.14), s * 0.09, Color(1.0, 0.5, 0.15))
		"hero": _house(ci, c, s, COL.purple); _helmet(ci, c + Vector2(0, s * 0.14), s * 0.32)
		"auction": _house(ci, c, s, COL.gold2); _coin(ci, c + Vector2(0, s * 0.14), s * 0.32)
		"wall":
			for i in 5:
				var x := c.x - s * 0.4 + i * s * 0.17
				ci.draw_rect(Rect2(x, c.y - s * 0.25, s * 0.12, s * 0.6), COL.wood)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - s * 0.25), Vector2(x + s * 0.06, c.y - s * 0.38), Vector2(x + s * 0.12, c.y - s * 0.25)]), COL.wood)
		"embassy": _house(ci, c, s, COL.blue); ci.draw_rect(Rect2(c.x - s * 0.02, c.y - s * 0.5, s * 0.04, s * 0.16), COL.wood); ci.draw_rect(Rect2(c.x, c.y - s * 0.5, s * 0.14, s * 0.08), COL.blue)
		_: _house(ci, c, s, COL.clay)
