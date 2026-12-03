class_name Unit
extends Node3D
## Eén eenheid. De simulatie gebruikt alleen de getallen hieronder en pos/prev_pos;
## _process tekent het model (op ware grootte), het symbool, de naam en de radarringen.

enum Kind { EWR, SAM, SHIP, FIGHTER, AWACS, BASE, CRUISE_MISSILE, ARM, INTERCEPTOR, TANK, BOAT, BOMBER }

const KIND_NAMES := {
	Kind.EWR: "Vroegtijdige-waarschuwingsradar (EWR)",
	Kind.SAM: "Luchtverdediging (SAM)",
	Kind.SHIP: "Luchtverdedigingsfregat",
	Kind.TANK: "Gevechtstank",
	Kind.BOAT: "Motortorpedoboot",
	Kind.BOMBER: "Bommenwerper",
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
const MIN_MODEL_PX := 44.0   ## een model mag op het beeld nooit kleiner dan dit
const MODEL_VIEW_KM := 5.0   ## onder deze camerahoogte toont elke eenheid haar model in plaats van het icoon
const SINGLE_JET_KM := 0.019 ## één toestel van een koppel: de minimale grootte geldt per toestel
const RETURN_FIRE_S := 600.0   ## zo lang na een treffer vuurt een eenheid met "alleen terugvuren" nog terug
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
var speed_idx := 2                        ## index in UnitFactory.SPEED_STEPS
var ground := 0                           ## 1 = alleen land, 2 = alleen water, 0 = lucht, maakt niet uit
var fire_interval_s := 0.0                ## seconden speltijd tussen twee schoten (direct vuur)
var fire_left_s := 0.0                    ## hoeveel daarvan er nog op de teller staat
var weapon_damage := 1                    ## punten schade per treffer (zie CLAUDE.md)
var direct_fire := false                  ## kanon of torpedo's in plaats van raketten
# Staande orders (zie het ontwerpdocument): vuren vrij / alleen terugvuren / niet vuren, en de radar
# altijd aan, altijd uit of alleen aan als er contact in de buurt is.
var fire_mode := 0                        ## 0 = vrij, 1 = alleen terugvuren, 2 = niet vuren
var radar_mode := 0                       ## 0 = altijd aan, 1 = altijd uit, 2 = alleen bij contact
var last_hit_time := -1e9
var from_ambush := false                  ## deze raket komt van een SAM die niet zond: hinderlaag                 ## wanneer hijzelf het laatst geraakt werd (speltijd)
var ammo_unlimited := false               ## een basis verdedigt zich zonder munitieteller
var ammo_noun := "raketten"               ## wat er in het wapenmagazijn ligt, voor het paneel
var model_note := ""                      ## basis: "haven" of "vliegbasis", voor de regel onder het plaatje
var movable := false
var destination = null               ## Vector3 of null
var loiter_radius_km := 0.0          ## vliegtuigen cirkelen rond hun bestemming
var home: Unit = null                ## eigen basis: hier landen of aanmeren ze bij weinig brandstof

var radar_range_km := 0.0
## Halve openingshoek van de radar, in graden. 180 = rondom (grondradar, fregat, AWACS-dome);
## een jager kijkt alleen vooruit, dus die staat op 60 (een kegel van 120 graden).
var radar_arc_deg := 180.0
var antenna_m := 0.0
var radar_quality := 0               ## 1 = contact, 2 = geidentificeerd, 3 = vuurklaar
var emitting := false
## Radarwaarschuwing (RWR): hoort rondom dat een vijandelijke radar ons beschijnt, met richting en
## soort maar zonder positie. Reikt verder dan de radar van de zender zelf, want het is eenrichting-
## verkeer. 0 = geen RWR aan boord.
var rwr_range_km := 0.0
var rwr_alerts: Array[Dictionary] = [] ## per stap gevuld door Sim: {bearing_deg, kind, strength, emitter}
var passive_range_km := 0.0          ## oude passieve sensor (alleen nog voor niet-vliegtuigen)
var tracks: Array[Unit] = []         ## wat deze eenheid deze stap met haar sensoren ziet (vult Sim)

var weapon_name := ""
var weapon_range_km := 0.0
var ammo := 0
var max_ammo := 0
var channels := 0                    ## hoeveel doelen tegelijk
var pk := 0.7                        ## trefkans per onderschepper
var interceptor_speed_kmh := 3700.0
var reload_game_s := 0.0             ## seconden speltijd per herladen raket, overal (SAM's hebben hun eigen voorraad)
var dock_reload_s := 0.0             ## seconden speltijd per raket als hij op een basis staat of in de haven ligt
var loadout := ""                    ## jagers: gekozen bewapening (zie UnitFactory.LOADOUTS)
var per_jet_ammo := 0                ## jagers: raketten per toestel
var priority_target: Unit = null     ## door de speler opgegeven doel: daar schiet hij eerst op
var chase := false                   ## jagers: achter het opgegeven doel aan vliegen
var _reload_timer := 0.0
var _my_interceptors: Array[Unit] = []

# --- bases, brandstof en terugkeren ---
var can_land := false                ## basis: vliegtuigen kunnen hier landen
var can_dock := false                ## basis: schepen kunnen hier aanmeren
var income_per_hour := 0.0           ## basis: budget per uur speltijd (minder als hij beschadigd is)
var build_options: Array[String] = []  ## basis: wat je hier kunt bouwen (zie Production)
var build_queue: Array = []          ## basis: [{ "id": String, "left_s": float }]
var parked_at: Unit = null           ## op de grond (vliegtuig) of in de haven (schip)
var return_to: Unit = null           ## onderweg om hier te landen of aan te meren
var fuel_s := 0.0                    ## brandstof in seconden speltijd
var afterburner := false             ## naverbrander aan: sneller, meer verbruik, beter zichtbaar
var max_fuel_s := 0.0                ## 0 = heeft geen brandstof nodig
var _resume_point = null             ## na automatisch tanken weer hierheen (Vector3 of null)
var _was_emitting := true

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
var heading_deg := 0.0               ## 0 = noord (-z), met de klok mee: waar de neus heen wijst
var _shown_jets := -1


const BINGO_RESERVE_S := 900.0       ## 15 minuten speltijd reserve: dan keren vliegtuigen zelf terug
const REFUEL_FULL_S := 1200.0        ## 20 minuten speltijd om op de grond vol te tanken
const FLIGHT_NAMES := ["", "Jager (één toestel)", "Jagers (koppel van twee)", "Jagers (vlucht van drie)", "Jagers (vlucht van vier)"]
const MAX_JETS := 4


## Eén regel over deze eenheid, voor de tab Status: staat, snelheid en waar hij is.
## Ook bruikbaar zonder paneel, zodat een test kan controleren dat de tab niet leeg is.
func status_text() -> String:
	var bits := PackedStringArray()
	bits.append("staat %d/%d" % [health, max_health])
	if movable:
		if destination == null:
			bits.append("stil")
		else:
			bits.append("%d km/u onderweg" % int(move_speed_kmh()))
	else:
		bits.append("ligt stil")
	var p := pos
	var ll := Geo.to_latlon(p)
	bits.append(("positie %.1f° N %.1f° O" % [ll.x, ll.y]).replace(".", ","))
	if ground == 1:
		bits.append("op land")
	elif ground == 2:
		bits.append("op water")
	if parked_at != null and is_instance_valid(parked_at):
		bits.append("aan de grond op %s" % parked_at.display_name if is_aircraft() else "in de haven van %s" % parked_at.display_name)
	return " · ".join(bits)


func kind_name() -> String:
	if kind == Kind.FIGHTER:
		return FLIGHT_NAMES[clampi(health, 1, MAX_JETS)]
	return KIND_NAMES.get(kind, "?")


## Hoe een ander team dit contact noemt: zonder identificatie alleen "onbekend contact".
func seen_name(viewer_team: int) -> String:
	if team == viewer_team or Sim.quality(viewer_team, self) >= 2:
		return short_name()
	return "onbekend contact"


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
	return kind == Kind.FIGHTER or kind == Kind.AWACS or kind == Kind.BOMBER


## Waar deze eenheid op kan schieten: raketten en vliegtuigen in de lucht (niet op de grond).
func can_engage(t: Unit) -> bool:
	if ground == 1:
		# Een kanon is voor wat er op het land rondrijdt; een vliegbasis of haven is werk voor
		# kruisraketten en geen doel voor een tank.
		return t.is_ground_target() and t.kind != Kind.BASE
	if ground == 2:
		return t.is_sea_target()
	if direct_fire and kind == Kind.BASE:
		return t.is_ground_target()   # een basis verdedigt zich tegen wat over land aan komt
	return (t.is_air_threat() or t.is_aircraft()) and t.parked_at == null


## Doelen op het land: tanks, en de vaste opstellingen (SAM, EWR, een vliegbasis of haven).
func is_ground_target() -> bool:
	return alive and (kind == Kind.TANK or kind == Kind.SAM or kind == Kind.EWR or kind == Kind.BASE)


## Doelen op het water: schepen en boten.
func is_sea_target() -> bool:
	return alive and (kind == Kind.SHIP or kind == Kind.BOAT)


func is_parked() -> bool:
	return parked_at != null


## Bases van dit team waar deze eenheid kan landen of aanmeren. Ongetypeerd, want b kan al opgeruimd zijn.
func can_use_base(b) -> bool:
	if b == null or not is_instance_valid(b) or not b.alive or b.kind != Kind.BASE or b.team != team:
		return false
	return (is_aircraft() and b.can_land) or (kind == Kind.SHIP and b.can_dock)


## De eigen basis als die nog bestaat, anders de dichtstbijzijnde waar hij terecht kan.
func nearest_base() -> Unit:
	if can_use_base(home):
		return home
	var best: Unit = null
	var best_d := INF
	for b in Sim.units:
		if can_use_base(b):
			var d := Geo.flat_distance(pos, b.pos)
			if d < best_d:
				best_d = d
				best = b
	return best


## Wat er op deze basis staat of ligt.
func parked_units() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in Sim.units:
		if u.alive and u.parked_at == self:
			out.append(u)
	return out


func seconds_to(p: Vector3) -> float:
	return Geo.flat_distance(pos, p) / maxf(speed_kmh, 1.0) * 3600.0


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
	if kind == Kind.BASE:
		Production.tick(self, dt)
		return
	_apply_radar_order()
	if parked_at != null:
		_tick_parked(dt)
		return
	if max_fuel_s > 0.0:
		_burn_fuel(dt)
		if not alive:
			return
	if chase:
		_update_chase()
	if return_to != null:
		if not can_use_base(return_to):
			return_to = null  # de basis is weg
			_resume_point = null
		else:
			destination = Vector3(return_to.pos.x, cruise_alt_km, return_to.pos.z)
	if movable and destination != null and speed_kmh > 0.0:
		_move(dt)
	if return_to != null and Geo.flat_distance(pos, return_to.pos) < 2.0:
		park_at(return_to)
	_update_heading()


## De neus wijst waar we heen gaan; stil hangen houdt de laatste koers.
func _update_heading() -> void:
	var d := Vector3(pos.x - prev_pos.x, 0.0, pos.z - prev_pos.z)
	if d.length_squared() < 1e-12:
		return
	heading_deg = fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)


