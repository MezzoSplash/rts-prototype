class_name Unit
extends Node3D
## Eén eenheid. De simulatie gebruikt alleen de getallen hieronder en pos/prev_pos;
## _process tekent het model (op ware grootte), het symbool, de naam en de radarringen.

enum Kind { EWR, SAM, SHIP, FIGHTER, AWACS, BASE, CRUISE_MISSILE, ARM, INTERCEPTOR }

const KIND_NAMES := {
	Kind.EWR: "Vroegtijdige-waarschuwingsradar (EWR)",
	Kind.SAM: "Luchtverdediging (SAM)",
	Kind.SHIP: "Luchtverdedigingsfregat",
	Kind.FIGHTER: "Jagers (koppel van twee)",
	Kind.AWACS: "Vliegende radar (AWACS)",
	Kind.BASE: "Basis (doelwit)",
	Kind.CRUISE_MISSILE: "Kruisraket",
	Kind.ARM: "Antiradarraket (ARM)",
	Kind.INTERCEPTOR: "Onderschepper",
}
const BLUE_COLOR := Color(0.38, 0.68, 1.0)
const RED_COLOR := Color(1.0, 0.32, 0.26)
const UNKNOWN_COLOR := Color(1.0, 0.85, 0.25)
const SELECT_COLOR := Color(1.0, 0.95, 0.55)
const GOOD_COLOR := Color(0.6, 1.0, 0.65)
const WARN_COLOR := Color(1.0, 0.6, 0.2)
const RED_MISSILE_COLOR := Color(1.0, 0.45, 0.35)
const LOW_TARGET_M := 30.0     ## kruisraketten vliegen op ~30 m
const HIGH_TARGET_M := 9000.0  ## vliegtuigen op ~9 km

# --- simulatie ---
var team := 0
var kind: Kind = Kind.BASE
var display_name := ""
var pos := Vector3.ZERO              ## km; y = hoogte in km
var prev_pos := Vector3.ZERO
var alive := true
var health := 1                      ## bij jagers: aantal toestellen in het koppel
var max_health := 1
var height_m := 10.0                 ## hoogte boven zee voor de radarhorizon (mast, gebouw)
var detect_factor := 1.0             ## 1 = vliegtuig of schip; 0,5 = kruisraket (klein en laag); 1,5 = AWACS (groot)
var hit_factor := 1.0                ## hoe makkelijk te raken: trefkans = pk van de schutter x dit getal
var model_size_km := 0.05            ## echte lengte, om te wisselen tussen model en symbool

var speed_kmh := 0.0
var cruise_alt_km := 0.0
var movable := false
var destination = null               ## Vector3 of null
var loiter_radius_km := 0.0          ## vliegtuigen cirkelen rond hun bestemming
var home: Unit = null                ## jagers herbewapenen hier

var radar_range_km := 0.0
var antenna_m := 0.0
var radar_quality := 0               ## 1 = contact, 2 = geidentificeerd, 3 = vuurklaar
var emitting := false
var passive_range_km := 0.0          ## passieve sensor: ziet zendende radars van de tegenstander (niveau 1)
var tracks: Array[Unit] = []         ## wat deze eenheid deze stap met haar sensoren ziet (vult Sim)

var weapon_name := ""
var weapon_range_km := 0.0
var ammo := 0
var max_ammo := 0
var channels := 0                    ## hoeveel doelen tegelijk
var pk := 0.7                        ## trefkans per onderschepper
var interceptor_speed_kmh := 3700.0
var reload_game_s := 0.0             ## seconden speltijd per herladen raket
var _reload_timer := 0.0
var _my_interceptors: Array[Unit] = []

# --- beeld ---
var selected := false
var model: Node3D
var icon: Sprite3D
var label: Label3D
var _icon_px := 0.0006
var _ring_radar: MeshInstance3D
var _ring_low: MeshInstance3D
var _ring_weapon: MeshInstance3D
var _built := false
var _q := 3
var _shown_jets := 2


func kind_name() -> String:
	return KIND_NAMES.get(kind, "?")


