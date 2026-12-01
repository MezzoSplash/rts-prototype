class_name Land
extends RefCounted
## Weet waar land is, uit dezelfde driehoeken als de kaart. Gebruikt om nieuwe eenheden
## op land of op zee neer te zetten. Een raster van 25 km maakt het opzoeken snel.

const CELL_KM := 25.0

static var _tris := PackedVector2Array()   ## per driehoek drie punten (x, z)
static var _cells := {}                    ## { Vector2i: PackedInt32Array met driehoeknummers }


static func setup(land: Dictionary) -> void:
	_tris.clear()
	_cells.clear()
	var v: Array = land["vertices"]
	var idx: Array = land["indices"]
	for t in idx.size() / 3:
		var pts: Array[Vector2] = []
		for k in 3:
			var i: int = idx[t * 3 + k]
			pts.append(Vector2(v[i * 2], v[i * 2 + 1]))
		_tris.append_array(PackedVector2Array(pts))
		var lo := pts[0].min(pts[1]).min(pts[2])
		var hi := pts[0].max(pts[1]).max(pts[2])
		for cx in range(floori(lo.x / CELL_KM), floori(hi.x / CELL_KM) + 1):
			for cz in range(floori(lo.y / CELL_KM), floori(hi.y / CELL_KM) + 1):
				var key := Vector2i(cx, cz)
				if not _cells.has(key):
					_cells[key] = PackedInt32Array()
				var arr: PackedInt32Array = _cells[key]
				arr.append(t)
				_cells[key] = arr


static func is_land(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	var key := Vector2i(floori(q.x / CELL_KM), floori(q.y / CELL_KM))
	if not _cells.has(key):
		return false
	for t in _cells[key]:
		if Geometry2D.point_is_inside_triangle(q, _tris[t * 3], _tris[t * 3 + 1], _tris[t * 3 + 2]):
			return true
	return false


## Het dichtstbijzijnde punt rond center (in ringen) dat op land ligt, of op zee als want_land false is.
static func find_spot(center: Vector3, want_land: bool, min_km := 3.0, max_km := 30.0) -> Vector3:
	var r := min_km
	while r <= max_km:
		for i in 12:
			var a := TAU * i / 12.0
			var p := center + Vector3(cos(a) * r, 0.0, sin(a) * r)
			if is_land(p) == want_land:
				return p
		r += 2.0
	return center