## Ligt `to` binnen de radarkegel? Rondom (180) is altijd waar; een jager kijkt alleen vooruit.
func in_radar_arc(to: Vector3) -> bool:
	if radar_arc_deg >= 179.5:
		return true
	var d := Vector3(to.x - pos.x, 0.0, to.z - pos.z)
	if d.length_squared() < 1e-12:
		return true
	var bearing := rad_to_deg(atan2(d.x, -d.z))
	var off := fposmod(bearing - heading_deg + 540.0, 360.0) - 180.0
	return absf(off) <= radar_arc_deg


## De sterkste melding van de radarwaarschuwing, of een lege dictionary.
func rwr_peak() -> Dictionary:
	var best := {}
	for a in rwr_alerts:
		if best.is_empty() or int(a["strength"]) > int(best["strength"]):
			best = a
	return best


func _move(dt: float) -> void:
	var before := pos
	var step := move_speed_kmh() * dt / 3600.0
	var dest: Vector3 = destination
	var flat := Vector2(dest.x - pos.x, dest.z - pos.z)
	var dist := flat.length()
	var loiter := 0.0 if return_to != null else loiter_radius_km
	if loiter > 0.0 and dist <= loiter + step:
		if dist < loiter * 0.9:
			# eerst naar de rand van de cirkel
			var out := Vector2(pos.x - dest.x, pos.z - dest.z)
			if out.length() < 0.001:
				out = Vector2(1, 0)
			out = out.normalized()
			pos.x += out.x * step
			pos.z += out.y * step
		else:
			# met de klok mee rond de bestemming
			var ang := atan2(pos.z - dest.z, pos.x - dest.x) + step / loiter
			pos.x = dest.x + cos(ang) * loiter
			pos.z = dest.z + sin(ang) * loiter
		pos.y = cruise_alt_km
		return
	if dist <= step:
		pos = Vector3(dest.x, cruise_alt_km, dest.z)
		if loiter <= 0.0 and return_to == null:
			destination = null
		return
	pos.x += flat.x / dist * step
	pos.z += flat.y / dist * step
	pos.y = cruise_alt_km
	_keep_on_ground(before)


