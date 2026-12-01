class_name OrderLines
extends MeshInstance3D
## Lijnen op zeeniveau voor de geselecteerde eenheden: blauw naar waar ze heen gaan,
## oranje naar hun opgegeven doel. Zo zie je in één oogopslag wie wat doet.

const MOVE_COLOR := Color(0.55, 0.8, 1.0, 0.7)
const TARGET_COLOR := Color(1.0, 0.6, 0.2, 0.9)

var _mesh := ImmediateMesh.new()


func _ready() -> void:
	mesh = _mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 4
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_for(units: Array) -> void:
	_mesh.clear_surfaces()
	var pts: Array = []  # [van, naar, kleur]
	for u in units:
		if not is_instance_valid(u) or not u.alive or u.team != Sim.BLUE:
			continue
		var from := _sea(u.position)
		var t = u.priority_target  # ongetypeerd: kan al opgeruimd zijn
		if t != null and is_instance_valid(t) and t.alive and t.visible:
			pts.append([from, _sea(t.position), TARGET_COLOR])
		if u.return_to != null and is_instance_valid(u.return_to) and u.return_to.alive:
			pts.append([from, _sea(u.return_to.position), MOVE_COLOR])
		elif u.destination != null and not u.chase and u.parked_at == null:
			var d: Vector3 = u.destination
			if Geo.flat_distance(u.pos, d) > u.loiter_radius_km + 2.0:
				pts.append([from, Vector3(d.x, 0.01, d.z), MOVE_COLOR])
	if pts.is_empty():
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for p in pts:
		_mesh.surface_set_color(p[2])
		_mesh.surface_add_vertex(p[0])
		_mesh.surface_set_color(Color(p[2], 0.25))
		_mesh.surface_add_vertex(p[1])
	_mesh.surface_end()


static func _sea(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.01, v.z)
