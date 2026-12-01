extends Node3D
## Zet alles neer en verwerkt de invoer van de speler.
## Start met:  godot --path .            (spelen)
##             godot --headless --path . -- --autotest   (simulatie draaien zonder beeld en uitslag printen)

const MAP_PATH := "res://data/noordzee.json"

var camera: RtsCamera
var hud: Hud
var red_ai: RedAI
var selected: Unit = null

# alleen voor schermafbeeldingen vanaf de opdrachtregel (zie README)
var _shot_path := ""
var _shot_warmup := 0.0
var _shot_select := ""


func _ready() -> void:
	_setup_environment()
	MapBuilder.build(self, MAP_PATH)
	Sim.world = self
	Sim.effect.connect(_on_effect)

	camera = RtsCamera.new()
	add_child(camera)
	camera.focus_on(Geo.to_map(54.1, 4.6), 760.0)

	Scenario.spawn_blue()
	red_ai = RedAI.new()
	add_child(red_ai)

	hud = Hud.new()
	hud.camera = camera
	hud.red_ai = red_ai
	hud.main = self
	add_child(hud)

	Sim.say("Verdedig de drie bases. Kruisraketten vliegen laag en verschijnen pas laat op de kustradar.")

	var args := OS.get_cmdline_user_args()
	if "--autotest" in args:
		_run_autotest.call_deferred()
	elif _parse_shot_args(args):
		_take_shot.call_deferred()


func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.1, 0.16)   # de zee
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.65)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	add_child(sun)


func _process(_delta: float) -> void:
	if selected != null and (not is_instance_valid(selected) or not selected.alive):
		selected = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_select(_unit_at(mb.position))
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_order_move(mb.position)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_R:
				if selected and selected.radar_range_km > 0.0:
					selected.emitting = not selected.emitting
					Sim.say("%s: radar %s" % [selected.display_name, "aan" if selected.emitting else "uit"])
			KEY_F:
				if selected:
					camera.follow = selected
			KEY_TAB:
				_select_next()
			KEY_1:
				Sim.time_factor = 10.0
			KEY_2:
				Sim.time_factor = 20.0
			KEY_3:
				Sim.time_factor = 40.0


func _select(u: Unit) -> void:
	if selected and is_instance_valid(selected):
		selected.selected = false
	selected = u
	if selected:
		selected.selected = true


func _select_next() -> void:
	var own: Array[Unit] = []
	for u in Sim.units:
		if u.alive and u.team == Sim.BLUE and u.kind != Unit.Kind.INTERCEPTOR:
			own.append(u)
	if own.is_empty():
		return
	var i := own.find(selected)
	_select(own[(i + 1) % own.size()])
	camera.focus_on(selected.position)


## De dichtstbijzijnde eigen eenheid onder de muis (binnen 24 pixels).
func _unit_at(screen: Vector2) -> Unit:
	var best: Unit = null
	var best_d := 24.0
	for u in Sim.units:
		if not u.alive or u.team != Sim.BLUE or u.kind == Unit.Kind.INTERCEPTOR:
			continue
		if camera.is_position_behind(u.global_position):
			continue
		var d := camera.unproject_position(u.global_position).distance_to(screen)
		if d < best_d:
			best_d = d
			best = u
	return best


func _order_move(screen: Vector2) -> void:
	if selected == null or not selected.movable:
		return
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 1e-6:
		return
	var t := -from.y / dir.y
	if t < 0.0:
		return
	var p := from + dir * t
	selected.destination = Vector3(p.x, selected.cruise_alt_km, p.z)
	_on_effect(Vector3(p.x, 0.0, p.z), Unit.SELECT_COLOR)


func _on_effect(at: Vector3, color: Color) -> void:
	var s := Sprite3D.new()
	s.texture = Icons.get_texture("circle", color, 64)
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.fixed_size = true
	s.no_depth_test = true
	s.render_priority = 12
	s.pixel_size = 0.0003
	s.position = at
	add_child(s)
	var tw := s.create_tween()
	tw.set_parallel(true)
	tw.tween_property(s, "pixel_size", 0.0011, 0.9)
	tw.tween_property(s, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(s.queue_free)


# ------------------------------------------------------------------ test zonder beeld

func _run_autotest() -> void:
	Sim.running = false
	Sim.event_message.connect(func(text, _c): print("[%s] %s" % [Hud._clock(Sim.game_time), text]))
	var first_seen := {}
	var dt := 2.0
	for i in 5400:  # 3 uur speltijd
		Sim.tick(dt)
		for t in Sim.contacts[Sim.BLUE]:
			if not first_seen.has(t) and t.kind == Unit.Kind.CRUISE_MISSILE:
				var m := t as Missile
				first_seen[t] = Geo.flat_distance(m.pos, m.aim)
	var dists: Array = first_seen.values()
	dists.sort()
	print("--- autotest klaar ---")
	print("speltijd: %s, golven: %d" % [Hud._clock(Sim.game_time), red_ai.wave])
	print("stats: ", Sim.stats)
	if not dists.is_empty():
		print("kruisraketten eerst gezien op %d tot %d km van hun doel (mediaan %d km)" % [
			int(dists[0]), int(dists[-1]), int(dists[dists.size() / 2])])
	var alive_blue: Array[String] = []
	for u in Sim.units:
		if u.team == Sim.BLUE and u.kind != Unit.Kind.INTERCEPTOR:
			alive_blue.append(u.display_name)
	print("nog over: ", ", ".join(alive_blue))
	get_tree().quit()


# ------------------------------------------------------------------ schermafbeelding zonder spelen
# godot --path . -- --shot=uit.png --warmup=3300 --cam=54.2,4.6,700 --select="Fregat Noord"

func _parse_shot_args(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
		elif a.begins_with("--warmup="):
			_shot_warmup = a.substr(9).to_float()
		elif a.begins_with("--select="):
			_shot_select = a.substr(9)
		elif a.begins_with("--cam="):
			var p := a.substr(6).split(",")
			camera.focus_on(Geo.to_map(p[0].to_float(), p[1].to_float()), p[2].to_float())
			if p.size() > 3:
				camera.yaw = deg_to_rad(p[3].to_float())
	return _shot_path != ""


func _take_shot() -> void:
	Sim.running = false
	for i in int(_shot_warmup / 2.0):
		Sim.tick(2.0)
	Sim.alpha = 1.0
	if _shot_select != "":
		for u in Sim.units:
			if u.display_name == _shot_select:
				_select(u)
				camera.follow = u
	for i in 12:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_path)
	print("schermafbeelding: ", _shot_path)
	get_tree().quit()
