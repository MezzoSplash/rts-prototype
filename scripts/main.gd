extends Node3D
## Zet alles neer en verwerkt de invoer van de speler.
## Start met:  godot --path .            (spelen)
##             godot --headless --path . -- --autotest   (simulatie draaien zonder beeld en uitslag printen)
##             godot --path . -- --inputtest             (besturing testen met nagemaakte muisklikken)
##             godot --headless --path . -- --featuretest  (bouwen, landen, brandstof, koppels en doelen testen)

const MAP_PATH := "res://data/noordzee.json"

var camera: RtsCamera
var hud: Hud
var red_ai: RedAI
var _cone_overlay: Control
var order_lines: OrderLines
var selection: Array[Unit] = []   ## alles wat geselecteerd is
var selected: Unit = null          ## de eerste daarvan; die staat in het infopaneel

const DRAG_PX := 6.0               ## pas na zoveel pixels slepen wordt een klik een box
var _pressing := false
var _box_active := false
var _press_pos := Vector2.ZERO

# alleen voor schermafbeeldingen vanaf de opdrachtregel (zie README)
var _shot_path := ""
var _shot_warmup := 0.0
var _shot_select := ""
var _shot_ab := false   ## --ab: zet de naverbrander aan op de selectie, voor een schermafbeelding


func _ready() -> void:
	_setup_environment()
	MapBuilder.build(self, MAP_PATH)
	Sim.world = self
	Sim.effect.connect(_on_effect)

	camera = RtsCamera.new()
	add_child(camera)
	camera.focus_on(Geo.to_map(54.1, 4.6), 760.0)

	Scenario.spawn_blue()
	order_lines = OrderLines.new()
	add_child(order_lines)
	red_ai = RedAI.new()
	add_child(red_ai)

	add_child(EwReaction.new())  # vliegtuigen reageren op hun radarwaarschuwing

	hud = Hud.new()
	hud.camera = camera
	hud.red_ai = red_ai
	hud.main = self
	add_child(hud)
	# De radarkegel van een geselecteerde jager, als 2D-overlay op een eigen laag ONDER de HUD: hij
	# tekent boven de 3D-wereld, maar het infopaneel en de teksten blijven leesbaar. (In 3D viel een
	# plat vlak op zee-niveau in deze renderer weg.)
	var cone_layer := CanvasLayer.new()
	cone_layer.name = "RadarConeLayer"
	cone_layer.layer = maxi(0, hud.layer - 1)
	add_child(cone_layer)
	_cone_overlay = Control.new()
	_cone_overlay.set_script(load("res://scripts/view/radar_cone_overlay.gd"))
	cone_layer.add_child(_cone_overlay)
	_cone_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cone_overlay.set("camera", camera)
	_cone_overlay.set("units_source", func() -> Array: return selection)

	Sim.say("Verdedig de drie bases. Kruisraketten vliegen laag en verschijnen pas laat op de kustradar.")

	var args := OS.get_cmdline_user_args()
	if "--afterburnertest" in args:
		add_child(load("res://tests/afterburner_test.gd").new())
	elif "--cruisetest" in args:
		add_child(load("res://tests/cruise_test.gd").new())
	elif "--modelstest" in args:
		add_child(load("res://tests/models_test.gd").new())
	elif "--bombertest" in args:
		add_child(load("res://tests/bomber_test.gd").new())
	elif "--ambushtest" in args:
		add_child(load("res://tests/ambush_test.gd").new())
	elif "--orderstest" in args:
		add_child(load("res://tests/orders_test.gd").new())
	elif "--fighttest" in args:
		add_child(load("res://tests/fight_test.gd").new())
	elif "--terraintest" in args:
		add_child(load("res://tests/terrain_test.gd").new())
	elif "--labeltest" in args:
		add_child(load("res://tests/label_test.gd").new())
	elif "--sensortest" in args:
		add_child(load("res://tests/sensor_test.gd").new())
	elif "--autotest" in args:
		_run_autotest.call_deferred()
	elif "--inputtest" in args:
		add_child(load("res://tests/input_test.gd").new())
	elif "--featuretest" in args:
		add_child(load("res://tests/feature_test.gd").new())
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
	_prune_selection()
	order_lines.show_for(selection)
	_update_hover()


