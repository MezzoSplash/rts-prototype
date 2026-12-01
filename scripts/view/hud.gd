class_name Hud
extends CanvasLayer
## Schermteksten: tijd, golven, score, geselecteerde eenheid, berichten, uitleg en een schaalbalk.

var camera: RtsCamera
var red_ai: RedAI
var main  ## Main-node, voor de selectie

var _top: Label
var _info: Label
var _help: Label
var _scale: ScaleBar
var _log_box: VBoxContainer


func _ready() -> void:
	_top = _label(17)
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_info = _label(16)
	_info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_help = _label(14)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help.modulate = Color(1, 1, 1, 0.75)
	_help.text = "\n".join([
		"Linkerklik: selecteren   Rechterklik: verplaatsen   Tab: volgende eenheid",
		"R: radar aan/uit   F: camera volgt selectie",
		"WASD of pijlen: schuiven   Q/E: draaien   Muiswiel: zoomen   Middelste knop: slepen",
		"1/2/3: tijd x10/x20/x40 (alleen om te testen)",
		"Lichte ring: radar ziet vliegtuigen   Cyaan ring: radar ziet laagvliegers   Oranje: wapenbereik",
	])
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
	_top.text = "Speltijd %s   Tijd x%d%s\nOnderschept %d   Gemist %d   Inslagen %d   Eigen verliezen %d" % [
		_clock(Sim.game_time), int(Sim.time_factor), next,
		s["intercepted"], s["missed"], s["impacts"], s["lost"]]
	var sel: Unit = main.selected if main else null
	_info.text = sel.info_text() if sel != null and is_instance_valid(sel) and sel.alive else "Klik op een blauwe eenheid"
	if camera:
		_scale.km_per_px = camera.km_per_pixel()
		_scale.queue_redraw()


static func _clock(game_s: float) -> String:
	var t := int(game_s)
	return "%02d:%02d:%02d" % [t / 3600, (t / 60) % 60, t % 60]


static func _real_seconds(game_s: float) -> String:
	var real := maxf(game_s / Sim.time_factor, 0.0)
	return "%d s" % int(ceil(real))