## Een tank hoort op land, een boot op water. Zou de stap het verkeerde terrein in gaan, dan blijft hij
## staan op de kust en vervalt de opdracht; dat is beter dan een tank die over zee rijdt.
## Schade oplopen. Elke treffer kost punten; op nul is de eenheid weg.
func take_damage(points: int, bron: String) -> void:
	if not alive:
		return
	health -= points
	last_hit_time = Sim.game_time
	if kind == Kind.EWR:
		Sim.ewr_hits += 1
	elif kind == Kind.AWACS:
		Sim.awacs_hits += 1
	if health > 0:
		if team == Sim.BLUE:
			Sim.say("%s: getroffen door %s, staat %d/%d" % [display_name, bron, health, max_health], WARN_COLOR)
		return
	health = 0
	Sim.ground_losses.append("%s door %s" % [display_name, bron])
	destroy("het vuur van %s" % bron)


func _keep_on_ground(before: Vector3) -> void:
	if ground == 0:
		return
	var want_land := ground == 1
	if Land.is_land(pos) == want_land:
		return
	pos = before
	destination = null
	if team == Sim.BLUE:
		Sim.say("%s: daar kan hij niet komen" % display_name, WARN_COLOR)


# ------------------------------------------------------------------ orders (van de speler of de AI)

