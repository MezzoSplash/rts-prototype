extends Node
## SAM-hinderlaag: een zendende SAM jaagt een jager weg, een zwijgende SAM verrast hem.
## Start met: godot --headless --path . -- --ambushtest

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
	Sim.evades = 0
	Sim.ambush_tries = 0
	Sim.ambush_hits = 0
	var f := FileAccess.open("res://data/noordzee.json", FileAccess.READ)
	Land.setup(JSON.parse_string(f.get_as_text())["land"])

	var sam := Sim.add_unit(UnitFactory.sam("SAM Test", Land.find_spot(Geo.to_map(53.30, 5.60), true, 2.0, 8.0)))
	var jet := Sim.add_unit(UnitFactory.red_fighters("Rood 1", Geo.to_map(53.60, 5.60)))

	# 1. Een zendende SAM: de jager hoort hem en wijkt uit.
	sam.emitting = true
	sam.radar_mode = 0
	Sim._update_sensors()
	Sim._update_rwr()
	var peak := jet.rwr_peak()
	_ok(not peak.is_empty() and int(peak["kind"]) == Unit.Kind.SAM,
		"de jager hoort de SAM die zendt (sterkte %d)" % (0 if peak.is_empty() else int(peak["strength"])))
	var ai = load("res://scripts/ai/red_ai.gd").new()
	var evaded: bool = ai._evade_sam(jet)
	_ok(evaded, "en hij wijkt uit")
	_ok(Sim.evades == 1, "de teller voor uitwijken staat op 1 (%d)" % Sim.evades)
	_ok(jet.destination != null, "hij heeft een nieuwe koers gekregen")
	var second: bool = ai._evade_sam(jet)
	_ok(not second, "binnen drie minuten wijkt hij niet nog een keer uit")
	ai.free()

	# 2. Een zwijgende SAM: geen waarschuwing, dus een hinderlaag als hij schiet.
	sam.radar_mode = 1
	sam._apply_radar_order()
	Sim._update_sensors()
	Sim._update_rwr()
	_ok(jet.rwr_peak().is_empty(), "zonder zenden hoort de jager niets")
	sam.weapon_range_km = 100.0
	sam.ammo = 8
	sam.pk = 1.0
	Sim.quality(Sim.RED, sam)  # alleen lezen; de SAM heeft zelf kwaliteit 3
	Sim.contacts[Sim.BLUE][jet] = 3
	sam.sim_engage(0.0)
	_ok(Sim.ambush_tries >= 1, "de zwijgende SAM vuurt een hinderlaagschot af (%d)" % Sim.ambush_tries)

	# 3. Een SAM die wél zendt, is geen hinderlaag: de jager was gewaarschuwd.
	sam.radar_mode = 0
	sam._apply_radar_order()
	sam.fire_left_s = 0.0
	sam.ammo = 8
	var tries_before := Sim.ambush_tries
	Sim._update_sensors()
	Sim._update_rwr()
	sam.sim_engage(0.0)
	_ok(Sim.ambush_tries == tries_before, "zendt de SAM, dan telt zijn schot niet als hinderlaag")

	print("--- ambushtest: %d checks, %d failures ---" % [checks, fails])
	print("AMBUSHTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