## Wat er onder de muis hangt. Het label van die eenheid laat dan hoogte en snelheid zien.
func _update_hover() -> void:
	if not Sim.running:
		return
	var pos := get_viewport().get_mouse_position()
	var over_ui := hud != null and hud.is_over_ui(pos)
	var u := null if over_ui else _unit_at(pos)
	Sim.hovered_id = 0 if u == null else u.get_instance_id()


# ------------------------------------------------------------------ invoer

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			# klikken of slepen: dat weten we pas bij loslaten (zie _input)
			_pressing = true
			_box_active = false
			_press_pos = mb.position
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_order_move(mb.position)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).keycode:
			KEY_R:
				_toggle_radar()
			KEY_B:
				_toggle_afterburner()
			KEY_F:
				if selected:
					camera.follow = selected
			KEY_TAB:
				_select_next()
			KEY_H:
				if hud:
					hud.toggle_help()
			KEY_ESCAPE:
				_set_selection([])
			KEY_1:
				Sim.time_factor = 10.0
			KEY_2:
				Sim.time_factor = 20.0
			KEY_3:
				Sim.time_factor = 40.0


## Slepen en loslaten volgen we hier, ook als de muis boven het paneel komt.
func _input(event: InputEvent) -> void:
	if not _pressing:
		return
	if event is InputEventMouseMotion:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			# losgelaten buiten het venster: box laten vallen
			_pressing = false
			_box_active = false
			hud.select_box.show_rect(Rect2())
			return
		var p := (event as InputEventMouseMotion).position
		if not _box_active and p.distance_to(_press_pos) > DRAG_PX:
			_box_active = true
		if _box_active:
			hud.select_box.show_rect(Rect2(_press_pos, Vector2.ZERO).expand(p))
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT or mb.pressed:
			return
		_pressing = false
		if _box_active:
			_box_select(hud.select_box.rect, mb.shift_pressed)
			hud.select_box.show_rect(Rect2())
			_box_active = false
		else:
			_click_select(mb.position, mb.shift_pressed)


# ------------------------------------------------------------------ selectie

## Nieuwe selectie. De eerste (of primary) staat in het infopaneel.
## Staande order voor vuur (0 vrij, 1 alleen terugvuren, 2 niet vuren) op de hele selectie.
func set_fire_mode(mode: int) -> void:
	for u in selection:
		if u.team == Sim.BLUE and u.alive:
			u.fire_mode = clampi(mode, 0, 2)


## Staande order voor de radar (0 altijd aan, 1 altijd uit, 2 alleen bij contact) op de hele selectie.
func set_radar_mode(mode: int) -> void:
	for u in selection:
		if u.team == Sim.BLUE and u.alive and u.radar_range_km > 0.0:
			u.radar_mode = clampi(mode, 0, 2)
			u._apply_radar_order()


func _set_selection(list: Array, primary: Unit = null) -> void:
	for u in selection:
		if is_instance_valid(u):
			u.selected = false
	selection.clear()
	for u in list:
		if u != null and is_instance_valid(u) and not u in selection:
			selection.append(u)
			u.selected = true
	if primary != null and primary in selection:
		selected = primary
	else:
		selected = selection[0] if not selection.is_empty() else null


## Vanuit het infopaneel: een andere eenheid uit de groep bovenaan zetten.
func set_primary(u: Unit) -> void:
	if u in selection:
		selected = u


func _click_select(screen: Vector2, additive: bool) -> void:
	var u := _unit_at(screen)
	if not additive:
		_set_selection([u] if u != null else [])
		return
	# Shift-klik: eigen eenheid toevoegen of weer weghalen
	if u == null or u.team != Sim.BLUE or _has_enemy_selected():
		return
	var list := selection.duplicate()
	if u in list:
		list.erase(u)
	else:
		list.append(u)
	_set_selection(list, u if u in list else selected)