func short_name() -> String:
	match kind:
		Kind.CRUISE_MISSILE:
			return "kruisraket"
		Kind.ARM:
			return "ARM"
	return display_name


func is_air_threat() -> bool:
	return kind == Kind.CRUISE_MISSILE or kind == Kind.ARM


func is_aircraft() -> bool:
	return kind == Kind.FIGHTER or kind == Kind.AWACS


## Waar deze eenheid op kan schieten: raketten en vliegtuigen.
func can_engage(t: Unit) -> bool:
	return t.is_air_threat() or t.is_aircraft()


## Tot waar de radar vliegtuigen (x) en laagvliegende kruisraketten (y) ziet, met de radarhorizon.
func coverage_km() -> Vector2:
	var antenna := antenna_m + cruise_alt_km * 1000.0
	var high_r := minf(radar_range_km, Geo.radar_horizon_km(antenna, HIGH_TARGET_M))
	var low_r := minf(radar_range_km * 0.5, Geo.radar_horizon_km(antenna, LOW_TARGET_M))
	return Vector2(high_r, low_r)


## De doelen waar nu een eigen raket naartoe vliegt.
func engaged_targets() -> Array[Unit]:
	var out: Array[Unit] = []
	for m in _my_interceptors:
		if is_instance_valid(m) and m.alive:
			var t: Unit = (m as Missile).target
			if is_instance_valid(t) and t.alive and not t in out:
				out.append(t)
	return out


# ------------------------------------------------------------------ simulatie

func sim_tick(dt: float) -> void:
	if movable and destination != null and speed_kmh > 0.0:
		_move(dt)


func _move(dt: float) -> void:
	var step := speed_kmh * dt / 3600.0
	var dest: Vector3 = destination
	var flat := Vector2(dest.x - pos.x, dest.z - pos.z)
	var dist := flat.length()
	if loiter_radius_km > 0.0 and dist <= loiter_radius_km + step:
		if dist < loiter_radius_km * 0.9:
			# eerst naar de rand van de cirkel
			var out := Vector2(pos.x - dest.x, pos.z - dest.z)
			if out.length() < 0.001:
				out = Vector2(1, 0)
			out = out.normalized()
			pos.x += out.x * step
			pos.z += out.y * step
		else:
			# met de klok mee rond de bestemming
			var ang := atan2(pos.z - dest.z, pos.x - dest.x) + step / loiter_radius_km
			pos.x = dest.x + cos(ang) * loiter_radius_km
			pos.z = dest.z + sin(ang) * loiter_radius_km
		pos.y = cruise_alt_km
		return
	if dist <= step:
		pos = Vector3(dest.x, cruise_alt_km, dest.z)
		if loiter_radius_km <= 0.0:
			destination = null
		return
	pos.x += flat.x / dist * step
	pos.z += flat.y / dist * step
	pos.y = cruise_alt_km


func sim_engage(dt: float) -> void:
	_reload(dt)
	if weapon_range_km <= 0.0 or ammo <= 0:
		return
	var still: Array[Unit] = []
	for m in _my_interceptors:
		if is_instance_valid(m) and m.alive:
			still.append(m)
	_my_interceptors = still
	var busy := _my_interceptors.size()
	if busy >= channels:
		return
	var options: Array = []
	for t in Sim.units:
		if not t.alive or t.team == team or not can_engage(t):
			continue
		if Sim.quality(team, t) < 3:
			continue  # alleen schieten op een vuurklaar spoor (eigen radar of datalink)
		if Sim.engaged.get(t, 0) > 0:
			continue
		var d := pos.distance_to(t.pos)
		if d <= weapon_range_km:
			options.append([_target_score(t, d), t])
	options.sort_custom(func(a, b): return a[0] < b[0])
	for o in options:
		if busy >= channels or ammo <= 0:
			break
		_launch_at(o[1])
		busy += 1


