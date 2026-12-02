extends Node
## Test voor de naverbrander, zonder beeld: snelheid, brandstof, zichtbaarheid en het uitzetten bij
## weinig brandstof. Start met: godot --headless --path . -- --afterburnertest

var fails := 0
var checks := 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  PASS ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _ready() -> void:
	Sim.running = false
	for u in Sim.units.duplicate():
		u.alive = false
	Sim._cleanup()
	Sim.contacts = [{}, {}]

	var jet := UnitFactory.fighters("Test Jager", Geo.to_map(52.0, 4.0, 8.0), null)
	Sim.add_unit(jet)
	jet.fuel_s = jet.max_fuel_s

	# 1. Snelheid en verbruik met de naverbrander uit en aan.
	var plain_speed := jet.move_speed_kmh()
	_ok(is_equal_approx(plain_speed, jet.speed_kmh), "zonder naverbrander vliegt hij zijn gewone snelheid (%d km/u)" % int(plain_speed))
	var fuel0 := jet.fuel_s
	jet.sim_tick(10.0)
	var plain_burn := fuel0 - jet.fuel_s
	_ok(is_equal_approx(plain_burn, 10.0), "zonder naverbrander verbruikt hij de tijd zelf (%d s)" % int(plain_burn))

	jet.afterburner = true
	_ok(is_equal_approx(jet.move_speed_kmh(), jet.speed_kmh * UnitFactory.AFTERBURNER_SPEED),
		"met naverbrander gaat hij %.1f keer zo snel (%d km/u)" % [UnitFactory.AFTERBURNER_SPEED, int(jet.move_speed_kmh())])
	fuel0 = jet.fuel_s
	jet.sim_tick(10.0)
	var ab_burn := fuel0 - jet.fuel_s
	_ok(is_equal_approx(ab_burn, 10.0 * UnitFactory.AFTERBURNER_BURN),
		"met naverbrander verbruikt hij %.0f keer zoveel (%d s in 10 s)" % [UnitFactory.AFTERBURNER_BURN, int(ab_burn)])

	# 2. Zichtbaarheid: een rode radar ziet hem met naverbrander verder.
	_ok(is_equal_approx(jet.detect_now(), jet.detect_factor * UnitFactory.AFTERBURNER_DETECT),
		"met naverbrander is hij %.1f keer zo zichtbaar (%.1f)" % [UnitFactory.AFTERBURNER_DETECT, jet.detect_now()])
	jet.afterburner = false
	_ok(is_equal_approx(jet.detect_now(), jet.detect_factor), "zonder naverbrander is hij weer normaal zichtbaar")

	# Een SAM heeft 150 km bereik; de rode jager hangt op 200 km. Zonder naverbrander buiten bereik,
	# met de fakkel erbij (150 x 1,6 = 240 km) wel in beeld.
	var sam := UnitFactory.sam("Test SAM", Geo.to_map(52.0, 4.0))
	Sim.add_unit(sam)
	var red := UnitFactory.red_fighters("Test Rood", Geo.to_map(53.8, 4.0, 10.0))  # ~200 km noord
	Sim.add_unit(red)
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) == 0, "op 200 km ziet de SAM de rode jager niet (%d)" % Sim.quality(Sim.BLUE, red))
	red.afterburner = true
	_ok(red.can_afterburner(), "de rode jager heeft genoeg brandstof om hem aan te zetten")
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) >= 1,
		"met de naverbrander aan ziet dezelfde SAM hem wel (%d)" % Sim.quality(Sim.BLUE, red))
	red.afterburner = false

	# 3. Bij weinig brandstof gaat hij vanzelf uit en waarschuwt hij.
	jet.fuel_s = UnitFactory.AFTERBURNER_MIN_FUEL_S + 5.0
	jet.afterburner = true
	jet.sim_tick(10.0)
	_ok(not jet.afterburner, "onder de minimumbrandstof zet hij de naverbrander zelf uit")
	_ok(jet.fuel_s > 0.0, "en hij stort niet neer (%d s over)" % int(jet.fuel_s))
	_ok(not jet.can_afterburner(), "en hij mag ook niet meer aan")
	jet.fuel_s = jet.max_fuel_s
	_ok(jet.can_afterburner(), "met volle tanks mag hij weer aan")

	# 4. Wat het paneel toont: de resterende brandstoftijd met de naverbrander erbij.
	jet.afterburner = true
	var left := jet.afterburner_seconds_left()
	_ok(is_equal_approx(left, jet.fuel_s / UnitFactory.AFTERBURNER_BURN),
		"de resterende tijd met naverbrander is %d min" % int(left / 60.0))

	print("AFTERBURNER TEST: %s (%d checks, %d failures)" % ["OK" if fails == 0 else "FAIL", checks, fails])
	get_tree().quit(0 if fails == 0 else 1)
