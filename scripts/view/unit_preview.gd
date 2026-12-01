class_name UnitPreview
extends SubViewportContainer
## Een draaiend plaatje van een eenheid in het infopaneel.
## Het heeft een eigen kleine 3D-wereld, los van de kaart, en toont hetzelfde model als op de kaart
## (UnitModels), geschaald zodat het in het kader past. Een fregat en een raket zijn hier even groot;
## de echte lengte staat eronder.

var _vp: SubViewport
var _spin: Node3D
var _holder: Node3D
var _shown_key := ""


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(0, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.075, 0.12, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.66, 0.72)
	env.ambient_light_energy = 0.75

	var cam := Camera3D.new()
	cam.environment = env
	cam.fov = 28.0
	cam.transform = Transform3D(Basis(), Vector3(0, 1.55, 4.6)).looking_at(Vector3(0, -0.05, 0), Vector3.UP)
	_vp.add_child(cam)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.15
	_vp.add_child(sun)

	# een vlak als ondergrond, zodat je ziet wat boven en onder is
	var floor_mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.35
	disc.bottom_radius = 1.35
	disc.height = 0.01
	disc.radial_segments = 48
	floor_mi.mesh = disc
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.11, 0.18, 0.25)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	floor_mi.material_override = mat
	floor_mi.position.y = -0.55
	_vp.add_child(floor_mi)

	_spin = Node3D.new()
	_vp.add_child(_spin)


## Toont het model van deze soort eenheid. Doet niets als het al zichtbaar is.
func show_model(kind: Unit.Kind, team: int) -> void:
	var key := "%d_%d" % [kind, team]
	if key == _shown_key:
		return
	_shown_key = key
	if _holder:
		_holder.queue_free()
	_holder = Node3D.new()
	_spin.add_child(_holder)
	UnitModels.build_into(_holder, kind, team, true)
	_fit()


## Schaal en verschuif het model zodat de langste kant 2 eenheden is en het midden op 0 staat.
func _fit() -> void:
	var box := AABB()
	var first := true
	for c in _holder.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var longest := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var s := 2.0 / maxf(longest, 1e-6)
	_holder.scale = Vector3.ONE * s
	_holder.position = -box.get_center() * s


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_spin.rotate_y(delta * 0.45)