## Ergens heen. Staat hij op een basis, dan stijgt hij op of vaart hij uit.
func order_move(p: Vector3) -> void:
	leave_base()
	return_to = null
	chase = false
	_resume_point = null
	destination = Vector3(p.x, cruise_alt_km, p.z)


## Naar een basis om te landen of aan te meren.
func order_return(b: Unit) -> void:
	if not can_use_base(b) or parked_at == b:
		return
	leave_base()
	chase = false
	return_to = b
	destination = Vector3(b.pos.x, cruise_alt_km, b.pos.z)


## Dit doel eerst. Jagers vliegen erop af; SAM's en schepen schieten erop zodra het binnen bereik is.
func order_attack(t: Unit) -> void:
	if max_ammo <= 0 or t == null or t.team == team:
		return
	priority_target = t
	if kind == Kind.FIGHTER:
		leave_base()
		return_to = null
		_resume_point = null
		chase = true


func clear_target() -> void:
	priority_target = null
	if chase:
		chase = false
		destination = Vector3(pos.x, cruise_alt_km, pos.z)  # cirkelt waar hij is


func park_at(b: Unit, quiet := false) -> void:
	var spot := b.parked_units().size()
	parked_at = b
	return_to = null
	chase = false
	priority_target = null
	destination = null
	_was_emitting = emitting
	if is_aircraft():
		emitting = false  # op de grond staat de radar uit
	# naast elkaar op het platform of de kade, zodat je ze apart kunt aanklikken
	pos = b.pos + Vector3(-0.8 + 0.4 * (spot % 5), 0.0, 0.5 + 0.45 * (spot / 5))
	prev_pos = pos
	if not quiet and team == Sim.BLUE:
		Sim.say("%s %s %s" % [display_name, "is geland op" if is_aircraft() else "ligt aan in", b.display_name])


func leave_base() -> void:
	if parked_at == null:
		return
	parked_at = null
	emitting = _was_emitting
	pos.y = cruise_alt_km


func _tick_parked(dt: float) -> void:
	if not is_instance_valid(parked_at) or not parked_at.alive:
		destroy("de aanval op de basis")  # de basis is weg, en wat erop stond ook
		return
	if max_fuel_s > 0.0:
		fuel_s = minf(max_fuel_s, fuel_s + max_fuel_s * dt / REFUEL_FULL_S)
	# automatisch teruggekomen: vol en geladen? dan terug naar de patrouille
	if _resume_point != null and fuel_s >= max_fuel_s and ammo >= max_ammo:
		var p: Vector3 = _resume_point
		order_move(p)
		Sim.say("%s is bijgetankt en geladen, en gaat terug naar zijn patrouille" % display_name)


