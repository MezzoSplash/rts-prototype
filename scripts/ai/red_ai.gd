class_name RedAI
extends Node
## De aanvaller: stuurt golven kruisraketten vanuit het noorden, en vanaf golf 2 ook ARM's
## die afgaan op radars die aanstaan.

const FIRST_WAVE_S := 600.0      ## eerste golf na 10 minuten speltijd (30 s echt bij x20)
const WAVE_INTERVAL_S := 1800.0  ## daarna elke 30 minuten speltijd (90 s echt)

var wave := 0
var next_wave_time := FIRST_WAVE_S
var _queue: Array = []           ## [lanceertijd, Callable]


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


func _plan_wave() -> void:
	wave += 1
	var cruise := mini(2 + 2 * wave, 20)
	var arms := clampi(wave - 1, 0, 6)
	var t := Sim.game_time
	for i in cruise:
		t += Sim.rng.randf_range(20.0, 60.0)  # gespreid lanceren
		_queue.append([t, _launch_cruise])
	for i in arms:
		# ARM's vertrekken iets eerder, zodat ze tegelijk met de kruisraketten aankomen
		_queue.append([Sim.game_time + Sim.rng.randf_range(300.0, 500.0), _launch_arm])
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
