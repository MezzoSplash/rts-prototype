extends Node
## Land- en zeetest: een tank blijft op land, een boot op water, en de tab Bouwen kent ze.
## Start met: godot --headless --path . -- --terraintest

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
	# Dezelfde kaartdata die MapBuilder gebruikt, zodat de test dezelfde kust ziet.
	var f := FileAccess.open("res://data/noordzee.json", FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	Land.setup(data["land"])

	var leeuwarden := Geo.to_map(53.228, 5.76)
	var zee := Geo.to_map(54.6, 3.0)          # ruim in de Noordzee, ver van de kust
	var den_helder := Geo.to_map(52.96, 4.75)
	_ok(Land.is_land(leeuwarden), "Leeuwarden ligt op land")
	_ok(not Land.is_land(zee), "een punt midden in de Noordzee is water")
	_ok(Land.is_land(Geo.to_map(52.96, 4.75)), "Den Helder ligt op land")

	# Een tank op het strand: een opdracht de zee in mag niet lukken.
	var tank := Sim.add_unit(UnitFactory.tank("Tank 1", Land.find_spot(leeuwarden, true, 3.0, 10.0)))
	_ok(Land.is_land(tank.pos), "de tank staat op land (%s)" % tank.pos)
	_ok(tank.ground == 1, "de tank wil alleen land")
	tank.order_move(zee)
	for i in 20:
		tank._move(3600.0)   # twintig uur rijden, ver genoeg om de kust te halen
	_ok(Land.is_land(tank.pos), "na een opdracht de zee in staat hij nog op land (%s)" % tank.pos)
	_ok(tank.destination == null, "en de onmogelijke opdracht is vervallen")

	# Een boot op zee: een opdracht het land op mag niet lukken.
	var boot_spot := Land.find_spot(Geo.to_map(52.96, 4.75), false, 3.0, 30.0)
	var boot := Sim.add_unit(UnitFactory.boat("MTB 1", boot_spot))
	_ok(not Land.is_land(boot.pos), "de boot ligt op water (%s)" % boot.pos)
	_ok(boot.ground == 2, "de boot wil alleen water")
	boot.order_move(leeuwarden)
	for i in 20:
		boot._move(3600.0)
	_ok(not Land.is_land(boot.pos), "na een opdracht het land op ligt hij nog op water (%s)" % boot.pos)
	_ok(boot.destination == null, "en die opdracht is ook vervallen")

	# De tab Bouwen kent ze: in de catalogus met de juiste rij.
	_ok(Production.CATALOG.has("tank") and Production.CATALOG["tank"]["cat"] == "land",
		"de tank staat in de catalogus onder land")
	_ok(Production.CATALOG.has("boot") and Production.CATALOG["boot"]["cat"] == "zee",
		"de boot staat in de catalogus onder zee")
	var base := Sim.add_unit(UnitFactory.base("Testbasis", leeuwarden, 3, 100.0))
	base.build_options.assign(["tank", "boot"])
	Sim.budget[Sim.BLUE] = 1000.0   # genoeg voor allebeide; zonder scenario staat het budget op nul
	_ok(Production.problem(base, "tank") == "" and Production.problem(base, "boot") == "",
		"en ze zijn te bouwen zodra de basis ze aanbiedt")
	_ok(UnitFactory.tank("Tank 2", leeuwarden).weapon_range_km == 4.0 and UnitFactory.boat("MTB 2", zee).weapon_range_km == 10.0,
		"wapens tegen grond- en zeedoelen met eigen bereik (4 en 10 km)")

	# De tab Status mag niet leeg zijn, en er moet een model zijn (ook al is het een blok op maat).
	_ok(tank.status_text().length() > 20 and "op land" in tank.status_text(),
		"de Status-tab van de tank is gevuld (%s)" % tank.status_text())
	_ok(boot.status_text().length() > 20 and "op water" in boot.status_text(),
		"de Status-tab van de boot is gevuld (%s)" % boot.status_text())
	var tank_holder := Node3D.new()
	UnitModels.build_into(tank_holder, Unit.Kind.TANK, 0, true)
	_ok(tank_holder.get_child_count() >= 3, "de tank heeft een model (%d delen)" % tank_holder.get_child_count())
	var boat_holder := Node3D.new()
	UnitModels.build_into(boat_holder, Unit.Kind.BOAT, 0, true)
	_ok(boat_holder.get_child_count() >= 3, "de boot heeft een model (%d delen)" % boat_holder.get_child_count())
	tank_holder.free()
	boat_holder.free()

	print("--- terraintest: %d checks, %d failures ---" % [checks, fails])
	print("TERRAINTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
