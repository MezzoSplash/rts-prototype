extends Node
## Staande orders: vuren vrij / alleen terugvuren / niet vuren, en de radar aan, uit of bij contact.
## Start met: godot --headless --path . -- --orderstest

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
	var f := FileAccess.open("res://data/noordzee.json", FileAccess.READ)
	Land.setup(JSON.parse_string(f.get_as_text())["land"])

	var land := Land.find_spot(Geo.to_map(53.228, 5.76), true, 3.0, 10.0)
	var tank := Sim.add_unit(UnitFactory.tank("Tank A", land))
	var vijand := Sim.add_unit(UnitFactory.red_tank("Tank B", land + Vector3(3.0, 0.0, 0.0)))
	tank.pk = 1.0

	# 1. Vuren vrij: hij schiet.
	tank.fire_mode = 0
	tank.sim_engage(0.0)
	_ok(vijand.health == 7, "vuren vrij: de tank schiet meteen (%d)" % vijand.health)

	# 2. Niet vuren: geen schot, geen munitie eraf.
	tank.fire_mode = 2
	tank.ammo = 40
	tank.fire_left_s = 0.0
	var health_before := vijand.health
	tank.sim_engage(0.0)
	_ok(vijand.health == health_before and tank.ammo == 40, "niet vuren: hij schiet niet en verspeelt geen munitie")

	# 3. Alleen terugvuren: eerst niets, na een treffer wel.
	tank.fire_mode = 1
	tank.last_hit_time = -1e9
	tank.fire_left_s = 0.0
	tank.sim_engage(0.0)
	_ok(vijand.health == health_before, "alleen terugvuren: zolang hij niet beschoten wordt, schiet hij niet")
	tank.take_damage(1, "de test")
	tank.fire_left_s = 0.0
	tank.sim_engage(0.0)
	_ok(vijand.health == health_before - 1, "alleen terugvuren: na een treffer schiet hij terug")
	_ok(tank.last_hit_time > -1e8, "en de tijd van die treffer is onthouden (%s)" % tank.last_hit_time)

	# 4. Radar: aan, uit en alleen bij contact.
	var ewr := Sim.add_unit(UnitFactory.ewr("EWR Test", land))
	ewr.radar_mode = 1
	ewr._apply_radar_order()
	_ok(not ewr.emitting, "radar uit: hij zendt niet")
	ewr.radar_mode = 0
	ewr._apply_radar_order()
	_ok(ewr.emitting, "radar aan: hij zendt")

	ewr.radar_mode = 2
	ewr._apply_radar_order()
	_ok(not ewr.emitting, "radar bij contact: zonder vliegtuigen in bereik zendt hij niet")
	var jet := Sim.add_unit(UnitFactory.red_fighters("Rood Test", land + Vector3(0.0, 10.0, 50.0)))
	ewr._apply_radar_order()
	_ok(ewr.emitting, "radar bij contact: met een toestel in bereik zendt hij wel")
	jet.alive = false
	Sim._cleanup()
	ewr._apply_radar_order()
	_ok(not ewr.emitting, "radar bij contact: en daarna zwijgt hij weer")

	# 5. De standen zijn wat het paneel toont.
	_ok(tank.fire_mode >= 0 and tank.fire_mode <= 2 and ewr.radar_mode >= 0 and ewr.radar_mode <= 2,
		"beide standen vallen binnen 0-2 (vuur %d, radar %d)" % [tank.fire_mode, ewr.radar_mode])

	print("--- orderstest: %d checks, %d failures ---" % [checks, fails])
	print("ORDERSTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