## De snelheid waarmee hij nu vliegt: met de naverbrander erbij.
func move_speed_kmh() -> float:
	var base := speed_kmh * float(UnitFactory.SPEED_STEPS[clampi(speed_idx, 0, UnitFactory.SPEED_STEPS.size() - 1)])
	if afterburner and kind == Kind.FIGHTER:
		return base * UnitFactory.AFTERBURNER_SPEED
	return base


## De eigen radarhorizon tegen een laagvliegend doel op de huidige hoogte. Dit is de grens die je voelt
## als je laag gaat: een kruisraket op 30 m zie je van 100 m hoogte maar 64 km ver, van 8 km bijna 400.
func own_horizon_km() -> float:
	return Geo.radar_horizon_km(antenna_m + cruise_alt_km * 1000.0, LOW_TARGET_M)


## Vliegt hij zo laag dat zijn eigen radar wordt afgeknepen? Dan waarschuwt het paneel.
func below_own_horizon() -> bool:
	return is_aircraft() and radar_range_km > 0.0 and own_horizon_km() < radar_range_km * 0.95


## Kruishoogte kiezen: alleen de stappen uit de fabriek, en de eenheid gaat meteen naar die hoogte.
func set_alt_km(km: float) -> void:
	if not is_aircraft():
		return
	var best: float = UnitFactory.ALT_STEPS[0]
	for h in UnitFactory.ALT_STEPS:
		if absf(float(h) - km) < absf(best - km):
			best = float(h)
	cruise_alt_km = best
	if parked_at == null:
		pos.y = cruise_alt_km


## Kruissnelheid kiezen: een van de vaste stappen.
func set_speed_step(i: int) -> void:
	speed_idx = clampi(i, 0, UnitFactory.SPEED_STEPS.size() - 1)


## Welke stap hoort bij de huidige hoogte (voor de knoppen in het paneel).
func alt_step_index() -> int:
	var best := 0
	for i in UnitFactory.ALT_STEPS.size():
		if absf(float(UnitFactory.ALT_STEPS[i]) - cruise_alt_km) < absf(float(UnitFactory.ALT_STEPS[best]) - cruise_alt_km):
			best = i
	return best


## Hoeveel anderen hem zien: een brandende naverbrander is een fakkel.
func detect_now() -> float:
	if afterburner and kind == Kind.FIGHTER:
		return detect_factor * UnitFactory.AFTERBURNER_DETECT
	return detect_factor


## Hoeveel seconden speltijd de naverbrander nog kan branden met de brandstof die er is.
func afterburner_seconds_left() -> float:
	if max_fuel_s <= 0.0:
		return 0.0
	return fuel_s / UnitFactory.AFTERBURNER_BURN


## Aanzetten mag alleen met een jager, en met genoeg brandstof om terug te komen. Een toestel zonder
## brandstofmodel (de rode jagers vliegen op hun eigen endurance) mag hem altijd gebruiken.
func can_afterburner() -> bool:
	if kind != Kind.FIGHTER:
		return false
	if max_fuel_s <= 0.0:
		return true
	return fuel_s > UnitFactory.AFTERBURNER_MIN_FUEL_S


func _burn_fuel(dt: float) -> void:
	# Sneller vliegen kost meer brandstof, ook zonder naverbrander.
	var burn := dt * float(UnitFactory.SPEED_STEPS[clampi(speed_idx, 0, UnitFactory.SPEED_STEPS.size() - 1)])
	if afterburner:
		burn *= UnitFactory.AFTERBURNER_BURN
	fuel_s -= burn
	if afterburner and fuel_s <= UnitFactory.AFTERBURNER_MIN_FUEL_S:
		# Te krap om thuis te komen: zelf uitzetten en één keer waarschuwen.
		afterburner = false
		if team == Sim.BLUE:
			Sim.say("%s: brandstof krap, naverbrander uit" % display_name, WARN_COLOR)
	if fuel_s <= 0.0:
		fuel_s = 0.0
		destroy("", "%s: brandstof op, neergestort" % display_name)
		return
	if _resume_point != null or return_to != null:
		return
	var b := nearest_base()
	if b and fuel_s <= seconds_to(b.pos) + BINGO_RESERVE_S:
		var back: Vector3 = destination if destination != null else pos
		if chase:
			back = pos
		order_return(b)
		_resume_point = back
		if team == Sim.BLUE:
			Sim.say("%s: brandstof bijna op, keert terug naar %s" % [display_name, b.display_name], WARN_COLOR)


