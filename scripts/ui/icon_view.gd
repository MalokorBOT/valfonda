class_name IconView
extends Control
## Mostra un'icona vettoriale di Icons.

const I := preload("res://scripts/ui/icons.gd")

var kind := "":
	set(v):
		kind = v
		queue_redraw()

func _init(k := "", size := 32.0) -> void:
	kind = k
	custom_minimum_size = Vector2(size, size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	I.draw(self, kind, Rect2(Vector2.ZERO, size))