## Lager = eerder aan de beurt. Rode jagers gaan eerst op de AWACS af; verder het dichtstbijzijnde doel.
func _target_score(t: Unit, d: float) -> float:
	if team == Sim.RED and t.kind == Kind.AWACS:
		return d - 1000.0
	return d


func _launch_at(t: Unit) -> void:
	ammo -= 1
	var m := UnitFactory.interceptor(self, t)
	Sim.add_unit(m)
	_my_interceptors.append(m)
	Sim.engaged[t] = Sim.engaged.get(t, 0) + 1
	if team == Sim.BLUE:
		Sim.stats["fired"] += 1
	else:
		Sim.say("%s vuurt een raket af op %s" % [display_name, t.display_name], WARN_COLOR)


func _reload(dt: float) -> void:
	if max_ammo <= 0 or ammo >= max_ammo or reload_game_s <= 0.0:
		return
	if kind == Kind.FIGHTER:
		# jagers herbewapenen alleen boven hun eigen vliegbasis
		if not is_over_home():
			_reload_timer = 0.0
			return
	_reload_timer += dt
	if _reload_timer >= reload_game_s:
		_reload_timer -= reload_game_s
		ammo += 1


func is_over_home() -> bool:
	return is_instance_valid(home) and home.alive and Geo.flat_distance(pos, home.pos) <= 25.0


## Eén treffer. Een koppel jagers verliest dan één toestel; een basis een deel van haar staat.
func take_hit(cause: String) -> void:
	if not alive:
		return
	health -= 1
	Sim.effect.emit(pos, RED_COLOR if team == Sim.BLUE else Color.WHITE)
	if health <= 0:
		destroy(cause)
		return
	var color := RED_COLOR if team == Sim.BLUE else GOOD_COLOR
	if kind == Kind.FIGHTER:
		Sim.say("%s verliest een toestel door %s (%d over)" % [display_name, cause, health], color)
	else:
		Sim.say("%s geraakt door %s (%d/%d)" % [display_name, cause, health, max_health], color)


func destroy(cause: String) -> void:
	if not alive:
		return
	alive = false
	Sim.effect.emit(pos, RED_COLOR if team == Sim.BLUE else Color.WHITE)
	if kind == Kind.INTERCEPTOR:
		return
	if team == Sim.BLUE:
		Sim.stats["lost"] += 1
		Sim.say("%s vernietigd door %s" % [display_name, cause], RED_COLOR)
	elif is_aircraft():
		Sim.stats["kills"] += 1
		Sim.say("%s neergeschoten door %s" % [display_name, cause], GOOD_COLOR)


# ------------------------------------------------------------------ beeld

func build_visuals() -> void:
	if _built:
		return
	_built = true
	model = Node3D.new()
	add_child(model)
	UnitModels.build(self)

	icon = Sprite3D.new()
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.fixed_size = true
	icon.no_depth_test = true
	icon.render_priority = 10
	icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	icon.texture = _icon_texture(3)
	_icon_px = 0.00042 if _is_missile() else 0.0006
	icon.pixel_size = _icon_px
	add_child(icon)

	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.fixed_size = true
	label.no_depth_test = true
	label.render_priority = 11
	label.outline_render_priority = 10
	label.font_size = 28
	label.outline_size = 8
	label.pixel_size = 0.00048
	label.offset = Vector2(0, -44)
	label.modulate = Color(0.92, 0.95, 1.0)
	label.outline_modulate = Color(0, 0, 0, 0.85)
	label.text = display_name
	label.visible = not _is_missile()
	add_child(label)

	if team == Sim.BLUE and radar_range_km > 0.0:
		var cov := coverage_km()
		_ring_radar = Draw.ring(cov.x, Color(BLUE_COLOR, 0.28))
		_ring_low = Draw.ring(cov.y, Color(0.3, 0.95, 1.0, 0.75))
		add_child(_ring_radar)
		add_child(_ring_low)
	if team == Sim.BLUE and weapon_range_km > 0.0:
		_ring_weapon = Draw.ring(weapon_range_km, Color(1.0, 0.62, 0.2, 0.85))
		add_child(_ring_weapon)