func _update_chase() -> void:
	var t = priority_target  # ongetypeerd: kan al opgeruimd zijn
	if t == null or not is_instance_valid(t) or not t.alive or t.parked_at != null:
		clear_target()
		return
	if Sim.quality(team, t) == 0:
		if team == Sim.BLUE:
			Sim.say("%s is het doel kwijt en cirkelt waar hij is" % display_name)
		clear_target()
		return
	destination = Vector3(t.pos.x, cruise_alt_km, t.pos.z)


# ------------------------------------------------------------------ vuren

func sim_engage(dt: float) -> void:
	_reload(dt)
	if direct_fire:
		_direct_engage(dt)
		return
	if priority_target != null and (not is_instance_valid(priority_target) or not priority_target.alive):
		priority_target = null
	if weapon_range_km <= 0.0 or ammo <= 0:
		return
	if fire_mode == 2:
		return
	if fire_mode == 1 and Sim.game_time - last_hit_time > RETURN_FIRE_S and not _shot_at_recently():
		return
	if parked_at != null and is_aircraft():
		return  # op de grond schiet een vliegtuig niet
	var still: Array[Unit] = []
	for m in _my_interceptors:
		if is_instance_valid(m) and m.alive:
			still.append(m)
	_my_interceptors = still
	var busy := _my_interceptors.size()
	if busy >= channels:
		return
	# het opgegeven doel eerst, ook als een ander er al op schiet (ongeldig is hierboven al opgeruimd)
	var pt: Unit = priority_target
	if pt != null and can_engage(pt) and Sim.quality(team, pt) >= 3 \
			and pos.distance_to(pt.pos) <= weapon_range_km and not pt in engaged_targets():
		_launch_at(pt)
		busy += 1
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


## Wat binnen bereik is en vuurklaar: daaruit kan de speler een doel kiezen.
func targets_in_range() -> Array[Unit]:
	var out: Array[Unit] = []
	if weapon_range_km <= 0.0:
		return out
	for t in Sim.units:
		if t.alive and t.team != team and can_engage(t) and Sim.quality(team, t) >= 3 \
				and pos.distance_to(t.pos) <= weapon_range_km:
			out.append(t)
	out.sort_custom(func(a, b): return pos.distance_to(a.pos) < pos.distance_to(b.pos))
	return out


## Lager = eerder aan de beurt. Rode jagers gaan eerst op de AWACS af; verder het dichtstbijzijnde doel.
func _target_score(t: Unit, d: float) -> float:
	if team == Sim.RED and t.kind == Kind.AWACS:
		return d - 1000.0
	return d


func _launch_at(t: Unit) -> void:
	ammo -= 1
	# Een zwijgende SAM die schiet op een toestel dat hem niet hoorde: dat is de hinderlaag.
	if kind == Kind.SAM and not emitting:
		var warned := false
		for a in t.rwr_alerts:
			if a.get("emitter") == self:
				warned = true
				break
		if not warned:
			Sim.ambush_tries += 1
	var m := UnitFactory.interceptor(self, t)
	if kind == Kind.SAM and not emitting:
		m.from_ambush = true
	Sim.add_unit(m)
	_my_interceptors.append(m)
	Sim.engaged[t] = Sim.engaged.get(t, 0) + 1
	if team == Sim.BLUE:
		Sim.stats["fired"] += 1
	else:
		Sim.say("%s vuurt een raket af op %s" % [display_name, t.display_name], WARN_COLOR)


## Werd deze eenheid de laatste minuten beschoten? Rode raketten die onderweg zijn tellen ook.
func _shot_at_recently() -> bool:
	for m in _my_interceptors:
		if is_instance_valid(m):
			return true
	return Sim.engaged.get(self, 0) > 0


