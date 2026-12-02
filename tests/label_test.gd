extends Node
## Labeltest: het kaartlabel toont zonder selectie alleen de naam, en met selectie hoogte en snelheid.
## Start met: godot --headless --path . -- --labeltest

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
	Sim.hovered_id = 0
	var jet := UnitFactory.fighters("Test Jet", Geo.to_map(52.0, 4.0, 8.0), null)
	Sim.add_unit(jet)
	jet.selected = false
	jet._update_label(false)
	var plain := jet.label.text
	_ok(plain.begins_with("Test Jet"), "zonder selectie begint het label met de naam (%s)" % plain)
	_ok(not "km/u" in plain, "zonder selectie staat er geen snelheid in (%s)" % plain)

	jet.selected = true
	jet._update_label(false)
	var chosen := jet.label.text
	_ok("km/u" in chosen, "met selectie staat de snelheid erbij (%s)" % chosen)
	_ok("km ·" in chosen or " km" in chosen, "met selectie staat de hoogte erbij (%s)" % chosen)

	# Hover doet hetzelfde als een selectie, zonder de selectie te veranderen.
	jet.selected = false
	Sim.hovered_id = jet.get_instance_id()
	jet._update_label(false)
	_ok("km/u" in jet.label.text, "onder de muis staat de snelheid er ook (%s)" % jet.label.text)

	print("--- labeltest: %d checks, %d failures ---" % [checks, fails])
	print("LABELTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
