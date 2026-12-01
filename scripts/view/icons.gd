class_name Icons
extends RefCounted
## Maakt kaartsymbolen in code (geen plaatjes nodig).
## Blauw: rondje = in de lucht, vierkant = op land of zee. Rood: ruit. Geel: onbekend contact.

static var _cache := {}


static func get_texture(shape: String, color: Color, size := 32) -> Texture2D:
	var key := "%s_%s_%d" % [shape, color.to_html(), size]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := (size - 1) / 2.0
	var s := size / 32.0
	for y in size:
		for x in size:
			var dx := x - c
			var dy := y - c
			var d := _sdf(shape, dx, dy, s)
			var outline := clampf(0.5 - d, 0.0, 1.0) * clampf(d + 3.0 * s, 0.0, 1.0)
			var fill := clampf(-d - 2.5 * s, 0.0, 1.0) * 0.28
			if shape == "dot" or (shape == "unknown" and Vector2(dx, dy).length() < 3.0 * s):
				fill = clampf(0.5 - d, 0.0, 1.0)
			var a := maxf(outline, fill)
			img.set_pixel(x, y, Color(color, a))
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _sdf(shape: String, dx: float, dy: float, s: float) -> float:
	match shape:
		"square":
			return maxf(absf(dx), absf(dy)) - 10.5 * s
		"diamond":
			return (absf(dx) + absf(dy)) / 1.414 - 9.5 * s
		"dot":
			return Vector2(dx, dy).length() - 6.0 * s
		_:
			return Vector2(dx, dy).length() - 12.0 * s
