class_name Draw
extends RefCounted
## Lijnen op de kaart: ringen, kustlijnen en het raster.

static var _circle: ArrayMesh


static func line_material(color: Color, priority := 1) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.no_depth_test = true
	mat.render_priority = priority
	return mat


## Een cirkel met straal radius_km, plat op het zeeoppervlak.
static func ring(radius_km: float, color: Color) -> MeshInstance3D:
	if _circle == null:
		var pts := PackedVector3Array()
		var n := 160
		for i in n + 1:
			var a := TAU * i / n
			pts.append(Vector3(cos(a), 0, sin(a)))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		_circle = ArrayMesh.new()
		_circle.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = _circle
	mi.scale = Vector3(radius_km, 1, radius_km)
	mi.material_override = line_material(color, 2)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Losse lijnstukken: points bevat paren (begin, eind).
static func segments(points: PackedVector3Array, color: Color, priority := 1) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = line_material(color, priority)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
