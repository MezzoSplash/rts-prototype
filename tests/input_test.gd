extends Node
## Test de besturing met nagemaakte muis- en toetsgebeurtenissen: klikken, slepen, Shift-klik,
## rechterklik en R. Het spel laadt deze node zelf bij:
##   godot --path . -- --inputtest
## Print OK of FOUT per stap en sluit af met code 0 (alles goed) of 1.

var main
var failures := 0


func _ready() -> void:
	main = get_parent()
	_run.call_deferred()


func _run() -> void:
	var tree := get_tree()
	Sim.running = false
	main.camera.focus_on(Geo.to_map(53.3, 5.7), 120.0)
	for i in 30:
		Sim.tick(2.0)
	Sim.alpha = 1.0
	for i in 3:
		await tree.process_frame

	var k1: Unit = _unit("Koppel 1")
	var k2: Unit = _unit("Koppel 2")
	var ewr: Unit = _unit("EWR Friesland")
	var p1 := _screen(k1)
	var p2 := _screen(k2)
	var pe := _screen(ewr)

	# 1. klikken selecteert één eenheid
	_click(p1, MOUSE_BUTTON_LEFT)
	await tree.process_frame
	_check(main.selection.size() == 1 and main.selected == k1, "klik selecteert Koppel 1")

	# 2. slepen om alle drie selecteert ze alle drie, met de jagers vooraan
	var lo := Vector2(minf(p1.x, minf(p2.x, pe.x)), minf(p1.y, minf(p2.y, pe.y))) - Vector2(20, 20)
	var hi := Vector2(maxf(p1.x, maxf(p2.x, pe.x)), maxf(p1.y, maxf(p2.y, pe.y))) + Vector2(20, 20)
	_press(lo, true)
	_motion(lo.lerp(hi, 0.5))
	_motion(hi)
	await tree.process_frame
	_check(main.hud.select_box.rect.size.x > 10.0, "box is zichtbaar tijdens slepen")
	_press(hi, false)
	await tree.process_frame
	_check(main.selection.size() >= 3 and k1 in main.selection and k2 in main.selection and ewr in main.selection,
		"box selecteert Koppel 1, Koppel 2 en EWR (%d geselecteerd)" % main.selection.size())
	_check(main.selected.movable, "eerste in de selectie kan bewegen (%s)" % main.selected.display_name)
	_check(main.hud.select_box.rect.size == Vector2.ZERO, "box verdwijnt na loslaten")

	# 3. Shift-klik haalt de EWR weer weg
	_click(pe, MOUSE_BUTTON_LEFT, true)
	await tree.process_frame
	_check(not ewr in main.selection and k1 in main.selection, "Shift-klik haalt EWR uit de selectie")

	# 4. rechterklik stuurt beide jagers
	var before1 = k1.destination
	var before2 = k2.destination
	_click(p1 + Vector2(0, -150), MOUSE_BUTTON_RIGHT)
	await tree.process_frame
	_check(k1.destination != before1 and k2.destination != before2, "rechterklik geeft beide jagers een bestemming")

	# 5. R zet de radars van de hele selectie uit, en weer aan
	_key(KEY_R)
	await tree.process_frame
	_check(not k1.emitting and not k2.emitting, "R zet beide radars uit")
	_key(KEY_R)
	await tree.process_frame
	_check(k1.emitting and k2.emitting, "nog een keer R zet ze weer aan")

	# 6. rechterklik op de eigen vliegbasis: landen
	var leeuwarden: Unit = _unit("Vliegbasis Leeuwarden")
	_click(p1, MOUSE_BUTTON_LEFT)
	await tree.process_frame
	_click(_screen(leeuwarden), MOUSE_BUTTON_RIGHT)
	await tree.process_frame
	_check(k1.return_to == leeuwarden, "rechterklik op Leeuwarden: Koppel 1 gaat landen")

	# 7. rechterklik op een vijandelijk contact: dat wordt het doel, en de jagers jagen erop
	var red: Unit = Sim.add_unit(UnitFactory.red_fighters("Testdoel", k2.pos + Vector3(0, 2, -40)))
	red.destination = red.pos
	Sim.tick(2.0)
	Sim.alpha = 1.0
	await tree.process_frame
	_click(_screen(k2), MOUSE_BUTTON_LEFT)
	await tree.process_frame
	_click(_screen(red), MOUSE_BUTTON_RIGHT)
	await tree.process_frame
	_check(k2.priority_target == red and k2.chase, "rechterklik op het testdoel: Koppel 2 jaagt erop")

	# 8. basis aanklikken en met de muis op de bouwknop in het paneel drukken
	_click(_screen(leeuwarden), MOUSE_BUTTON_LEFT)
	for i in 3:
		await tree.process_frame
	var build_btn: Button = null
	for b in main.hud.panel._action_buttons:
		if b.text.begins_with("Koppel jagers"):
			build_btn = b
	_check(main.selected == leeuwarden and build_btn != null and not build_btn.disabled, "paneel van Leeuwarden toont de knop Koppel jagers")
	if build_btn:
		_click(build_btn.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)
		await tree.process_frame
	_check(leeuwarden.build_queue.size() == 1, "klik op de knop: koppel jagers in de wachtrij")
	_check(main.selected == leeuwarden, "klikken in het paneel verandert de selectie niet")

	# 9. klikken op leeg water maakt de selectie leeg; het paneel verdwijnt
	_click(Vector2(1300, 380), MOUSE_BUTTON_LEFT)  # rechts op de kaart, niet op het paneel
	await tree.process_frame
	await tree.process_frame
	_check(main.selection.is_empty() and not main.hud.panel.visible, "klik op leeg water: niets geselecteerd, paneel weg")

	# 7. H zet de uitleg weg en weer terug
	_key(KEY_H)
	await tree.process_frame
	_check(not main.hud._help.visible, "H zet de uitleg weg")
	_key(KEY_H)
	await tree.process_frame
	_check(main.hud._help.visible, "nog een keer H haalt de uitleg terug")

	# 8. ver uitgezoomd staan niet alle namen over elkaar heen
	main.camera.focus_on(Geo.to_map(54.1, 4.6), 1000.0)
	for i in 3:
		await tree.process_frame
	var named := 0
	var shown := 0
	for u in Sim.units:
		if u.alive and u.team == Sim.BLUE and u.kind != Unit.Kind.INTERCEPTOR and u.label != null:
			named += 1
			if u.label.visible:
				shown += 1
	_check(shown < named, "uitgezoomd blijven de namen uit elkaar (%d van %d zichtbaar)" % [shown, named])

	print("--- invoertest: %s ---" % ("alles goed" if failures == 0 else "%d fout" % failures))
	tree.quit(1 if failures > 0 else 0)


func _unit(n: String) -> Unit:
	for u in Sim.units:
		if u.display_name == n:
			return u
	return null


func _screen(u: Unit) -> Vector2:
	return main.camera.unproject_position(u.global_position)


func _press(at: Vector2, down: bool, shift := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	e.shift_pressed = shift
	Input.parse_input_event(e)  # via Input, zodat is_mouse_button_pressed klopt tijdens slepen
	Input.flush_buffered_events()


func _motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _click(at: Vector2, button: MouseButton, shift := false) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = at
		e.global_position = at
		e.shift_pressed = shift
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _check(ok: bool, what: String) -> void:
	print(("OK    " if ok else "FOUT  ") + what)
	if not ok:
		failures += 1
