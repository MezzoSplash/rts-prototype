extends Node
## De simulatie (autoload "Sim").
##
## Rekent in vaste stappen, los van het beeld: TICK_RATE stappen per echte seconde.
## Elke stap duurt time_factor / TICK_RATE seconden speltijd (bij x20: 2 seconden).
## Het beeld schuift tussen de laatste twee stappen (alpha), zodat alles vloeiend beweegt.
## Later kan deze klasse op een server draaien; het beeld leest alleen pos, prev_pos en contacts.

signal ticked
signal event_message(text: String, color: Color)
signal effect(at: Vector3, color: Color)

const TICK_RATE := 10.0
const BLUE := 0
const RED := 1

var time_factor := 20.0          ## 1 echte seconde = 20 seconden speltijd
var game_time := 0.0             ## seconden speltijd sinds de start
var alpha := 0.0                 ## 0..1 tussen de laatste twee stappen
var running := true
var hovered_id := 0
var bombers_down := 0                    ## hoeveel rode bommenwerpers er zijn neergeschoten
var ewr_hits := 0                        ## hoe vaak de EWR geraakt werd
var awacs_hits := 0                      ## hoe vaak de AWACS geraakt werd
var evades := 0                          ## hoe vaak een rode jager voor een bekende SAM uitweek
var ambush_hits := 0                     ## hoe vaak een zwijgende SAM een nietsvermoedend toestel raakte
var ambush_tries := 0                    ## hoe vaak zo'n hinderlaag werd afgevuurd
var ground_hits := {}                    ## { Unit.Kind: aantal treffers } van de grondoorlog
var ground_losses: Array[String] = []    ## wie er door kanon- of torpedovuur verloren ging              ## instance-id van de eenheid onder de muis, 0 als er geen is
var world: Node3D
var units: Array[Unit] = []
var contacts: Array[Dictionary] = [{}, {}]   ## per team: { Unit: kwaliteit 1..3 }
var engaged := {}                ## { doel: aantal onderscheppers onderweg }
var stats := {"intercepted": 0, "impacts": 0, "lost": 0, "fired": 0, "missed": 0, "kills": 0}
var budget: Array[float] = [0.0, 0.0]     ## per team, in mln; bases leveren elk uur speltijd bij
var rng := RandomNumberGenerator.new()

var _accum := 0.0
var _announced := {}


func _ready() -> void:
	rng.seed = 20261201


func add_unit(u: Unit) -> Unit:
	units.append(u)
	u.prev_pos = u.pos
	u.position = u.pos
	u.build_visuals()
	if world:
		world.add_child(u)
	return u


func say(text: String, color := Color(0.85, 0.9, 1.0)) -> void:
	event_message.emit(text, color)


func quality(viewer_team: int, u: Unit) -> int:
	if u.team == viewer_team:
		return 3
	return contacts[viewer_team].get(u, 0)


func _process(delta: float) -> void:
	if not running:
		return
	var step := 1.0 / TICK_RATE
	_accum += delta
	var n := 0
	while _accum >= step and n < 4:
		_accum -= step
		tick(step * time_factor)
		n += 1
	if _accum >= step:
		_accum = 0.0  # pc te traag: liever overslaan dan eindeloos inhalen
	alpha = clampf(_accum / step, 0.0, 1.0)


## Eén simulatiestap van dt seconden speltijd.
func tick(dt: float) -> void:
	game_time += dt
	_collect_income(dt)
	for u in units:
		u.prev_pos = u.pos
	for u in units.duplicate():
		if u.alive:
			u.sim_tick(dt)
	_update_sensors()
	_update_engaged()
	for u in units.duplicate():
		if u.alive:
			u.sim_engage(dt)
	_cleanup()
	ticked.emit()


## Elke basis levert budget per uur speltijd, naar rato van haar staat: een beschadigde basis levert minder.
func _collect_income(dt: float) -> void:
	for u in units:
		if u.alive and u.income_per_hour > 0.0:
			budget[u.team] += u.income_per_hour * float(u.health) / u.max_health * dt / 3600.0


## Wat alle bases van een team samen per uur speltijd leveren.
func income_per_hour(team: int) -> float:
	var total := 0.0
	for u in units:
		if u.alive and u.team == team and u.income_per_hour > 0.0:
			total += u.income_per_hour * float(u.health) / u.max_health
	return total


