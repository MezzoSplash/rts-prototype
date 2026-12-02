extends Node
## Kruishoogte- en kruissnelheidstest: bewijst het 4/3-aardemodel en de gevolgen, zonder beeld.
## Start met: godot --headless --path . -- --cruisetest
##
## Wat het bewijst:
## 1. de radarhorizon volgt het 4/3-model en is op 8 km veel verder dan op 100 m;
## 2. een laag doel op 80 km wordt vanaf 8 km hoogte wel gezien en vanaf 100 m niet;
## 3. de eigen radarhorizon op 100 m knijpt de radar af, en het paneel waarschuwt daarvoor;
## 4. een hogere kruissnelheid geeft een hogere snelheid en kost meer brandstof.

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

	# 1. Het 4/3-model zelf.
	var high := Geo.radar_horizon_km(8000.0, 9000.0)
	var low := Geo.radar_horizon_km(100.0, 9000.0)
	var want_high := 4.12 * (sqrt(8000.0) + sqrt(9000.0))
	_ok(absf(high - want_high) < 0.01, "de horizon op 8 km klopt met 4,12 x (sqrt(h1) + sqrt(h2)): %.1f km" % high)
	_ok(high > low * 1.5, "op 8 km reikt de horizon verder dan op 100 m (%.1f tegen %.1f km)" % [high, low])

	# 2. Een laag doel op 80 km: wel vanaf 8 km, niet vanaf 100 m.
	var blue := UnitFactory.fighters("Test Blauw", Geo.to_map(52.0, 4.0, 8.0), null)
	Sim.add_unit(blue)
	blue.heading_deg = 0.0  # neus naar het noorden, naar het doel
	var low_target := UnitFactory.red_fighters("Test Laag", Geo.to_map(52.72, 4.0))  # ~80 km noord
	low_target.pos.y = 0.03       # 30 m: onder de radarhorizon van een laagvlieger
	low_target.cruise_alt_km = 0.03
	Sim.add_unit(low_target)
	Sim._update_sensors()
	var seen_high := Sim.quality(Sim.BLUE, low_target)
	_ok(seen_high >= 1, "vanaf 8 km ziet de jager het laagvliegende doel op 80 km (%d)" % seen_high)

	blue.set_alt_km(0.1)
	Sim._update_sensors()
	var seen_low := Sim.quality(Sim.BLUE, low_target)
	_ok(seen_low == 0, "vanaf 100 m ziet hij datzelfde doel niet meer, het zit onder de horizon (%d)" % seen_low)

	# 3. Onder de eigen horizon: waarschuwing aan, en op 8 km uit.
	_ok(blue.below_own_horizon(), "op 100 m zit hij onder zijn eigen radarhorizon (%.0f km)" % blue.own_horizon_km())
	blue.set_alt_km(8.0)
	_ok(not blue.below_own_horizon(), "op 8 km is de horizon geen beperking meer (%.0f km)" % blue.own_horizon_km())

	# 4. Snelheid en brandstof.
	blue.set_speed_step(0)
	var slow := blue.move_speed_kmh()
	blue.set_speed_step(UnitFactory.SPEED_STEPS.size() - 1)
	var fast := blue.move_speed_kmh()
	_ok(fast > slow * 1.3, "de hoogste stand vliegt duidelijk sneller dan de laagste (%.0f tegen %.0f km/u)" % [fast, slow])

	blue.set_speed_step(0)
	blue.fuel_s = blue.max_fuel_s
	var before := blue.fuel_s
	blue._burn_fuel(600.0)
	var burn_slow := before - blue.fuel_s
	blue.set_speed_step(UnitFactory.SPEED_STEPS.size() - 1)
	blue.fuel_s = blue.max_fuel_s
	blue._burn_fuel(600.0)
	var burn_fast := blue.max_fuel_s - blue.fuel_s
	_ok(burn_fast > burn_slow * 1.3, "sneller vliegen kost meer brandstof (%.0f tegen %.0f s per 10 min)" % [burn_fast, burn_slow])

	print("--- cruisetest: %d checks, %d failures ---" % [checks, fails])
	print("CRUISETEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
