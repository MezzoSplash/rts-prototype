class_name SelectBox
extends Control
## De rechthoek die je trekt door met de linkermuisknop te slepen.

const FILL := Color(1.0, 0.95, 0.55, 0.08)
const EDGE := Color(1.0, 0.95, 0.55, 0.85)

var rect := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_rect(r: Rect2) -> void:
	rect = r
	queue_redraw()


func _draw() -> void:
	if rect.size.x < 1.0 and rect.size.y < 1.0:
		return
	draw_rect(rect, FILL)
	draw_rect(rect, EDGE, false, 1.5)
