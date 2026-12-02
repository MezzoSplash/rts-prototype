class_name Hud
extends CanvasLayer
## Schermteksten: tijd, golven, score, het infopaneel, berichten, uitleg, de sleepbox en een schaalbalk.

var camera: RtsCamera
var red_ai: RedAI
var main  ## Main-node, voor de selectie
var select_box: SelectBox
var panel: UnitPanel

var _top: Label
var _info: Label
var _help: Label
var _help_static := ""  ## de vaste uitleg; de hint van de selectie komt er als eerste regel boven
var _scale: ScaleBar
var _log_box: VBoxContainer


func _ready() -> void:
	_top = _label(17)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_info = _label(16)
	_info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.text = "Klik op een eenheid, of sleep een box om er meer te kiezen"
	_help = _label(14)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help.modulate = Color(1, 1, 1, 0.75)
	_help_static = "\n".join([
		"Linkerklik: selecteren (ook een basis: bouwen)   Slepen: box   Shift: erbij",
		"Rechterklik: erheen   op een vijand: doel   op een basis: landen of aanmeren",
		"R: radar aan/uit   F: camera volgt   Tab: volgende   Esc: niets geselecteerd",
		"WASD of pijlen: schuiven   Q/E: draaien   Muiswiel: zoomen   Middelste knop: slepen",
		"1/2/3: tijd x10/x20/x40 (alleen om te testen)",
		"Lichte ring: radar ziet vliegtuigen   Cyaan ring: radar ziet laagvliegers   Oranje: wapenbereik",
	])
	_help.text = _help_static
	# een donkere plaat achter de uitleg, anders ligt de tekst over de namen op de kaart heen
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.09, 0.62)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	_help.add_theme_stylebox_override("normal", sb)
	_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_help.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_log_box = VBoxContainer.new()
	_log_box.anchor_left = 1.0
	_log_box.anchor_right = 1.0
	_log_box.offset_left = -560
	_log_box.offset_right = -16
	_log_box.offset_top = 12
	_log_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_log_box.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_log_box)

	# het infopaneel staat linksonder en groeit naar boven mee met de inhoud
	var dock := VBoxContainer.new()
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.alignment = BoxContainer.ALIGNMENT_END
	dock.anchor_top = 0.0
	dock.anchor_bottom = 1.0
	dock.offset_left = 16
	dock.offset_right = 16 + UnitPanel.WIDTH
	dock.offset_top = 70
	dock.offset_bottom = -16
	add_child(dock)
	panel = UnitPanel.new()
	panel.main = main
	dock.add_child(panel)

	select_box = SelectBox.new()
	add_child(select_box)

	_scale = ScaleBar.new()
	_scale.anchor_left = 0.5
	_scale.anchor_right = 0.5
	_scale.anchor_top = 1.0
	_scale.anchor_bottom = 1.0
	_scale.offset_left = -150
	_scale.offset_right = 150
	_scale.offset_top = -52
	_scale.offset_bottom = -16
	add_child(_scale)

	Sim.event_message.connect(_on_message)


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(l)
	return l


func _on_message(text: String, color: Color) -> void:
	var l := Label.new()
	l.text = "%s  %s" % [_clock(Sim.game_time), text]
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 544
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_log_box.add_child(l)
	while _log_box.get_child_count() > 8:
		var old := _log_box.get_child(0)
		_log_box.remove_child(old)
		old.queue_free()


func _process(_delta: float) -> void:
	var s: Dictionary = Sim.stats
	var next := ""
	if red_ai:
		next = "   Golf %d   volgende golf over %s" % [red_ai.wave, _real_seconds(red_ai.seconds_to_next_wave())]
	_top.text = "Speltijd %s   Tijd x%d%s\nBudget %d mln (+%d per uur)   Onderschept %d   Gemist %d   Inslagen %d   Rode jagers neer %d   Eigen verliezen %d" % [
		_clock(Sim.game_time), int(Sim.time_factor), next,
		int(Sim.budget[Sim.BLUE]), int(Sim.income_per_hour(Sim.BLUE)),
		s["intercepted"], s["missed"], s["impacts"], s["kills"], s["lost"]]
	_info.visible = not panel.visible
	if camera:
		_scale.km_per_px = camera.km_per_pixel()
		_scale.queue_redraw()
	_declutter_labels()


## Namen die op het scherm over elkaar heen vallen: de belangrijkste blijft staan, de rest wijkt.
## De drempel is in kilometers en schaalt mee met de zoom, want de namen houden op het scherm
## dezelfde grootte. Dit draait na de eenheden (die staan eerder in de boom), dus wat hier
## verborgen wordt blijft deze frame verborgen.
func _declutter_labels() -> void:
	if camera == null:
		return
	var gap_km := 95.0 * camera.km_per_pixel()
	var order: Array[Unit] = []
	for u in Sim.units:
		if u.alive and u.label != null and is_instance_valid(u.label) and u.label.visible:
			order.append(u)
	order.sort_custom(func(a, b): return _label_rank(a) > _label_rank(b))
	var kept: Array[Unit] = []
	for u in order:
		var clash := false
		for k in kept:
			if Geo.flat_distance(u.pos, k.pos) < gap_km:
				clash = true
				break
		if clash:
			u.label.visible = false
		else:
			kept.append(u)


## Geselecteerd gaat voor, dan wat kan bewegen, dan de rest.
func _label_rank(u: Unit) -> int:
	if u.selected:
		return 3
	if u.movable:
		return 2
	return 1


## H: de uitleg wegzetten als hij in de weg zit.
func toggle_help() -> void:
	_help.visible = not _help.visible


static func _clock(game_s: float) -> String:
	var t := int(game_s)
	return "%02d:%02d:%02d" % [t / 3600, (t / 60) % 60, t % 60]


static func _real_seconds(game_s: float) -> String:
	var real := maxf(game_s / Sim.time_factor, 0.0)
	return "%d s" % int(ceil(real))


## De hint bij de geselecteerde eenheid (rechterklik, R, F). Leeg betekent: geen selectie.
func set_context_help(text: String) -> void:
	if _help == null:
		return
	_help.text = _help_static if text == "" else text + "\n" + _help_static


## Ligt de muis boven het infopaneel? Dan is er geen eenheid "onder de muis".
func is_over_ui(screen: Vector2) -> bool:
	return panel != null and panel.visible and panel.get_global_rect().has_point(screen)