## Alle eigen eenheden in de box. Bases alleen als er verder niets in zit.
func _box_select(rect: Rect2, additive: bool) -> void:
	var picked: Array[Unit] = []
	var bases: Array[Unit] = []
	for u in Sim.units:
		if not u.alive or u.team != Sim.BLUE or u.kind == Unit.Kind.INTERCEPTOR:
			continue
		if camera.is_position_behind(u.global_position):
			continue
		if rect.has_point(camera.unproject_position(u.global_position)):
			(bases if u.kind == Unit.Kind.BASE else picked).append(u)
	if picked.is_empty():
		picked = bases
	# wat kan bewegen vooraan: dat wil je meestal sturen, dus dat staat in het paneel
	var movers := picked.filter(func(u): return u.movable)
	var others := picked.filter(func(u): return not u.movable)
	picked = movers + others
	if additive and not _has_enemy_selected():
		var list := selection.duplicate()
		list.append_array(picked)
		_set_selection(list, selected)
	else:
		_set_selection(picked)


func _has_enemy_selected() -> bool:
	return selected != null and selected.team != Sim.BLUE


## Haal weg wat niet meer bestaat, en vijanden die je radar kwijt is.
func _prune_selection() -> void:
	var keep: Array[Unit] = []
	for u in selection:
		if is_instance_valid(u) and u.alive and Sim.quality(Sim.BLUE, u) > 0:
			keep.append(u)
	if keep.size() != selection.size():
		_set_selection(keep, selected if selected in keep else null)


func _select_next() -> void:
	var own: Array[Unit] = []
	for u in Sim.units:
		if u.alive and u.team == Sim.BLUE and u.kind != Unit.Kind.INTERCEPTOR:
			own.append(u)
	if own.is_empty():
		return
	var i := own.find(selected)
	_set_selection([own[(i + 1) % own.size()]])
	camera.focus_on(selected.position)


## De dichtstbijzijnde eenheid onder de muis (binnen 24 pixels). Eigen eenheden gaan voor;
## anders een vijandelijk contact dat je radar ziet, om te bekijken wat je ervan weet.
func _unit_at(screen: Vector2) -> Unit:
	var best: Unit = null
	var best_d := 24.0
	for own_pass in [true, false]:
		for u in Sim.units:
			if not u.alive or u.kind == Unit.Kind.INTERCEPTOR or (u.team == Sim.BLUE) != own_pass:
				continue
			if not own_pass and Sim.quality(Sim.BLUE, u) == 0:
				continue
			if camera.is_position_behind(u.global_position):
				continue
			var d := camera.unproject_position(u.global_position).distance_to(screen)
			if d < best_d:
				best_d = d
				best = u
		if best != null:
			return best
	return null


func _own_selection() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in selection:
		if u.team == Sim.BLUE:
			out.append(u)
	return out


# ------------------------------------------------------------------ orders

## R: radar aan of uit voor de hele selectie. Allemaal dezelfde kant op, volgens de eerste met een radar.
## #naverbrander: aan of uit voor elk geselecteerd jagerkoppel dat het mag.
func _toggle_afterburner() -> void:
	var jets: Array[Unit] = []
	for u in _own_selection():
		if u.kind == Unit.Kind.FIGHTER:
			jets.append(u)
	if jets.is_empty():
		return
	var lead: Unit = selected if selected in jets else jets[0]
	var on := not lead.afterburner
	for u in jets:
		if on and not u.can_afterburner():
			continue  # te weinig brandstof om hem aan te zetten
		u.afterburner = on
	if jets.size() == 1:
		Sim.say("%s: naverbrander %s" % [lead.display_name, "aan" if on else "uit"],
			Unit.WARN_COLOR if on else Color(0.85, 0.9, 1.0))


func _toggle_radar() -> void:
	# R is de snelle schakelaar: aan of uit. De derde stand ("alleen bij contact") kies je in de balk.
	# Alleen eenheden met een radar doen mee; anders bepaalt een tank zonder radar de stand.
	var radars: Array[Unit] = []
	for u in _own_selection():
		if u.radar_range_km > 0.0:
			radars.append(u)
	if radars.is_empty():
		return
	var lead: Unit = selected if selected in radars else radars[0]
	var mode := 1 if lead.radar_mode == 0 else 0
	for u in radars:
		u.radar_mode = mode
		u._apply_radar_order()
	var what: String = ["aan", "uit", "alleen bij contact"][mode]
	if selection.size() == 1:
		Sim.say("%s: radar %s" % [lead.display_name, what])
	else:
		Sim.say("%d radars: %s" % [selection.size(), what])


