class_name RedAI
extends Node
## De aanvaller: stuurt golven kruisraketten vanuit het noorden, vanaf golf 2 ook ARM's
## die afgaan op radars die aanstaan, en koppels jagers die op de AWACS jagen.
##
## De jagers vinden hun doel zoals echte jagers: met hun passieve sensor zien ze van ver
## welke radars zenden. Een AWACS die zendt, is dus een baken. Zet je zijn radar uit,
## dan moeten ze hem met hun eigen radar vinden, en die reikt veel minder ver.

const FIRST_WAVE_S := 600.0      ## eerste golf na 10 minuten speltijd (30 s echt bij x20)
const WAVE_INTERVAL_S := 1800.0  ## daarna elke 30 minuten speltijd (90 s echt)
const FIGHTER_ENDURANCE_S := 5400.0  ## 90 minuten speltijd in de lucht, dan terug (brandstof)
const PATROL_LAT := 56.4         ## waar de jagers wachten als ze niets zien
const PATROL_LON := 3.8
const CHASE_FIGHTERS_KM := 200.0 ## blauwe jagers achterna tot deze afstand; de AWACS altijd

var wave := 0
var next_wave_time := FIRST_WAVE_S
var fighters_sent := 0
var _queue: Array = []           ## [lanceertijd, Callable]
var _fighters: Array[Unit] = []
var _leave_time := {}            ## { jager: speltijd waarop hij terug moet }
var _exit := {}                  ## { jager: punt waar hij de kaart verlaat }


func _ready() -> void:
	Sim.ticked.connect(_on_tick)


func seconds_to_next_wave() -> float:
	return next_wave_time - Sim.game_time


func _on_tick() -> void:
	if Sim.game_time >= next_wave_time:
		_plan_wave()
		next_wave_time += WAVE_INTERVAL_S
	while not _queue.is_empty() and _queue[0][0] <= Sim.game_time:
		var item: Array = _queue.pop_front()
		(item[1] as Callable).call()
	_steer_fighters()
	_steer_ground()
	_steer_bombers()


## Rode tanks en boten rijden en varen op het dichtstbijzijnde blauwe doel van hun eigen soort,
## tot ze binnen hun wapenbereik zijn. Klein gehouden: geen slimme aanval, alleen druk zetten.
func _steer_ground() -> void:
	for u in Sim.units:
		if not u.alive or u.team != Sim.RED or u.ground == 0:
			continue
		if u.destination != null:
			continue
		var best: Unit = null
		var best_d := 1e9
		for t in Sim.units:
			if not t.alive or t.team != Sim.BLUE or not u.can_engage(t):
				continue
			var d := u.pos.distance_to(t.pos)
			if d < best_d:
				best_d = d
				best = t
		if best == null:
			continue
		if best_d <= u.weapon_range_km * 0.8:
			continue  # dichtbij genoeg: het vechten doet de eenheid zelf
		u.order_move(best.pos)


## Bommenwerpers: ze vliegen op het doel af tot ze binnen 400 km zijn, lanceren daar hun raketten
## (één per twee minuten speltijd) en gaan met lege rekken terug naar het noorden.
var bombers_sent := 0

func _launch_bomber() -> void:
	bombers_sent += 1
	var p := _launch_point(10.0)
	Sim.add_unit(UnitFactory.red_bomber("Bommenwerper %d" % bombers_sent, p))
	Sim.say("Rode bommenwerper %d onderweg" % bombers_sent, Color(1.0, 0.8, 0.4))


func _steer_bombers() -> void:
	for b in Sim.units:
		if not b.alive or b.kind != Unit.Kind.BOMBER:
			continue
		var target := _pick_base_target()
		if target == null:
			continue
		if b.ammo <= 0:
			b.destination = Geo.to_map(57.0, 4.0, b.cruise_alt_km)
			continue
		var d := Geo.flat_distance(b.pos, target.pos)
		if d > b.weapon_range_km:
			b.destination = Vector3(target.pos.x, b.cruise_alt_km, target.pos.z)
			continue
		b.destination = null
		if Sim.game_time - float(_bomber_fire.get(b, -1e9)) < 120.0:
			continue
		_bomber_fire[b] = Sim.game_time
		b.ammo -= 1
		var from := b.pos
		var mid := from.lerp(target.pos, Sim.rng.randf_range(0.4, 0.6))
		mid.y = 0.03
		Sim.add_unit(UnitFactory.cruise_missile(from, [mid] as Array[Vector3], target))
		Sim.say("%s lanceert een raket op %s" % [b.display_name, target.display_name], Color(1.0, 0.8, 0.4))


