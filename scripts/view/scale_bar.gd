class_name ScaleBar
extends Control
## Schaalbalk: laat zien hoeveel km een stuk scherm is, op elke zoom.

var km_per_px := 1.0


func _draw() -> void:
	if km_per_px <= 0.0:
		return
	var target_km := km_per_px * 220.0
	var nice := _nice(target_km)
	var w := nice / km_per_px
	var x0 := (size.x - w) * 0.5
	var y := size.y - 8.0
	var col := Color(0.9, 0.95, 1.0, 0.9)
	draw_line(Vector2(x0, y), Vector2(x0 + w, y), col, 2.0)
	draw_line(Vector2(x0, y - 6), Vector2(x0, y + 1), col, 2.0)
	draw_line(Vector2(x0 + w, y - 6), Vector2(x0 + w, y + 1), col, 2.0)
	var text := ("%d km" % int(nice)) if nice >= 1.0 else ("%d m" % int(nice * 1000.0))
	var font := get_theme_default_font()
	var fs := 15
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(font, Vector2((size.x - tw) * 0.5, y - 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.9))
	draw_string(font, Vector2((size.x - tw) * 0.5, y - 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


static func _nice(v: float) -> float:
	var p := pow(10.0, floor(log(v) / log(10.0)))
	for m in [5.0, 2.0, 1.0]:
		if v >= m * p:
			return m * p
	return p
