class_name Missile
extends Unit
## Raketten zijn gewone eenheden: ze vliegen echt over de kaart, verschijnen op de radar
## en kunnen worden neergeschoten. Ze laten een spoor achter, zodat je ze ziet bewegen.

const TRAIL_POINTS := 28

var target: Unit
var shooter: Unit
var waypoints: Array[Vector3] = []
var aim := Vector3.ZERO
var max_flight_km := 2000.0
var flown_km := 0.0
var lost_lock := false               ## ARM: doelradar ging uit op het laatste stuk
var trail := PackedVector3Array()

var _trail_mesh: ImmediateMesh
var _trail_color := Color.WHITE


func sim_tick(dt: float) -> void:
	var step := speed_kmh * dt / 3600.0
	flown_km += step
	if flown_km > max_flight_km:
		alive = false  # brandstof op
		return
	var target_ok := is_instance_valid(target) and target.alive
	match kind:
		Kind.INTERCEPTOR:
			if not target_ok:
				alive = false  # doel is al weg: zelfvernietiging
				return
			var to := target.pos - pos
			var d := to.length()
			if d <= step + 0.3:
				pos = target.pos
				_resolve_intercept()
			else:
				pos += to / d * step
		Kind.CRUISE_MISSILE:
			if target_ok:
				aim = target.pos
			_fly_flat(step)
		Kind.ARM:
			if target_ok:
				if target.emitting and not lost_lock:
					aim = target.pos
				elif not target.emitting and Geo.flat_distance(pos, aim) < 40.0:
					lost_lock = true  # radar ging uit op het laatste stuk: de ARM verliest zijn doel
			_fly_flat(step)
	trail.append(pos)
	if trail.size() > TRAIL_POINTS:
		trail.remove_at(0)


func _fly_flat(step: float) -> void:
	var goal: Vector3 = waypoints[0] if not waypoints.is_empty() else aim
	var flat := Vector2(goal.x - pos.x, goal.z - pos.z)
	var d := flat.length()
	if d <= step:
		pos.x = goal.x
		pos.z = goal.z
		if waypoints.is_empty():
			pos.y = 0.0
			_resolve_impact()
			return
		waypoints.remove_at(0)
	else:
		pos.x += flat.x / d * step
		pos.z += flat.y / d * step
	if kind == Kind.ARM and waypoints.is_empty():
		pos.y = cruise_alt_km * clampf(Geo.flat_distance(pos, aim) / 50.0, 0.0, 1.0)  # duikt de laatste 50 km
	else:
		pos.y = cruise_alt_km


func _resolve_intercept() -> void:
	alive = false
	var who := shooter.display_name if is_instance_valid(shooter) else "een onderschepper"
	var blue_shot := team == Sim.BLUE
	if Sim.rng.randf() < pk * target.hit_factor:
		if from_ambush:
			Sim.ambush_hits += 1
		if target.is_aircraft():
			target.take_hit(who)  # een koppel verliest één toestel per treffer
		else:
			if blue_shot:
				Sim.stats["intercepted"] += 1
			Sim.say("%s onderschept een %s" % [who, target.short_name()], GOOD_COLOR)
			target.destroy("onderschepping")
	elif blue_shot:
		Sim.stats["missed"] += 1
		Sim.say("%s mist" % who, Color(0.75, 0.75, 0.75))
	else:
		Sim.say("Raket van %s mist %s" % [who, target.display_name], GOOD_COLOR)


func _resolve_impact() -> void:
	alive = false
	var target_ok := is_instance_valid(target) and target.alive
	if kind == Kind.CRUISE_MISSILE:
		Sim.effect.emit(pos, RED_COLOR)
		if target_ok and Geo.flat_distance(pos, target.pos) < 3.0:
			Sim.stats["impacts"] += 1
			# wat op de basis staat, kan ook geraakt worden: alles tegelijk laten landen is riskant
			for u in target.parked_units():
				if Sim.rng.randf() < 0.5:
					u.take_hit("een kruisraket op %s" % target.display_name)
			target.take_hit("kruisraket")
	elif kind == Kind.ARM:
		if not target_ok:
			return
		if lost_lock:
			Sim.say("ARM mist %s: de radar stond op tijd uit" % target.display_name, GOOD_COLOR)
			Sim.effect.emit(pos, Color(0.7, 0.7, 0.7))
		elif Geo.flat_distance(pos, target.pos) > 5.0:
			# de radar stond nog aan, maar de eenheid is van het laatste peilpunt weggelopen
			Sim.say("ARM slaat naast %s in: het doel was al weg" % target.display_name, GOOD_COLOR)
			Sim.effect.emit(pos, Color(0.7, 0.7, 0.7))
		elif Sim.rng.randf() < pk:
			Sim.stats["impacts"] += 1
			target.destroy("een antiradarraket")
		else:
			Sim.say("ARM slaat naast %s in" % target.display_name, GOOD_COLOR)


# ------------------------------------------------------------------ beeld

func build_visuals() -> void:
	super()
	var mi := MeshInstance3D.new()
	mi.top_level = true
	_trail_mesh = ImmediateMesh.new()
	mi.mesh = _trail_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.render_priority = 5
	mi.material_override = mat
	add_child(mi)
	match kind:
		Kind.INTERCEPTOR:
			_trail_color = Color(1, 1, 1) if team == Sim.BLUE else RED_MISSILE_COLOR
		Kind.ARM:
			_trail_color = Color(1.0, 0.6, 0.2)
		_:
			_trail_color = RED_COLOR


func _process(delta: float) -> void:
	super(delta)
	if not alive or _trail_mesh == null:
		return
	_trail_mesh.clear_surfaces()
	if not visible or trail.size() < 2:
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var n := trail.size() - 1
	for i in n:
		_trail_mesh.surface_set_color(Color(_trail_color, 0.05 + 0.75 * float(i) / n))
		_trail_mesh.surface_add_vertex(trail[i])
	_trail_mesh.surface_set_color(Color(_trail_color, 0.85))
	_trail_mesh.surface_add_vertex(position)
	_trail_mesh.surface_end()
