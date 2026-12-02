class_name EwReaction
extends Node
## Wat vliegtuigen doen als hun radarwaarschuwing afgaat (#sensoren).
##
## Klein en voorspelbaar gehouden, want de keuze blijft aan de speler:
## - rode jagers die gelockt worden, draaien weg van de richting van de radar en zetten hun radar uit;
## - blauwe jagers zetten bij een lock automatisch hun radar uit (de speler kan hem met R weer aanzetten);
## - een raketmelding weegt zwaarder dan een lock: dan gaan ze helemaal weg van de bron.
##
## Er wordt niets aan de simulatie gerekend; dit is gedrag op dezelfde tik als RedAI.

const EVADE_KM := 90.0            ## hoe ver een jager wegduikt bij een lock
const RADAR_OFF_S := 90.0         ## seconden speltijd dat de radar uit blijft na een lock
var _quiet_until := {}            ## { Unit: speltijd waarop hij zijn radar weer mag aanzetten }


func _ready() -> void:
	Sim.ticked.connect(_on_tick)


func _on_tick() -> void:
	for u in Sim.units:
		if not u.alive:
			continue
		if not u.is_aircraft():
			continue
		var peak := u.rwr_peak()
		if peak.is_empty():
			continue
		var strength := int(peak["strength"])
		if strength < 3:
			continue
		var bearing := deg_to_rad(float(peak["bearing_deg"]))
		var away := Vector3(-sin(bearing), 0.0, cos(bearing))  # tegen de peiling in
		if u.team == Sim.RED:
			# Rood is van de AI: wegduiken en even stil zijn.
			if u.movable and away.length_squared() > 0.0:
				u.destination = u.pos + away * EVADE_KM
				u.pos.y = u.cruise_alt_km
			# Wegduiken met de naverbrander erbij, als er genoeg brandstof is.
			if u.kind == Unit.Kind.FIGHTER and u.can_afterburner():
				u.afterburner = true
			_set_radar(u, false, RADAR_OFF_S)
		elif u.team == Sim.BLUE:
			# Blauw is van de speler: alleen de radar uitzetten, geen koerswijziging.
			if u.emitting:
				_set_radar(u, false, RADAR_OFF_S)
				Sim.say("%s: radar uit, we worden belicht" % u.display_name, Unit.WARN_COLOR)


## Radar aan of uit, met een tijd waarna hij vanzelf terugkomt (zodat "uit" geen blijvende stand is).
func _set_radar(u: Unit, on: bool, quiet_for := 0.0) -> void:
	u.emitting = on
	if on:
		_quiet_until.erase(u)
	else:
		_quiet_until[u] = Sim.game_time + quiet_for


## Na de stilte gaat de radar vanzelf weer aan; de speler kan dat met R overschrijven.
func _process(_delta: float) -> void:
	for u in _quiet_until.keys():
		if not is_instance_valid(u) or not u.alive:
			_quiet_until.erase(u)
			continue
		if Sim.game_time >= float(_quiet_until[u]):
			# alleen terugzetten wat een radar heeft en niet door de speler zelf is uitgezet
			if u.radar_range_km > 0.0 and not u.emitting:
				u.emitting = true
			if u.kind == Unit.Kind.FIGHTER:
				u.afterburner = false  # het wegduiken is klaar
			_quiet_until.erase(u)