## Rechterklik. Op een vijandelijk contact: dat wordt het doel (jagers vliegen erop af).
## Op een eigen basis: landen of aanmeren. Anders: erheen; wie op de grond staat, stijgt op of vaart uit.
## Een groep verdeelt zich rond het punt.
func _order_move(screen: Vector2) -> void:
	var own := _own_selection()
	if own.is_empty():
		return
	var enemy := _enemy_at(screen)
	if enemy != null:
		var shooters := own.filter(func(u): return u.max_ammo > 0)
		if not shooters.is_empty():
			for u in shooters:
				u.order_attack(enemy)
			var who: String = shooters[0].display_name if shooters.size() == 1 else "%d eenheden" % shooters.size()
			Sim.say("%s: doel %s" % [who, enemy.seen_name(Sim.BLUE)], Unit.WARN_COLOR)
			_on_effect(enemy.position, Unit.RED_COLOR)
			return
	var base := _own_base_at(screen)
	if base != null:
		var users := own.filter(func(u): return u.movable and u.can_use_base(base))
		if not users.is_empty():
			for u in users:
				u.order_return(base)
			_on_effect(base.position, Unit.SELECT_COLOR)
			return
	var movers := own.filter(func(u): return u.movable)
	if movers.is_empty():
		return
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	if absf(dir.y) < 1e-6:
		return
	var t := -from.y / dir.y
	if t < 0.0:
		return
	var p := from + dir * t
	var n := movers.size()
	var spread := 0.0 if n == 1 else 6.0 * sqrt(float(n))  # km
	for i in n:
		var a := TAU * i / n
		movers[i].order_move(Vector3(p.x + cos(a) * spread, 0.0, p.z + sin(a) * spread))
	_on_effect(Vector3(p.x, 0.0, p.z), Unit.SELECT_COLOR)


## Een vijandelijk contact onder de muis (binnen 24 pixels) dat je radar ziet.
func _enemy_at(screen: Vector2) -> Unit:
	return _nearest_on_screen(screen, func(u): return u.team != Sim.BLUE and Sim.quality(Sim.BLUE, u) > 0)


## Een eigen basis onder de muis.
func _own_base_at(screen: Vector2) -> Unit:
	return _nearest_on_screen(screen, func(u): return u.team == Sim.BLUE and u.kind == Unit.Kind.BASE)


func _nearest_on_screen(screen: Vector2, accept: Callable) -> Unit:
	var best: Unit = null
	var best_d := 24.0
	for u in Sim.units:
		if not u.alive or u.kind == Unit.Kind.INTERCEPTOR or not accept.call(u):
			continue
		if camera.is_position_behind(u.global_position):
			continue
		var d := camera.unproject_position(u.global_position).distance_to(screen)
		if d < best_d:
			best_d = d
			best = u
	return best


