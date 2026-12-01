extends Node
## Test bouwen, landen, aanmeren, brandstof, bewapening, koppels en doelen in de simulatie.
## Het spel laadt deze node zelf bij:
##   godot --headless --path . -- --featuretest
## Print OK of FOUT per stap en sluit af met code 0 (alles goed) of 1.

var main
var failures := 0


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _run() -> void:
	Sim.running = false
	# waakhond: loopt de test vast (bijvoorbeeld door een scriptfout), dan stopt het spel toch
	get_tree().create_timer(120.0).timeout.connect(func():
		printerr("--- functietest: vastgelopen ---")
		get_tree().quit(2))
	# zonder rode aanvallen, zodat de test elke keer hetzelfde doet; het testdoel zetten we zelf neer
	Sim.ticked.disconnect(main.red_ai._on_tick)
	var leeuwarden := _unit("Vliegbasis Leeuwarden")
	var den_helder := _unit("Marinehaven Den Helder")

	# --- bouwen en annuleren
	var start_budget: float = Sim.budget[Sim.BLUE]
	_check(Production.queue(leeuwarden, "koppel"), "koppel jagers inplannen op Leeuwarden")
	_check(is_equal_approx(Sim.budget[Sim.BLUE], start_budget - 160.0), "160 mln afgeschreven")
	_check(Production.problem(leeuwarden, "awacs") == "te weinig budget", "AWACS kan niet: te weinig budget")
	_check(Production.problem(den_helder, "koppel") == "kan hier niet gebouwd worden", "geen jagers op een marinehaven")
	Production.queue(den_helder, "sam")
	Production.cancel(den_helder, 0)
	_check(is_equal_approx(Sim.budget[Sim.BLUE], start_budget - 160.0) and den_helder.build_queue.is_empty(), "annuleren geeft het geld terug")
	_ticks(1200.0)
	var k3 := _unit("Koppel 3")
	_check(k3 != null and k3.parked_at == leeuwarden, "Koppel 3 is gebouwd en staat op Leeuwarden")
	_check(k3 != null and not k3.emitting, "op de grond staat zijn radar uit")

	# --- bewapening wisselen en herladen op de grond
	_check(Flights.change_loadout(k3, "lang"), "bewapening naar lange afstand")
	_check(k3.ammo == 0 and k3.max_ammo == 4 and is_equal_approx(k3.weapon_range_km, 140.0), "leeg, 4 raketten van 140 km te laden")
	_ticks(4 * 120.0 + 10.0)
	_check(k3.ammo == 4, "na 8 minuten speltijd weer vol (%d/4)" % k3.ammo)
	var k1 := _unit("Koppel 1")
	_check(Flights.loadout_problem(k1, "lang") == "alleen op de grond", "in de lucht kan bewapening niet wisselen")

	# --- splitsen en samenvoegen
	var k4 := Flights.split(k3)
	_check(k4 != null and k3.health == 1 and k4.health == 1 and k4.parked_at == leeuwarden, "splitsen: twee losse toestellen op de basis")
	_check(k3.ammo + k4.ammo == 4 and k4.loadout == "lang", "raketten en bewapening gaan mee")
	_check(Flights.merge([k3, k4], k3) == k3 and k3.health == 2 and not k4.alive, "samenvoegen tot één koppel")
	_check(Flights.merge_problem([k3, k1]) != "", "niet samenvoegen met een vlucht in de lucht: %s" % Flights.merge_problem([k3, k1]))

	# --- opstijgen en landen
	k3.order_move(leeuwarden.pos + Vector3(0, 0, -60))
	_ticks(2.0)
	_check(k3.parked_at == null and k3.emitting and k3.pos.y > 7.0, "opstijgen: in de lucht, radar weer aan")
	_ticks(300.0)
	k3.order_return(leeuwarden)
	_ticks(600.0)
	_check(k3.parked_at == leeuwarden, "landen op Leeuwarden")

	# --- brandstof: bijna leeg, zelf terug, tanken en weer naar de patrouille
	var patrol: Vector3 = k1.destination
	k1.fuel_s = 500.0
	_ticks(4.0)
	_check(k1.return_to == leeuwarden, "bijna lege tank: Koppel 1 keert zelf terug")
	_ticks(600.0)
	_check(k1.parked_at == leeuwarden, "Koppel 1 is geland om te tanken")
	_ticks(1300.0)
	_check(k1.parked_at == null and k1.destination != null and Geo.flat_distance(k1.destination, patrol) < 1.0,
		"vol getankt: weer op weg naar zijn patrouille")

	# --- schip naar de haven, herladen
	var fregat := _unit("Fregat Noord")
	fregat.ammo = 20
	fregat.order_return(den_helder)
	_ticks(8000.0)
	_check(fregat.parked_at == den_helder, "Fregat Noord ligt in Den Helder")
	_ticks(12 * 90.0 + 10.0)
	_check(fregat.ammo == 32, "in de haven weer vol geladen (%d/32)" % fregat.ammo)
	_check(fregat.weapon_range_km > 0 and fregat.reload_rate_s() > 0.0, "herladen kan in de haven")
	fregat.order_move(Land.find_spot(den_helder.pos, false, 8.0, 40.0))
	_ticks(2.0)
	_check(fregat.parked_at == null and not Land.is_land(fregat.destination), "uitvaren naar open zee")

	# --- opgegeven doel: SAM schiet er eerst op, jagers jagen erop
	var sam := _unit("SAM Den Helder")
	var red := Sim.add_unit(UnitFactory.red_fighters("Testdoel", sam.pos + Vector3(0, 10, -90)))
	red.destination = red.pos
	red.loiter_radius_km = 10.0
	_ticks(2.0)
	_check(Sim.quality(Sim.BLUE, red) >= 3, "testdoel is vuurklaar voor blauw")
	sam.order_attack(red)
	_ticks(2.0)
	_check(red in sam.engaged_targets() or not red.alive, "SAM schiet op het opgegeven doel")
	var k2 := _unit("Koppel 2")
	k2.order_attack(red)
	_check(k2.chase and k2.priority_target == red, "Koppel 2 jaagt op het doel")
	k2.clear_target()
	_check(not k2.chase and k2.priority_target == null, "doel loslaten")

	# --- toestellen op een basis die vernietigd wordt, gaan mee
	var parked_before := leeuwarden.parked_units().size()
	leeuwarden.destroy("test")
	_ticks(2.0)
	_check(parked_before > 0 and _unit("Koppel 3") == null, "basis weg: wat erop stond is ook weg")

	# --- inkomen
	var b0: float = Sim.budget[Sim.BLUE]
	var per_hour: float = Sim.income_per_hour(Sim.BLUE)
	_ticks(3600.0)
	_check(absf(Sim.budget[Sim.BLUE] - b0 - per_hour) < 5.0, "inkomen: +%d mln in een uur speltijd" % int(per_hour))

	# --- knoppen in het paneel
	main.select_units([den_helder])
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: UnitPanel = main.hud.panel
	var texts := PackedStringArray()
	for b in panel._action_buttons:
		texts.append(b.text)
	_check("Luchtverdedigingsfregat · 600 mln" in texts and "SAM-batterij · 250 mln" in texts,
		"paneel van Den Helder toont bouwknoppen: %s" % ", ".join(texts))
	var sam_button: Button = null
	for b in panel._action_buttons:
		if b.text.begins_with("SAM-batterij"):
			sam_button = b
	var before_q := den_helder.build_queue.size()
	sam_button.pressed.emit()
	_check(den_helder.build_queue.size() == before_q + 1, "knop SAM-batterij zet hem in de wachtrij")
	_ticks(1800.0)
	var new_sam := _unit("SAM Den Helder 2")
	_check(new_sam != null and Land.is_land(new_sam.pos), "nieuwe SAM Den Helder 2 staat op land")

	printerr("--- functietest: %s ---" % ("alles goed" if failures == 0 else "%d fout" % failures))
	get_tree().quit(1 if failures > 0 else 0)


func _ticks(game_s: float) -> void:
	for i in int(ceil(game_s / 2.0)):
		Sim.tick(2.0)


func _unit(n: String) -> Unit:
	for u in Sim.units:
		if u.alive and u.display_name == n:
			return u
	return null


func _check(ok: bool, what: String) -> void:
	printerr(("OK    " if ok else "FOUT  ") + what)
	if not ok:
		failures += 1