## Vechten op land en op zee: geen raketten maar een kanon of torpedo's. Elke beurt één schot,
## met de trefkans van de schutter; de schade per wapen staat in CLAUDE.md.
func _direct_engage(dt: float) -> void:
	fire_left_s = maxf(0.0, fire_left_s - dt)
	if fire_left_s > 0.0 or (ammo <= 0 and not ammo_unlimited) or weapon_range_km <= 0.0:
		return
	if fire_mode == 2:
		return  # niet vuren
	if fire_mode == 1 and Sim.game_time - last_hit_time > RETURN_FIRE_S:
		return  # alleen terugvuren, en er is niets op hem geschoten
	var best: Unit = null
	var best_d := weapon_range_km
	for t in Sim.units:
		if not t.alive or t.team == team or not can_engage(t):
			continue
		var d := pos.distance_to(t.pos)
		if d <= best_d:
			best_d = d
			best = t
	if best == null:
		return
	if not ammo_unlimited:
		ammo -= 1
	fire_left_s = fire_interval_s
	if randf() < pk * best.hit_factor:
		best.take_damage(weapon_damage, display_name)
		Sim.ground_hits[kind] = Sim.ground_hits.get(kind, 0) + 1
		if team == Sim.BLUE:
			Sim.say("%s raakt %s (%d schade)" % [display_name, best.seen_name(Sim.BLUE), weapon_damage], GOOD_COLOR)
	else:
		if team == Sim.BLUE:
			Sim.say("%s mist %s" % [display_name, best.seen_name(Sim.BLUE)], WARN_COLOR)


func _reload(dt: float) -> void:
	var rate := reload_rate_s()
	if max_ammo <= 0 or ammo >= max_ammo or rate <= 0.0:
		_reload_timer = 0.0
		return
	_reload_timer += dt
	while _reload_timer >= rate and ammo < max_ammo:
		_reload_timer -= rate
		ammo += 1


## Seconden speltijd per raket waar hij nu is; 0 = kan hier niet herladen.
func reload_rate_s() -> float:
	if parked_at != null and dock_reload_s > 0.0:
		return dock_reload_s
	return reload_game_s


## Eén treffer. Een koppel jagers verliest dan één toestel; een basis een deel van haar staat.
func take_hit(cause: String) -> void:
	if not alive:
		return
	var before := health
	if kind == Kind.EWR:
		Sim.ewr_hits += 1
	elif kind == Kind.AWACS:
		Sim.awacs_hits += 1
	health -= 1
	Sim.effect.emit(pos, RED_COLOR if team == Sim.BLUE else Color.WHITE)
	if health <= 0:
		destroy(cause)
		return
	var color := RED_COLOR if team == Sim.BLUE else GOOD_COLOR
	if kind == Kind.FIGHTER:
		ammo = int(floor(ammo * float(health) / before))  # de raketten van dat toestel zijn ook weg
		UnitFactory.refresh_flight(self)
		Sim.say("%s verliest een toestel door %s (%d over)" % [display_name, cause, health], color)
	else:
		Sim.say("%s geraakt door %s (%d/%d)" % [display_name, cause, health, max_health], color)


func destroy(cause: String, text := "") -> void:
	if not alive:
		return
	alive = false
	Sim.effect.emit(pos, RED_COLOR if team == Sim.BLUE else Color.WHITE)
	if kind == Kind.BOMBER and team == Sim.RED:
		Sim.bombers_down += 1
	if kind == Kind.INTERCEPTOR:
		return
	if kind == Kind.BASE:
		for u in parked_units():
			u.destroy("", "%s vernietigd op %s" % [u.display_name, display_name])
	if team == Sim.BLUE:
		Sim.stats["lost"] += 1
		Sim.say(text if text != "" else "%s vernietigd door %s" % [display_name, cause], RED_COLOR)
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
	if kind == Kind.BOMBER and team == Sim.RED:
		Sim.bombers_down += 1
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
	if kind == Kind.FIGHTER and health != _shown_jets:
		_show_jets()
	var cam := get_viewport().get_camera_3d()
	var zoomed_out := false
	if cam:
		_update_lod(cam)
		zoomed_out = cam is RtsCamera and (cam as RtsCamera).distance > 320.0
	_update_label(zoomed_out)
	_update_rings()


## Het model van een vlucht heeft vier toestellen van elk 3 delen; je ziet er zoveel als hij er heeft.
func _show_jets() -> void:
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


## Hoe groot is iets op het beeld? Ware afstanden en bereiken blijven wat ze zijn; alleen de tekening
## van een model mag nooit kleiner worden dan een drempel, zodat de speler de modellen ook écht ziet.
func _screen_px(km: float, dist: float, cam: Camera3D) -> float:
	var screen_h := get_viewport().get_visible_rect().size.y
	return km / dist * screen_h / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))


## Toont deze eenheid haar model of het icoon? Dat hangt aan de zoom, niet aan de ware grootte:
## een tank van 8 m haalt de drempel nooit, en dan zag je nooit een model.
static func lod_shows_model(cam_distance_km: float) -> bool:
	return cam_distance_km <= MODEL_VIEW_KM