func _pick_base_target() -> Unit:
	var alive: Array[Unit] = []
	for u in Scenario.targets:
		if is_instance_valid(u) and u.alive:
			alive.append(u)
	if alive.is_empty():
		return null
	return alive[Sim.rng.randi() % alive.size()]


func _plan_wave() -> void:
	wave += 1
	var cruise := mini(2 + 2 * wave, 20)
	var arms := clampi(wave - 1, 0, 6)
	var pairs := clampi(wave / 2, 0, 3)  # golf 2-3: één koppel, 4-5: twee, 6 en later: drie
	var t := Sim.game_time
	for i in cruise:
		t += Sim.rng.randf_range(20.0, 60.0)  # gespreid lanceren
		_queue.append([t, _launch_cruise])
	for i in arms:
		# ARM's vertrekken iets eerder, zodat ze tegelijk met de kruisraketten aankomen
		_queue.append([Sim.game_time + Sim.rng.randf_range(300.0, 500.0), _launch_arm])
	for i in pairs:
		# jagers gaan voorop: eerst de AWACS weg, dan zien de verdedigers de kruisraketten pas laat
		_queue.append([Sim.game_time + i * 90.0, _launch_fighters])
	# Bommenwerpers: vanaf golf 2, en elke golf hooguit twee, met vier raketten per toestel.
	var bombers := clampi(wave - 1, 0, 2)
	for i in bombers:
		_queue.append([Sim.game_time + 240.0 + i * 300.0, _launch_bomber])
	_queue.sort_custom(func(a, b): return a[0] < b[0])
	Sim.say("Golf %d is gelanceerd" % wave, Color(1.0, 0.75, 0.4))


func _launch_point(alt_km: float) -> Vector3:
	if Sim.rng.randf() < 0.75:
		return Geo.to_map(60.2, Sim.rng.randf_range(0.5, 6.5), alt_km)   # vanuit het noorden
	return Geo.to_map(Sim.rng.randf_range(57.6, 58.6), 10.2, alt_km)    # vanuit het Skagerrak


func _launch_cruise() -> void:
	var alive_targets: Array[Unit] = []
	for u in Scenario.targets:
		if is_instance_valid(u) and u.alive:
			alive_targets.append(u)
	if alive_targets.is_empty():
		return
	var target: Unit = alive_targets[Sim.rng.randi() % alive_targets.size()]
	var from := _launch_point(0.03)
	# een omweg over zee, zodat niet alles recht op de verdediging afkomt
	var mid := from.lerp(target.pos, Sim.rng.randf_range(0.45, 0.7))
	mid.x += Sim.rng.randf_range(-90.0, 90.0)
	mid.y = 0.03
	var via: Array[Vector3] = [mid]
	Sim.add_unit(UnitFactory.cruise_missile(from, via, target))


func _launch_arm() -> void:
	var emitters: Array[Unit] = []
	for u in Sim.units:
		if u.alive and u.team == Sim.BLUE and u.emitting and not u.is_aircraft() and u.radar_range_km > 0.0:
			emitters.append(u)
	if emitters.is_empty():
		return  # niets om op af te gaan
	var target: Unit = emitters[Sim.rng.randi() % emitters.size()]
	Sim.add_unit(UnitFactory.arm(_launch_point(12.0), target))


func _launch_fighters() -> void:
	fighters_sent += 1
	var from := Geo.to_map(60.4, Sim.rng.randf_range(1.5, 6.0), 10.0)
	var f := UnitFactory.red_fighters("Rood koppel %d" % fighters_sent, from)
	Sim.add_unit(f)
	_fighters.append(f)
	_leave_time[f] = Sim.game_time + FIGHTER_ENDURANCE_S
	_exit[f] = from