func _is_missile() -> bool:
	return kind == Kind.CRUISE_MISSILE or kind == Kind.ARM or kind == Kind.INTERCEPTOR


func _icon_texture(q: int) -> Texture2D:
	if kind == Kind.INTERCEPTOR:
		return Icons.get_texture("dot", Color(1, 1, 1) if team == Sim.BLUE else RED_MISSILE_COLOR)
	if team == Sim.BLUE:
		var shape := "circle" if is_aircraft() else "square"
		return Icons.get_texture(shape, SELECT_COLOR if selected else BLUE_COLOR)
	if q <= 1:
		return Icons.get_texture("unknown", SELECT_COLOR if selected else UNKNOWN_COLOR)
	return Icons.get_texture("diamond", SELECT_COLOR if selected else RED_COLOR)


func _process(_delta: float) -> void:
	if not alive or not _built:
		return
	position = prev_pos.lerp(pos, Sim.alpha)
	_face_motion()
	# de speler is blauw; raketten in de lucht zie je altijd (raketwaarschuwing)
	_q = 3 if kind == Kind.INTERCEPTOR else Sim.quality(Sim.BLUE, self)
	visible = _q > 0
	if not visible:
		return
	icon.texture = _icon_texture(_q)
	icon.pixel_size = _icon_px * (1.35 if selected else 1.0)
	if kind == Kind.FIGHTER and health < _shown_jets:
		_hide_lost_jets()
	var cam := get_viewport().get_camera_3d()
	var zoomed_out := false
	if cam:
		_update_lod(cam)
		zoomed_out = cam is RtsCamera and (cam as RtsCamera).distance > 320.0
	_update_label(zoomed_out)
	_update_rings()


## Het model van een koppel heeft per toestel 3 delen; verloren toestellen verdwijnen.
func _hide_lost_jets() -> void:
	_shown_jets = maxi(health, 0)
	for i in model.get_child_count():
		model.get_child(i).visible = i < _shown_jets * 3


func _face_motion() -> void:
	var d := pos - prev_pos
	if not _is_missile():
		d.y = 0.0
	if d.length_squared() < 1e-14:
		return
	d = d.normalized()
	var up := Vector3.UP if absf(d.y) < 0.98 else Vector3.BACK
	basis = Basis.looking_at(d, up)


func _update_lod(cam: Camera3D) -> void:
	var dist := maxf(cam.global_position.distance_to(global_position), 0.00001)
	var screen_h := get_viewport().get_visible_rect().size.y
	var px := model_size_km / dist * screen_h / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	model.visible = px > 3.0 and _q >= 2
	icon.visible = px < 28.0


func _update_label(zoomed_out: bool) -> void:
	if _is_missile():
		return
	# ver uitgezoomd alleen namen van wat beweegt of geselecteerd is, anders wordt het een brij
	var shown := (team == Sim.BLUE or _q >= 2) and (not zoomed_out or movable or selected)
	label.visible = shown
	if not shown:
		return
	var t := display_name
	if kind == Kind.BASE:
		t = "%s %d/%d" % [display_name, health, max_health]
	elif max_ammo > 0 and team == Sim.BLUE:
		t = "%s  %d/%d" % [display_name, ammo, max_ammo]
	if kind == Kind.FIGHTER and health < max_health:
		t += "  (%d toestel)" % health
	if radar_range_km > 0.0 and not emitting and team == Sim.BLUE:
		t += "  (radar uit)"
	label.text = t
	label.modulate = SELECT_COLOR if selected else Color(0.92, 0.95, 1.0)


func _update_rings() -> void:
	var sea := -position.y + 0.01
	for r in [_ring_radar, _ring_low]:
		if r:
			r.visible = emitting
			r.position.y = sea
	if _ring_weapon:
		_ring_weapon.visible = selected
		_ring_weapon.position.y = sea


func alt_text() -> String:
	if pos.y >= 1.0:
		return "%.0f km" % pos.y
	return "%d m" % int(round(pos.y * 1000.0))