func _update_lod(cam: Camera3D) -> void:
	var dist := maxf(cam.global_position.distance_to(global_position), 0.00001)
	# De minimale grootte geldt per toestel: een koppel is vier jagers die los van elkaar hangen.
	var size_km := SINGLE_JET_KM if kind == Kind.FIGHTER else model_size_km
	var px := _screen_px(size_km, dist, cam)
	var close := lod_shows_model(dist)
	model.visible = _q >= 2 and close
	icon.visible = not model.visible
	if model.visible and px < MIN_MODEL_PX:
		model.scale = Vector3.ONE * (MIN_MODEL_PX / px)  # alleen het beeld vergroot, niet de simulatie
	else:
		model.scale = Vector3.ONE


## Waar het label van deze grondeenheid hangt: de helft boven, de helft onder het symbool.
func u_label_below() -> bool:
	return int(absf(pos.x * 100.0 + pos.z * 37.0)) % 2 == 0


func _update_label(zoomed_out: bool) -> void:
	if _is_missile():
		return
	# ver uitgezoomd alleen namen van wat beweegt of geselecteerd is, anders wordt het een brij
	var shown := (team == Sim.BLUE or _q >= 2) and (not zoomed_out or movable or selected)
	if parked_at != null and not selected:
		shown = false  # op de basis staat de naam van de basis al; het paneel van de basis toont wie er staat
	label.visible = shown
	if not shown:
		return
	var t := display_name
	if kind == Kind.BASE:
		t = "%s %d/%d" % [display_name, health, max_health]
	elif max_ammo > 0 and team == Sim.BLUE:
		t = "%s  %d/%d" % [display_name, ammo, max_ammo]
	if kind == Kind.FIGHTER and health != 2 and (team == Sim.BLUE or _q >= 2):
		t += "  (%d %s)" % [health, "toestel" if health == 1 else "toestellen"]
	if parked_at != null:
		t += "  (geland)" if is_aircraft() else "  (in de haven)"
	elif radar_range_km > 0.0 and not emitting and team == Sim.BLUE:
		t += "  (radar uit)"
	# Hoogte en snelheid pas hier: de regels hierboven zetten t opnieuw (naam + munitie), dus alles wat
	# eerder werd toegevoegd raakte kwijt. Alleen bij selectie, onder de muis of ver uitgezoomd.
	if is_aircraft() and parked_at == null and (selected or Sim.hovered_id == get_instance_id() or zoomed_out):
		t += " · %s · %d km/u" % [alt_text(), int(move_speed_kmh())]
	label.text = t
	label.modulate = SELECT_COLOR if selected else Color(0.92, 0.95, 1.0)
	# op de basis onder het symbool; grondeenheden iets lager dan de EWR erboven, zodat de teksten
	# elkaar niet raken
	label.offset = Vector2(0, 40 if parked_at != null else -44)
	# Grondeenheden zetten hun label altijd onder het symbool; de EWR houdt de zijne boven.
	if kind in [Kind.TANK, Kind.SAM]:
		label.offset.y = 64.0
	elif kind == Kind.EWR:
		label.offset.y = -52.0


## De radar volgt de staande order: altijd aan, altijd uit, of alleen aan bij contact in de buurt.
func _apply_radar_order() -> void:
	# Eerst de order: een radar die uit moet, zendt nooit - ook niet als zijn bereik op nul staat.
	if radar_mode == 1:
		emitting = false
		return
	if radar_range_km <= 0.0:
		return
	match radar_mode:
		1:
			emitting = false
		2:
			var near := false
			for t in Sim.units:
				if t.alive and t.team != team and (t.is_aircraft() or t.is_air_threat()):
					if t.pos.distance_to(pos) <= radar_range_km:
						near = true
						break
			emitting = near
		_:
			emitting = true


func _update_rings() -> void:
	var sea := -position.y + 0.01
	for r in [_ring_radar, _ring_low]:
		if r:
			r.visible = emitting
			r.position.y = sea
	if _ring_weapon:
		_ring_weapon.visible = selected and weapon_range_km > 0.0
		_ring_weapon.position.y = sea
		_ring_weapon.scale = Vector3(weapon_range_km, 1.0, weapon_range_km)  # bewapening kan wisselen

func alt_text() -> String:
	if pos.y >= 1.0:
		return "%.0f km" % pos.y
	return "%d m" % int(round(pos.y * 1000.0))
