extends Node
## Vechttest voor land en zee: wie raakt wie, hoeveel schade, en hoe gauw is het over.
## Start met: godot --headless --path . -- --fighttest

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

	var leeuwarden := Geo.to_map(53.228, 5.76)
	var land := Land.find_spot(leeuwarden, true, 3.0, 10.0)
	var water := Land.find_spot(Geo.to_map(52.96, 4.75), false, 8.0, 30.0)

	# 1. Een tank raakt een tank op 3 km, en doet één punt per granaat.
	var tank := Sim.add_unit(UnitFactory.tank("Tank A", land))
	var vijand := Sim.add_unit(UnitFactory.red_tank("Tank B", land + Vector3(3.0, 0.0, 0.0)))
	tank.pk = 1.0   # geen geluk in een test
	_ok(tank.can_engage(vijand), "de tank ziet de rode tank als doel")
	_ok(tank.weapon_damage == 1, "een granaat doet één punt")
	tank.sim_engage(0.0)
	_ok(vijand.health == 7, "na één schot staat de rode tank op 7/8 (%d)" % vijand.health)

	# 2. Vuren kost munitie en tijd: meteen nog een schot mag niet.
	var munitie := tank.ammo
	tank.sim_engage(1.0)
	_ok(tank.ammo == munitie, "binnen het vuurtempo gaat er geen granaat af")
	tank.sim_engage(tank.fire_interval_s)
	_ok(tank.ammo == munitie - 1, "na de herlaadtijd wel")

	# 3. Acht treffers en de tank is weg.
	for i in 8:
		if vijand.alive:
			tank.pk = 1.0
			tank.fire_left_s = 0.0
			if tank.ammo <= 0:
				tank.ammo = 40
			tank.sim_engage(0.0)
	_ok(not vijand.alive, "na acht granaten is de rode tank uitgeschakeld")

	# 4. Een tank schiet niet op een boot, en een boot niet op een tank.
	var boot := Sim.add_unit(UnitFactory.boat("MTB A", water))
	_ok(not tank.can_engage(boot), "een tank schiet niet op een boot")
	_ok(not boot.can_engage(tank), "een boot schiet niet op een tank op het land")

	# 5. Twee torpedo's en een boot zinkt.
	var doel := Sim.add_unit(UnitFactory.red_boat("MTB B", water + Vector3(2.0, 0.0, 0.0)))
	boot.pk = 1.0
	_ok(boot.weapon_damage == 2, "een torpedo doet twee punten")
	boot.sim_engage(0.0)
	_ok(doel.health == 2, "na één torpedo staat de rode boot op 2/4 (%d)" % doel.health)
	boot.fire_left_s = 0.0
	boot.sim_engage(0.0)
	_ok(not doel.alive, "na twee torpedo's is de rode boot gezonken")

	# 6. Rood heeft eigen tanks en boten in het scenario.
	Sim.units = []
	Sim._cleanup()
	Scenario.spawn_blue()
	var rood_tanks := 0
	var rood_boten := 0
	for u in Sim.units:
		if u.team == Sim.RED and u.kind == Unit.Kind.TANK:
			rood_tanks += 1
		if u.team == Sim.RED and u.kind == Unit.Kind.BOAT:
			rood_boten += 1
	_ok(rood_tanks >= 1, "het scenario heeft rode tanks (%d)" % rood_tanks)
	_ok(rood_boten >= 1, "en een rode boot (%d)" % rood_boten)

	print("--- fighttest: %d checks, %d failures ---" % [checks, fails])
	print("FIGHTTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