## Elke stap: wie jaagt waarop, wie wacht, en wie naar huis gaat.
func _steer_fighters() -> void:
	var keep: Array[Unit] = []
	for f in _fighters:
		if not is_instance_valid(f) or not f.alive:
			_leave_time.erase(f)
			_exit.erase(f)
			continue
		keep.append(f)
		if f.ammo <= 0 or Sim.game_time >= _leave_time[f]:
			_go_home(f)
			continue
		if _evade_sam(f):
			continue
		var target := _pick_target(f)
		if target != null:
			# naar het doel en er dan op 35 km omheen cirkelen: ruim binnen het wapenbereik van 80 km
			f.destination = Vector3(target.pos.x, f.cruise_alt_km, target.pos.z)
			f.loiter_radius_km = 35.0
		elif _home_on_rwr(f):
			pass  # op de peiling af: de radarwaarschuwing wijst de weg, geen positie nodig
		else:
			f.destination = Geo.to_map(PATROL_LAT, PATROL_LON, f.cruise_alt_km)
			f.loiter_radius_km = 40.0
	_fighters = keep


## Een SAM die de jager belicht (sterkte 2 of 3) is een reden om weg te draaien: uitwijken is beter dan
## doorvliegen op een doel. Per toestel hooguit eens per drie minuten, anders blijft hij heen en weer
## schommelen.
var _evaded_at := {}
var _bomber_fire := {}   ## { bommenwerper: speltijd van het laatste schot }

func _evade_sam(f: Unit) -> bool:
	var peak := f.rwr_peak()
	if peak.is_empty() or int(peak["strength"]) < 2:
		return false
	if int(peak["kind"]) != Unit.Kind.SAM:
		return false
	if Sim.game_time - float(_evaded_at.get(f, -1e9)) < 180.0:
		return false
	_evaded_at[f] = Sim.game_time
	var bearing := deg_to_rad(float(peak["bearing_deg"]))
	var toward := Vector3(sin(bearing), 0.0, -cos(bearing))
	f.destination = f.pos - toward * 150.0
	f.loiter_radius_km = 0.0
	Sim.evades += 1
	Sim.say("%s wijkt uit voor een SAM (peiling %d°)" % [f.display_name, int(peak["bearing_deg"])],
		Color(1.0, 0.8, 0.5))
	return true


## De radarwaarschuwing geeft geen positie, maar wel een peiling: daar vliegen we op af tot de eigen
## radar (120 km, kegel naar voren) de zender oppikt. Zo blijft "radar aan = baken" werken.
func _home_on_rwr(f: Unit) -> bool:
	var peak := f.rwr_peak()
	if peak.is_empty():
		return false
	var bearing := deg_to_rad(float(peak["bearing_deg"]))
	var dir := Vector3(sin(bearing), 0.0, -cos(bearing))
	f.destination = f.pos + dir * 120.0
	f.loiter_radius_km = 0.0
	return true


## Raketten of brandstof op: terug naar het noorden en van de kaart af.
func _go_home(f: Unit) -> void:
	var exit: Vector3 = _exit[f]
	f.loiter_radius_km = 0.0
	f.destination = exit
	if Geo.flat_distance(f.pos, exit) < 5.0:
		f.alive = false  # terug boven eigen gebied; telt niet als neergeschoten


## De AWACS gaat voor, waar hij ook is, zolang de jagers weten waar hij is.
## Blauwe jagers alleen als ze dichtbij zijn. Ze kennen alleen wat in hun eigen beeld staat.
func _pick_target(f: Unit) -> Unit:
	var best: Unit = null
	var best_score := INF
	for t in Sim.contacts[Sim.RED]:
		if not is_instance_valid(t) or not t.alive or not t.is_aircraft() or t.parked_at != null:
			continue
		var d := Geo.flat_distance(f.pos, t.pos)
		var score := d
		if t.kind == Unit.Kind.AWACS:
			score -= 1000.0
		elif d > CHASE_FIGHTERS_KM:
			continue
		if score < best_score:
			best_score = score
			best = t
	return best