## Vanuit het infopaneel: precies deze eenheden selecteren.
func select_units(list: Array, primary: Unit = null) -> void:
	_set_selection(list, primary)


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
	var slim := "--slim" in OS.get_cmdline_user_args()
	if slim:
		print("slimme speler: AWACS-radar uit zolang er vijandelijke jagers binnen 300 km zijn")
	var first_seen := {}
	var awacs_lost_at := -1.0
	var dt := 2.0
	for i in 5400:  # 3 uur speltijd
		if slim:
			_slim_awacs()
		Sim.tick(dt)
		if awacs_lost_at < 0.0 and _find_own(Unit.Kind.AWACS) == null:
			awacs_lost_at = Sim.game_time
		for t in Sim.contacts[Sim.BLUE]:
			if not first_seen.has(t) and t.kind == Unit.Kind.CRUISE_MISSILE:
				var m := t as Missile
				first_seen[t] = Geo.flat_distance(m.pos, m.aim)
	var dists: Array = first_seen.values()
	dists.sort()
	print("--- autotest klaar ---")
	print("speltijd: %s, golven: %d, rode koppels: %d" % [Hud._clock(Sim.game_time), red_ai.wave, red_ai.fighters_sent])
	print("stats: ", Sim.stats)
	if not dists.is_empty():
		print("kruisraketten eerst gezien op %d tot %d km van hun doel (mediaan %d km)" % [
			int(dists[0]), int(dists[-1]), int(dists[dists.size() / 2])])
	var alive_blue: Array[String] = []
	for u in Sim.units:
		if u.team == Sim.BLUE and u.kind != Unit.Kind.INTERCEPTOR:
			alive_blue.append(u.display_name)
	print("nog over: ", ", ".join(alive_blue))
	# De grondoorlog in één regel per wapensoort, zodat we de balans kunnen meten in plaats van gokken.
	var tank_hits: int = Sim.ground_hits.get(Unit.Kind.TANK, 0)
	var boat_hits: int = Sim.ground_hits.get(Unit.Kind.BOAT, 0)
	var base_hits: int = Sim.ground_hits.get(Unit.Kind.BASE, 0)
	print("SAM en jagers: %d keer uitgeweken, %d hinderlaagschoten, %d daarvan raak" % [
		Sim.evades, Sim.ambush_tries, Sim.ambush_hits])
	print("radars geraakt: EWR %d keer, AWACS %d keer; bommenwerpers gelanceerd: %d, neergeschoten: %d" % [
		Sim.ewr_hits, Sim.awacs_hits, red_ai.bombers_sent, Sim.bombers_down])
	print("grondoorlog: tanks %d treffers, boten %d, bases %d, %d verloren" % [
		tank_hits, boat_hits, base_hits, Sim.ground_losses.size()])
	if not Sim.ground_losses.is_empty():
		print("verloren door kanon of torpedo: ", ", ".join(Sim.ground_losses))
	print("AWACS: ", "verloren om %s" % Hud._clock(awacs_lost_at) if awacs_lost_at >= 0.0 else "overleefd")
	get_tree().quit()


## Wat een oplettende speler zou doen: de AWACS laten zwijgen als er jagers in de buurt zijn,
## en pas 10 minuten speltijd (30 s echt) na de laatste melding weer aanzetten.
var _slim_quiet_until := 0.0

func _slim_awacs() -> void:
	var awacs := _find_own(Unit.Kind.AWACS)
	if awacs == null:
		return
	for t in Sim.contacts[Sim.BLUE]:
		if is_instance_valid(t) and t.alive and t.kind == Unit.Kind.FIGHTER \
				and Geo.flat_distance(t.pos, awacs.pos) < 300.0:
			_slim_quiet_until = Sim.game_time + 600.0
	var on := Sim.game_time >= _slim_quiet_until
	if awacs.emitting != on:
		awacs.emitting = on
		Sim.say("AWACS: radar %s" % ("aan" if on else "uit"))


func _find_own(k: Unit.Kind) -> Unit:
	for u in Sim.units:
		if u.alive and u.team == Sim.BLUE and u.kind == k:
			return u
	return null


# ------------------------------------------------------------------ schermafbeelding zonder spelen
# godot --path . -- --shot=uit.png --warmup=3300 --cam=54.2,4.6,700 --select="Fregat Noord"
#   --select="A,B"          meerdere eenheden selecteren (de eerste staat in het paneel)
#   --follow                camera volgt de eerste geselecteerde
#   --box=x1,y1,x2,y2       een sleepbox in schermpixels: selecteert wat erin valt en tekent hem
#   --slim                  de AWACS-regel van de autotest ook hier toepassen tijdens het opwarmen
#   --move=x,y --after=s    rechterklik op dat schermpunt voor de selectie, dan s seconden speltijd verder
#   --queue="Basis:id;..."  bij de start bouwen, bijvoorbeeld "Vliegbasis Leeuwarden:koppel"
#   --attack="A>B"          eenheid A krijgt B als opgegeven doel (na het opwarmen)

var _shot_follow := false
var _shot_box := Rect2()
var _shot_move = null
var _shot_after := 0.0
var _shot_queue := ""
var _shot_attack := ""
var _shot_tab := -1
var _shot_alt := -1.0
var _shot_spawn := ""