func _update_sensors() -> void:
	var seen: Array[Dictionary] = [{}, {}]
	for s in units:
		s.tracks.clear()
	for s in units:
		if not s.alive:
			continue
		var c: Dictionary = seen[s.team]
		var antenna := s.antenna_m + s.pos.y * 1000.0
		# actieve radar: ziet alles binnen bereik en boven de radarhorizon, maar alleen als hij zendt
		if s.emitting and s.radar_range_km > 0.0:
			for t in units:
				if not t.alive or t.team == s.team or t.kind == Unit.Kind.INTERCEPTOR:
					continue
				var d := Geo.flat_distance(s.pos, t.pos)
				if d > s.radar_range_km * t.detect_now():
					continue
				if d > Geo.radar_horizon_km(antenna, maxf(t.pos.y * 1000.0, t.height_m)):
					continue
				if not s.in_radar_arc(t.pos):
					continue  # buiten de kegel: een jager moet zijn neus naar het doel draaien
				c[t] = maxi(c.get(t, 0), s.radar_quality)
				s.tracks.append(t)
		# passieve sensor: ziet alleen radars die zenden, en alleen dat er iets is (niveau 1)
		if s.passive_range_km > 0.0:
			for t in units:
				if not t.alive or t.team == s.team or not t.emitting or t.radar_range_km <= 0.0:
					continue
				var d := Geo.flat_distance(s.pos, t.pos)
				if d > s.passive_range_km:
					continue
				var emitter_m := maxf(t.pos.y * 1000.0 + t.antenna_m, t.height_m)
				if d > Geo.radar_horizon_km(antenna, emitter_m):
					continue
				c[t] = maxi(c.get(t, 0), 1)
				if not t in s.tracks:
					s.tracks.append(t)
	contacts = seen
	_update_rwr()
	_announce_new_threats()


## Radarwaarschuwing (RWR): rondom horen dat een vijandelijke radar zendt, met een richting en een
## soort, maar zonder positie. Sterker zodra die radar ons vuurklaar heeft, en het sterkst als er een
## raket onderweg is. Reikt verder dan de radar van de zender, want het is eenrichtingverkeer.
func _update_rwr() -> void:
	var launched_at := {}
	for u in units:
		if not u.alive or u.kind != Unit.Kind.INTERCEPTOR:
			continue
		var m := u as Missile
		if is_instance_valid(m.target):
			launched_at[m.target] = true
	for s in units:
		if not s.alive:
			continue
		s.rwr_alerts.clear()
		if s.rwr_range_km <= 0.0:
			continue
		var own_antenna := s.antenna_m + s.pos.y * 1000.0
		for t in units:
			if t.team == s.team or not t.alive or not t.emitting or t.radar_range_km <= 0.0:
				continue
			if t.kind == Unit.Kind.INTERCEPTOR:
				continue
			var d := Geo.flat_distance(s.pos, t.pos)
			# een grote, krachtige radar hoor je verder; nooit verder dan de eigen RWR reikt
			if d > minf(s.rwr_range_km, t.radar_range_km * 1.6 * t.detect_now()):
				continue
			var emitter_m := maxf(t.pos.y * 1000.0 + t.antenna_m, t.height_m)
			if d > Geo.radar_horizon_km(own_antenna, emitter_m):
				continue
			var bearing := fposmod(rad_to_deg(atan2(t.pos.x - s.pos.x, -(t.pos.z - s.pos.z))), 360.0)
			var strength := 1  # zoekradar: iemand zendt in onze richting
			if quality(t.team, s) >= 3:
				strength = 3   # vuurleiding: we zijn gelockt
			if launched_at.has(s):
				strength = 4   # er is een raket onderweg
			s.rwr_alerts.append({
				"bearing_deg": bearing,
				"kind": t.kind,
				"kind_name": t.short_name(),
				"strength": strength,
				"emitter": t,
			})


func _announce_new_threats() -> void:
	for t in contacts[BLUE]:
		if _announced.has(t) or not is_instance_valid(t):
			continue
		var q: int = contacts[BLUE][t]
		if t.kind == Unit.Kind.ARM and q >= 2:
			_announced[t] = true
			var m := t as Missile
			var target_name: String = m.target.display_name if is_instance_valid(m.target) else "?"
			say("ARM op grote hoogte, vliegt op de radar van %s af" % target_name, Unit.WARN_COLOR)
		elif t.kind == Unit.Kind.FIGHTER and q >= 2:
			_announced[t] = true
			say(_fighter_warning(t), Unit.WARN_COLOR)


## Waarschuwing met aftelling: hoe ver de vijandelijke jagers van de AWACS zijn en hoe snel ze er kunnen zijn.
func _fighter_warning(t: Unit) -> String:
	var awacs: Unit = null
	for u in units:
		if u.alive and u.team == BLUE and u.kind == Unit.Kind.AWACS:
			awacs = u
	if awacs == null:
		return "Vijandelijke jagers gezien: %s" % t.display_name
	var d := Geo.flat_distance(t.pos, awacs.pos)
	var real_s := d / t.speed_kmh * 3600.0 / time_factor
	return "Vijandelijke jagers (%s) op %d km van de AWACS, daar over ~%d s" % [t.display_name, int(d), int(real_s)]


func _update_engaged() -> void:
	engaged.clear()
	for u in units:
		if u.alive and u.kind == Unit.Kind.INTERCEPTOR:
			var m := u as Missile
			if is_instance_valid(m.target):
				engaged[m.target] = engaged.get(m.target, 0) + 1


func _cleanup() -> void:
	var keep: Array[Unit] = []
	for u in units:
		if u.alive:
			keep.append(u)
		else:
			_announced.erase(u)
			u.queue_free()
	units = keep
