class_name UnitPanel
extends PanelContainer
## Infopaneel van de geselecteerde eenheid: hoe hij eruitziet, wat hij ziet, waarmee hij schiet
## en waar hij nu mee bezig is. Bij een vijandelijk contact staat er alleen wat je sensoren weten.
## Leest de simulatie alleen uit; verandert niets.

const WIDTH := 372.0
const HEAD_COLOR := "#86aee0"
const DIM_COLOR := "#9aa7b4"
const QUALITY_NAMES := {1: "alleen contact", 2: "identificeert", 3: "vuurklaar"}

var main  ## Main-node, voor de selectie

var _title: Label
var _subtitle: Label
var _preview: UnitPreview
var _caption: Label
var _body: RichTextLabel
var _group_title: Label
var _group: HFlowContainer
var _hint: Label
var _timer := 0.0
var _group_key := ""
var _last_primary: Unit = null


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	size_flags_vertical = Control.SIZE_SHRINK_END
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.065, 0.1, 0.92)
	style.border_color = Color(0.38, 0.68, 1.0, 0.35)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12)
	add_theme_stylebox_override("panel", style)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	add_child(box)

	_title = _label(box, 19)
	_subtitle = _label(box, 13)
	_subtitle.modulate = Color(DIM_COLOR)
	_preview = UnitPreview.new()
	box.add_child(_preview)
	_caption = _label(box, 12)
	_caption.modulate = Color(DIM_COLOR)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_font_size_override("normal_font_size", 14)
	_body.add_theme_font_size_override("bold_font_size", 14)
	_body.add_theme_constant_override("line_separation", 2)
	box.add_child(_body)

	_group_title = _label(box, 12)
	_group_title.modulate = Color(HEAD_COLOR)
	_group = HFlowContainer.new()
	_group.add_theme_constant_override("h_separation", 4)
	_group.add_theme_constant_override("v_separation", 4)
	box.add_child(_group)

	_hint = _label(box, 12)
	_hint.modulate = Color(DIM_COLOR)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _label(parent: Control, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	var u: Unit = main.selected if main else null
	visible = u != null and is_instance_valid(u) and u.alive
	if not visible:
		_last_primary = null
		return
	_timer -= delta
	if u != _last_primary or _timer <= 0.0:
		_timer = 0.1
		_last_primary = u
		_refresh(u)


func _refresh(u: Unit) -> void:
	var q := Sim.quality(Sim.BLUE, u)
	var own := u.team == Sim.BLUE
	_fill_header(u, q, own)
	_body.text = _own_text(u) if own else _enemy_text(u, q)
	_fill_group()
	_hint.text = _hint_text(u, own)


# ------------------------------------------------------------------ kop en plaatje

func _fill_header(u: Unit, q: int, own: bool) -> void:
	if own:
		_title.text = u.display_name
		_title.modulate = Unit.BLUE_COLOR.lightened(0.25)
		_subtitle.text = u.kind_name()
	elif q <= 1:
		_title.text = "Onbekend contact"
		_title.modulate = Unit.UNKNOWN_COLOR
		_subtitle.text = "Je radar ziet dat er iets is, niet wat het is"
	else:
		_title.text = u.display_name if u.is_aircraft() else u.kind_name()
		_title.modulate = Unit.RED_COLOR.lightened(0.2)
		_subtitle.text = "Vijandelijk: " + u.kind_name().to_lower()
	_preview.visible = own or q >= 2
	if _preview.visible:
		_preview.show_model(u.kind, u.team)
		_caption.text = _size_text(u)
	else:
		_caption.text = "Geen plaatje: eerst identificeren, bijvoorbeeld met de AWACS"


func _size_text(u: Unit) -> String:
	var length := _length_text(u.model_size_km)
	match u.kind:
		Unit.Kind.FIGHTER:
			return "Ware lengte %s per toestel; het koppel vliegt met twee" % length
		Unit.Kind.BASE:
			return "Ware grootte: start- en landingsbaan van %s" % length
	return "Ware lengte %s" % length


static func _length_text(km: float) -> String:
	if km >= 1.0:
		return ("%.1f km" % km).replace(".", ",")
	return "%d m" % int(round(km * 1000.0))


# ------------------------------------------------------------------ eigen eenheid

func _own_text(u: Unit) -> String:
	var out := PackedStringArray()

	var status := PackedStringArray()
	if u.speed_kmh > 0.0:
		status.append("%d km/u" % int(u.speed_kmh))
	if u.is_aircraft():
		status.append("hoogte " + u.alt_text())
	elif u.kind == Unit.Kind.SHIP:
		status.append("op zee")
	if u.kind == Unit.Kind.FIGHTER:
		status.append("%d van %d toestellen" % [u.health, u.max_health])
	elif u.max_health > 1:
		status.append("staat %d/%d" % [u.health, u.max_health])
	if not status.is_empty():
		_section(out, "Status", " · ".join(status))

	if u.radar_range_km > 0.0:
		var cov := u.coverage_km()
		var state := "[color=#7dffa0]AAN[/color]" if u.emitting else "[color=#ff8a6a]UIT[/color]"
		var lines := PackedStringArray()
		lines.append("Radar %s · %d km · %s" % [state, int(u.radar_range_km), QUALITY_NAMES.get(u.radar_quality, "?")])
		lines.append("Vliegtuigen tot %d km, laagvliegers tot %d km" % [int(cov.x), int(cov.y)])
		if u.emitting:
			lines.append("Ziet nu %s" % _count_text(u.tracks.size(), "contact", "contacten"))
		else:
			lines.append("Onzichtbaar voor antiradarraketten en vijandelijke jagers, maar blind")
		_section(out, "Sensoren", "\n".join(lines))

	if u.max_ammo > 0:
		var lines := PackedStringArray()
		lines.append(u.weapon_name)
		var ammo_color := "#ff8a6a" if u.ammo <= u.max_ammo / 4 else "#e8eef5"
		lines.append("[color=%s]%d/%d raketten[/color] · bereik %d km · trefkans %d%%" % [
			ammo_color, u.ammo, u.max_ammo, int(u.weapon_range_km), int(round(u.pk * 100.0))])
		lines.append("%s tegelijk" % _count_text(u.channels, "doel", "doelen"))
		var reload := _reload_text(u)
		if reload != "":
			lines.append(reload)
		_section(out, "Bewapening", "\n".join(lines))

	_section(out, "Huidig doel", _task_text(u))
	return "\n".join(out)


func _reload_text(u: Unit) -> String:
	if u.ammo >= u.max_ammo:
		return ""
	if u.kind == Unit.Kind.FIGHTER:
		var base_name: String = u.home.display_name if is_instance_valid(u.home) else "de vliegbasis"
		if u.is_over_home():
			return "Herbewapent boven %s" % base_name
		return "Herbewapenen: stuur hem naar %s" % base_name
	if u.reload_game_s > 0.0:
		return "Herlaadt 1 raket per %d min speltijd" % int(u.reload_game_s / 60.0)
	return "Kan op zee niet herladen"


func _task_text(u: Unit) -> String:
	var lines := PackedStringArray()
	if u.max_ammo > 0:
		var engaged := u.engaged_targets()
		if not engaged.is_empty():
			var parts := PackedStringArray()
			for t in engaged:
				parts.append("%s (%d km)" % [t.short_name(), int(u.pos.distance_to(t.pos))])
			lines.append("[color=#ffd27a]Vuurt op %s[/color]" % ", ".join(parts))
		elif u.ammo <= 0:
			lines.append("Geen raketten meer")
		else:
			var ready := 0
			var taken := 0
			for t in Sim.units:
				if t.alive and t.team != u.team and u.can_engage(t) and Sim.quality(u.team, t) >= 3 \
						and u.pos.distance_to(t.pos) <= u.weapon_range_km:
					ready += 1
					if Sim.engaged.get(t, 0) > 0:
						taken += 1
			if ready == 0:
				lines.append("Geen vuurklaar doel binnen bereik")
			elif taken == ready:
				lines.append("%s binnen bereik, al onder vuur van anderen" % _count_text(ready, "vuurklaar doel", "vuurklare doelen"))
			else:
				lines.append("%s binnen bereik" % _count_text(ready, "vuurklaar doel", "vuurklare doelen"))
		if u.radar_range_km > 0.0 and not u.emitting:
			lines.append("Radar uit: schiet alleen op sporen die anderen delen")
	if u.movable:
		lines.append(_move_text(u))
	elif u.kind == Unit.Kind.BASE:
		lines.append("Kruisraketten mikken hierop")
	elif u.max_ammo <= 0 and u.radar_range_km > 0.0:
		lines.append("Waarschuwt vroeg; schiet zelf niet")
	return "\n".join(lines)


func _move_text(u: Unit) -> String:
	if u.destination == null:
		return "Ligt stil" if u.kind == Unit.Kind.SHIP else "Staat stil"
	var dest: Vector3 = u.destination
	var d := Geo.flat_distance(u.pos, dest)
	if u.loiter_radius_km > 0.0 and d <= u.loiter_radius_km + 2.0:
		return "Patrouilleert hier, in een cirkel van %d km" % int(u.loiter_radius_km)
	var game_s := d / maxf(u.speed_kmh, 1.0) * 3600.0
	return "Op weg: nog %d km, aankomst over ~%s" % [int(d), _real_time(game_s)]


# ------------------------------------------------------------------ vijandelijk contact

func _enemy_text(u: Unit, q: int) -> String:
	var out := PackedStringArray()
	if q >= 2:
		var status := PackedStringArray()
		status.append("%d km/u" % int(u.speed_kmh))
		status.append("hoogte " + u.alt_text())
		if u.kind == Unit.Kind.FIGHTER:
			status.append("%d %s" % [u.health, "toestel" if u.health == 1 else "toestellen"])
		_section(out, "Wat je ziet", " · ".join(status))
		if u.weapon_name != "":
			_section(out, "Bewapening", u.weapon_name)

	var seen_by := PackedStringArray()
	var in_range := PackedStringArray()
	for s in Sim.units:
		if not s.alive or s.team != Sim.BLUE:
			continue
		if u in s.tracks:
			seen_by.append("%s (%s)" % [s.display_name, QUALITY_NAMES.get(s.radar_quality, "?")])
		if s.max_ammo > 0 and s.ammo > 0 and s.can_engage(u) and s.pos.distance_to(u.pos) <= s.weapon_range_km:
			in_range.append(s.display_name)
	var sensor_lines := PackedStringArray()
	sensor_lines.append("Gezien door " + (", ".join(seen_by) if not seen_by.is_empty() else "niemand"))
	if q >= 3:
		sensor_lines.append("[color=#7dffa0]Vuurklaar spoor[/color]: wie binnen bereik is, kan schieten")
	elif q == 2:
		sensor_lines.append("Nog niet vuurklaar: een SAM, het fregat of jagers moeten hem met hun radar zien")
	_section(out, "Sensoren", "\n".join(sensor_lines))

	var task := PackedStringArray()
	var shooters := PackedStringArray()
	for m in Sim.units:
		if m.alive and m.kind == Unit.Kind.INTERCEPTOR and m.team == Sim.BLUE and (m as Missile).target == u:
			var sh: Unit = (m as Missile).shooter
			shooters.append(sh.display_name if is_instance_valid(sh) else "?")
	if not shooters.is_empty():
		task.append("[color=#ffd27a]Beschoten door %s[/color]" % ", ".join(shooters))
	if not in_range.is_empty() and q >= 3:
		task.append("Binnen bereik van " + ", ".join(in_range))
	elif q >= 3:
		task.append("Nog buiten bereik van je wapens")
	if not task.is_empty():
		_section(out, "Afweer", "\n".join(task))
	return "\n".join(out)


# ------------------------------------------------------------------ groep en tips

func _fill_group() -> void:
	var sel: Array = main.selection if main else []
	var key := ""
	for u in sel:
		key += "%d," % u.get_instance_id()
	key += "|%d" % (main.selected.get_instance_id() if main.selected else 0)
	if key == _group_key:
		return
	_group_key = key
	for c in _group.get_children():
		c.queue_free()
	var many := sel.size() > 1
	_group_title.visible = many
	_group.visible = many
	if not many:
		return
	_group_title.text = "SELECTIE: %d EENHEDEN" % sel.size()
	for u in sel:
		var b := Button.new()
		b.text = u.display_name
		b.toggle_mode = true
		b.button_pressed = u == main.selected
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		var unit: Unit = u
		b.pressed.connect(func(): main.set_primary(unit))
		_group.add_child(b)


func _hint_text(u: Unit, own: bool) -> String:
	if not own:
		return "Je ziet alleen wat je sensoren weten. Esc: selectie weg"
	var tips := PackedStringArray()
	if u.movable:
		tips.append("Rechterklik: " + ("varen" if u.kind == Unit.Kind.SHIP else "vliegen"))
	if u.radar_range_km > 0.0:
		tips.append("R: radar aan/uit")
	tips.append("F: volgen")
	tips.append("Shift: meer selecteren")
	return " · ".join(tips)


# ------------------------------------------------------------------ hulpjes

func _section(out: PackedStringArray, title: String, text: String) -> void:
	if text.strip_edges() == "":
		return
	out.append("[font_size=11][color=%s]%s[/color][/font_size]\n%s" % [HEAD_COLOR, title.to_upper(), text])


static func _count_text(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


static func _real_time(game_s: float) -> String:
	var real := int(ceil(maxf(game_s, 0.0) / Sim.time_factor))
	if real >= 60:
		return "%d min %d s" % [real / 60, real % 60]
	return "%d s" % real
