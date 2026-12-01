class_name MapBuilder
extends RefCounted
## Bouwt de kaart uit data/<theater>.json (gemaakt met tools/build_map.py):
## land als vlakken, kustlijnen, en een raster van 100 km voor de schaal.
## De zee is de achtergrondkleur van de omgeving.

const LAND_COLOR := Color(0.24, 0.27, 0.22)
const COAST_COLOR := Color(0.62, 0.7, 0.6, 0.9)
const GRID_COLOR := Color(0.5, 0.65, 0.8, 0.13)
const BORDER_COLOR := Color(0.62, 0.78, 0.9, 0.55)


static func build(parent: Node3D, path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Kaart niet gevonden: %s" % path)
		return {}
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	Geo.center_lat = data["center_lat"]
	Geo.center_lon = data["center_lon"]
	Land.setup(data["land"])
	parent.add_child(_land(data["land"]))
	parent.add_child(_coast(data["coast"]))
	parent.add_child(_grid(data["half_x_km"], data["half_z_km"]))
	parent.add_child(_border(data["half_x_km"], data["half_z_km"]))
	return data


static func _land(land: Dictionary) -> MeshInstance3D:
	var v: Array = land["vertices"]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.resize(v.size() / 2)
	normals.resize(v.size() / 2)
	for i in verts.size():
		verts[i] = Vector3(v[i * 2], 0.0, v[i * 2 + 1])
		normals[i] = Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(land["indices"])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = LAND_COLOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "Land"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _coast(lines: Array) -> MeshInstance3D:
	var pts := PackedVector3Array()
	for line in lines:
		var l: Array = line
		for i in range(0, l.size() - 2, 2):
			pts.append(Vector3(l[i], 0.0, l[i + 1]))
			pts.append(Vector3(l[i + 2], 0.0, l[i + 3]))
	var mi := Draw.segments(pts, COAST_COLOR, 1)
	mi.name = "Kust"
	return mi


## De rand van het theater. Het land houdt bij de kaartgrens gewoon op; deze lijn maakt
## zichtbaar dat dat de uitsnede is en geen fout in de kaart.
static func _border(half_x: float, half_z: float) -> MeshInstance3D:
	var pts := PackedVector3Array()
	var corners: Array[Vector3] = [
		Vector3(-half_x, 0, -half_z), Vector3(half_x, 0, -half_z),
		Vector3(half_x, 0, half_z), Vector3(-half_x, 0, half_z),
	]
	for i in 4:
		pts.append(corners[i])
		pts.append(corners[(i + 1) % 4])
	var mi := Draw.segments(pts, BORDER_COLOR, 1)
	mi.name = "Theaterrand"
	return mi


static func _grid(half_x: float, half_z: float) -> MeshInstance3D:
	var pts := PackedVector3Array()
	var step := 100.0
	var x := -floorf(half_x / step) * step
	while x <= half_x:
		pts.append(Vector3(x, 0, -half_z))
		pts.append(Vector3(x, 0, half_z))
		x += step
	var z := -floorf(half_z / step) * step
	while z <= half_z:
		pts.append(Vector3(-half_x, 0, z))
		pts.append(Vector3(half_x, 0, z))
		z += step
	var mi := Draw.segments(pts, GRID_COLOR, 0)
	mi.name = "Raster100km"
	return mi