func _parse_shot_args(args: PackedStringArray) -> bool:
	for a in args:
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
		elif a.begins_with("--warmup="):
			_shot_warmup = a.substr(9).to_float()
		elif a.begins_with("--select="):
			_shot_select = a.substr(9)
		elif a == "--follow":
			_shot_follow = true
		elif a == "--ab":
			_shot_ab = true
		elif a.begins_with("--move="):
			var m := a.substr(7).split(",")
			_shot_move = Vector2(m[0].to_float(), m[1].to_float())
		elif a.begins_with("--after="):
			_shot_after = a.substr(8).to_float()
		elif a.begins_with("--queue="):
			_shot_queue = a.substr(8)
		elif a.begins_with("--attack="):
			_shot_attack = a.substr(9)
		elif a.begins_with("--tab="):
			_shot_tab = a.substr(6).to_int()
		elif a.begins_with("--alt="):
			_shot_alt = a.substr(6).replace(",", ".").to_float()
		elif a.begins_with("--spawn="):
			_shot_spawn = a.substr(8)
		elif a.begins_with("--box="):
			var b := a.substr(6).split(",")
			_shot_box = Rect2(b[0].to_float(), b[1].to_float(), 0, 0).expand(Vector2(b[2].to_float(), b[3].to_float()))
		elif a.begins_with("--cam="):
			var p := a.substr(6).split(",")
			camera.focus_on(Geo.to_map(p[0].to_float(), p[1].to_float()), p[2].to_float())
			if p.size() > 3:
				camera.yaw = deg_to_rad(p[3].to_float())
	return _shot_path != ""


func _named(n: String) -> Unit:
	for u in Sim.units:
		if u.alive and u.display_name == n.strip_edges():
			return u
	return null


func _take_shot() -> void:
	Sim.running = false
	if _shot_tab >= 0 and hud != null and hud.panel != null:
		hud.panel._set_tab(_shot_tab)
	var slim := "--slim" in OS.get_cmdline_user_args()
	for item in _shot_queue.split(";", false):
		var parts := item.split(":")
		var b := _named(parts[0])
		if b:
			Production.queue(b, parts[1])
	for i in int(_shot_warmup / 2.0):
		if slim:
			_slim_awacs()
		Sim.tick(2.0)
	Sim.alpha = 1.0
	await get_tree().process_frame
	# Een nieuwe eenheid voor de foto moet er staan vóór de selectie, anders valt er niets te kiezen.
	if _shot_spawn != "":
		var base: Unit = _named("Vliegbasis Leeuwarden") if _shot_spawn == "tank" else _named("Marinehaven Den Helder")
		if base != null:
			var spot := Land.find_spot(base.pos, _shot_spawn == "tank", 4.0 if _shot_spawn == "tank" else 10.0, 30.0)
			var made: Unit = UnitFactory.tank("Tank 1", spot) if _shot_spawn == "tank" else UnitFactory.boat("MTB 1", spot)
			Sim.add_unit(made)
			await get_tree().process_frame
	if _shot_select != "":
		var names := _shot_select.split(",")
		var picked: Array[Unit] = []
		for n in names:
			for u in Sim.units:
				if u.alive and u.display_name == n.strip_edges() and not u in picked:
					picked.append(u)
					break
		_set_selection(picked)
		if _shot_ab:
			for u in picked:
				if u.kind == Unit.Kind.FIGHTER:
					u.afterburner = true
		if (_shot_follow or names.size() == 1) and selected:
			camera.follow = selected
	for i in 4:
		await get_tree().process_frame
	if _shot_alt >= 0.0:
		var fly: Unit = selected if selected != null and selected.is_aircraft() else null
		if fly == null:
			for u in Sim.units:
				if u.is_aircraft() and u.team == Sim.BLUE:
					fly = u
					break
		if fly != null:
			fly.set_alt_km(_shot_alt)
			await get_tree().process_frame
	if _shot_box.size != Vector2.ZERO:
		_box_select(_shot_box, false)
		hud.select_box.show_rect(_shot_box)
	if _shot_attack != "":
		var ab := _shot_attack.split(">")
		var a := _named(ab[0])
		var t := _named(ab[1])
		if a and t:
			a.order_attack(t)
	if _shot_move != null:
		_order_move(_shot_move)
	for i in int(_shot_after / 2.0):
		Sim.tick(2.0)
	Sim.alpha = 1.0
	for i in 10:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_path)
	print("schermafbeelding: ", _shot_path, "  selectie: ", ", ".join(selection.map(func(u): return u.display_name)))
	get_tree().quit()
