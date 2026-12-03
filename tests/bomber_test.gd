extends Node
## Bommenwerpers: een rode bommenwerper vliegt op het doel af, lanceert op 400 km zijn raketten en
## gaat met lege rekken terug. Start met: godot --headless --path . -- --bombertest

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

	var base := Sim.add_unit(UnitFactory.base("Testbasis", Geo.to_map(53.228, 5.76), 3, 100.0))
	Scenario.targets = [base]
	# 800 km noordelijk: buiten het lanceerbereik van 400 km.
	var bomber := Sim.add_unit(UnitFactory.red_bomber("Bommenwerper 1", base.pos + Vector3(0.0, 10.0, -800.0)))
	_ok(bomber.kind == Unit.Kind.BOMBER, "het is een bommenwerper")
	_ok(bomber.speed_kmh == 900.0 and bomber.ammo == 4, "900 km/u en vier raketten")
	_ok(bomber.weapon_range_km == 400.0, "lanceert vanaf 400 km")
	_ok(bomber.is_aircraft(), "en hij telt als vliegtuig, dus jagers en SAM's kunnen hem raken")

	# Ver weg: hij vliegt op het doel af.
	var ai = load("res://scripts/ai/red_ai.gd").new()
	ai._steer_bombers()
	_ok(bomber.destination != null, "buiten 400 km vliegt hij op het doel af")
	var far_d := Geo.flat_distance(bomber.pos, base.pos)
	_ok(far_d > 400.0, "en hij is nog ver weg (%.0f km)" % far_d)

	# Binnen bereik: hij lanceert en blijft staan.
	bomber.pos = base.pos + Vector3(300.0, 10.0, 0.0)
	var before := Sim.units.size()
	ai._steer_bombers()
	_ok(bomber.ammo == 3, "binnen 400 km lanceert hij één raket (%d over)" % bomber.ammo)
	_ok(Sim.units.size() == before + 1, "er is een kruisraket bij gekomen")
	_ok(bomber.destination == null, "en hij blijft staan om te lanceren")

	# Lege rekken: terug naar het noorden.
	bomber.ammo = 0
	ai._steer_bombers()
	_ok(bomber.destination != null and bomber.destination.z < bomber.pos.z,
		"met lege rekken gaat hij terug naar het noorden")
	ai.free()

	# Twee treffers op een bommenwerper: één gezondheid, dus meteen weg.
	var b2 := Sim.add_unit(UnitFactory.red_bomber("Bommenwerper 2", Geo.to_map(56.0, 4.0)))
	_ok(b2.health == 1, "een bommenwerper is één treffer")
	b2.take_hit("de test")
	_ok(not b2.alive, "en dan is hij weg")

	print("--- bombertest: %d checks, %d failures ---" % [checks, fails])
	print("BOMBERTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
