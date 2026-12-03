class_name UnitPanel
extends PanelContainer
## Infopaneel van de geselecteerde eenheid: hoe hij eruitziet, wat hij ziet, waarmee hij schiet,
## waar hij mee bezig is, en knoppen voor wat je ermee kunt: bouwen, landen, bewapening kiezen,
## koppels splitsen of samenvoegen en een doel kiezen.
## Bij een vijandelijk contact staat er alleen wat je sensoren weten.

const WIDTH := 372
const FIRE_NAMES := ["Vuren: vrij", "Vuren: terug", "Vuren: vast"]
const RADAR_NAMES := ["Radar: aan", "Radar: uit", "Radar: contact"]
const HEAD_COLOR := "#86aee0"
const DIM_COLOR := "#9aa7b4"
const WARN_HTML := "#ffb26a"
const QUALITY_NAMES := {1: "alleen contact", 2: "identificeert", 3: "vuurklaar"}

var main  ## Main-node, voor de selectie

var _title: Label
var _subtitle: Label
var _preview: UnitPreview
var _caption: Label
var _body: RichTextLabel
var _actions: VBoxContainer
var _action_sig := ""
var _action_buttons: Array[Button] = []
var _group_title: Label
var _group: HFlowContainer
var _hint: Label
var _core: Label                 ## kernregel bovenaan: aantal · hoogte · snelheid · brandstof
var _tab_bar: HBoxContainer      ## Sensoren | Bewapening | Vlucht
var _tab := 0                    ## welke tab open staat
var _last_id := 0                ## welke eenheid er vorige keer stond: bij een nieuwe basis opent Bouwen
var _scroll: ScrollContainer     ## alles onder de kop, zodat het paneel nooit buiten beeld loopt
var _content: VBoxContainer
var _bar: HFlowContainer         ## vaste actiebalk: wat je bijna altijd doet, met tooltip
var _timer := 0.0
var _group_key := ""
var _last_primary: Unit = null


func _ready() -> void:
	custom_minimum_size.x = WIDTH
	# Het paneel vult de hoogte die de HUD hem geeft en niet meer; wat niet past scrolt. Zo valt er
	# nooit meer iets onder het scherm weg.
	size_flags_vertical = Control.SIZE_FILL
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

	# Kop: het draaiende model naast de naam, zodat het tabvak de hoogte houdt.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	_preview = UnitPreview.new()
	_preview.custom_minimum_size = Vector2(84, 84)
	head.add_child(_preview)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(names)
	_title = _label(names, 19)
	_subtitle = _label(names, 12)
	_subtitle.modulate = Color(DIM_COLOR)
	# De kernregel staat altijd op dezelfde plek, wat er ook geselecteerd is.
	_core = _label(box, 13)
	_core.modulate = Color(0.86, 0.92, 1.0)
	_caption = _label(box, 11)
	_caption.modulate = Color(DIM_COLOR)

	# Tabs: elk onderwerp zijn eigen blad, met de knoppen die erbij horen.
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 4)
	box.add_child(_tab_bar)
	for i in 4:
		var b := Button.new()
		b.text = ["Sensoren", "Bewapening", "Vlucht", "Bouwen"][i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(_set_tab.bind(i))
		_tab_bar.add_child(b)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 5)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)

	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 13)
	_body.add_theme_font_size_override("bold_font_size", 13)
	_body.add_theme_constant_override("line_separation", 2)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 4)
	_content.add_child(_actions)

	_content.add_child(_body)

	_group_title = _label(_content, 11)
	_group_title.modulate = Color(HEAD_COLOR)
	_group = HFlowContainer.new()
	_group.add_theme_constant_override("h_separation", 4)
	_group.add_theme_constant_override("v_separation", 4)
	_content.add_child(_group)

	# Vaste actiebalk, altijd op dezelfde plek, met de uitleg als tooltip in plaats van als tekst.
	_bar = HFlowContainer.new()
	_bar.add_theme_constant_override("h_separation", 4)
	_bar.add_theme_constant_override("v_separation", 4)
	box.add_child(_bar)

	_hint = _label(box, 11)
	_hint.modulate = Color(DIM_COLOR)
	_hint.visible = false  # de uitleg staat in de help rechtsonder, niet meer als regel onder het paneel


func _label(parent: Control, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	var u: Unit = main.selected if main else null
	visible = u != null and is_instance_valid(u) and u.alive
	if not visible and main and main.hud:
		main.hud.set_context_help("")
	_fit_height()
	if not visible:
		_last_primary = null
		return
	_timer -= delta
	if u != _last_primary or _timer <= 0.0:
		_timer = 0.1
		_last_primary = u
		_refresh(u)


## Een andere tab kiezen: knoppen en tekst horen bij dat onderwerp.
## Het paneel groeit mee met de tekst tot het scherm vol is; daarna scrolt de inhoud. Zo valt er nooit
## iets onder het scherm weg, en is het paneel ook niet onnodig hoog.
func _fit_height() -> void:
	var room := 800.0
	if get_parent() is Control:
		room = maxf((get_parent() as Control).size.y, 260.0)
	var text_h := 0.0
	if _body != null:
		text_h = minf(float(_body.get_content_height()), 420.0)
	var want := 290.0 + text_h
	custom_minimum_size.y = clampf(want, 300.0, room - 6.0)


func _set_tab(i: int) -> void:
	if i < 0 or i >= _tab_bar.get_child_count():
		return
	if not (_tab_bar.get_child(i) as Button).visible:
		return  # deze tab hoort niet bij deze eenheid
	if _tab == i:
		return
	_tab = i
	_action_sig = ""  # knoppen opnieuw opbouwen
	var u: Unit = main.selected if main else null
	if u != null and is_instance_valid(u):
		_refresh(u)


## De kernregel bovenaan: aantal, hoogte, snelheid en brandstof in één regel.
func _core_line(u: Unit) -> String:
	var parts := PackedStringArray()
	if u.kind == Unit.Kind.FIGHTER:
		parts.append("%d/%d toestellen" % [u.health, u.max_health])
	elif u.max_health > 1:
		parts.append("staat %d/%d" % [u.health, u.max_health])
	if u.parked_at != null:
		parts.append("aan de grond" if u.is_aircraft() else "in de haven")
	else:
		if u.is_aircraft():
			parts.append("hoogte " + u.alt_text())
		if u.speed_kmh > 0.0:
			parts.append("%d km/u" % int(u.move_speed_kmh()))
	if u.max_fuel_s > 0.0:
		parts.append("brandstof %s" % _game_time(u.fuel_s))
	if u.below_own_horizon():
		parts.append("onder de horizon")  # staat ook in de tab Vlucht, maar dit wil je meteen zien
	elif u.max_ammo > 0 and u.kind != Unit.Kind.BASE:
		parts.append("%d/%d %s" % [u.ammo, u.max_ammo, u.ammo_noun])
	return " · ".join(parts)


## Welke knoppengroepen horen bij de open tab.
func _groups_for_tab(groups: Array, u: Unit) -> Array:
	var titles: Array = []
	match _tab:
		0:
			titles = ["Op de basis", "Bouwen", "Wachtrij"]
		3:
			titles = ["Lucht", "Zee", "Land", "Wachtrij"]
		1:
			titles = ["Bewapening", "Bewapening (kiezen kan op de grond)", "Doel kiezen (of rechterklik op een vijand)"]
		2:
			titles = ["Opdracht", "Vlucht", "Naverbrander aan/uit (B)", "Kruishoogte", "Kruissnelheid"]
	var out: Array = []
	for g in groups:
		if g["title"] in titles:
			out.append(g)
	return out


func _refresh(u: Unit) -> void:
	var q := Sim.quality(Sim.BLUE, u)
	var own := u.team == Sim.BLUE
	# Een basis selecteren betekent bijna altijd: bouwen. Dus opent die tab meteen.
	if u.get_instance_id() != _last_id:
		_last_id = u.get_instance_id()
		if own and u.kind == Unit.Kind.BASE:
			_tab = 3
	_fill_header(u, q, own)
	_core.text = _core_line(u)
	_tab_bar.visible = true
	var names := ["Sensoren", "Bewapening", "Vlucht", "Bouwen"]
	var shown := [true, true, true, false]
	if u.kind == Unit.Kind.TANK or u.kind == Unit.Kind.BOAT:
		names = ["Status", "Bewapening", "Beweging", ""]
	if not own:
		names = ["Contact", "Wapens", "Beweging", ""]
		shown = [true, false, false, false]
	elif u.kind == Unit.Kind.BASE:
		names = ["Basis", "Lucht", "Zee", "Bouwen"]
		shown = [true, false, false, true]
	for i in 4:
		var b := _tab_bar.get_child(i) as Button
		b.text = names[i]
		b.visible = shown[i]
	for i in 4:
		if shown[i] and not shown[mini(_tab, 3)]:
			_tab = i
			break
	for i in 4:
		var b := _tab_bar.get_child(i) as Button
		b.button_pressed = i == _tab
		b.modulate = Color(1, 1, 1) if i == _tab else Color(0.72, 0.78, 0.85)
	var groups: Array = _own_actions(u) if own else []
	if not own:
		_body.text = _enemy_text(u, q) if _tab == 0 else ""
	elif u.kind == Unit.Kind.BASE:
		if _tab == 0:
			_body.text = _base_text(u)
		elif _tab == 3:
			_body.text = _base_build_text(u)
		else:
			_body.text = ""
	else:
		match _tab:
			0:
				_body.text = _sensors_text(u)
			1:
				_body.text = _weapons_text(u)
			_:
				_body.text = _flight_text(u)
	_fill_actions(_groups_for_tab(groups, u) if own else [])
	_fill_group()
	_fill_bar(u, own)
	_hint.text = _hint_text(u, own)
	if main and main.hud:
		main.hud.set_context_help(_hint_text(u, own))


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
			return "Ware lengte %s per toestel" % length
		Unit.Kind.BASE:
			if u.model_note != "":
				return "Ware grootte: %s van %s" % [u.model_note, length]
			return "Ware grootte: start- en landingsbaan van %s" % length
		Unit.Kind.TANK:
			return "Ware lengte %s (romp); met het kanon erbij 9,7 m" % length
		Unit.Kind.BOAT:
			return "Ware lengte %s" % length
	return "Ware lengte %s" % length


static func _length_text(km: float) -> String:
	if km >= 1.0:
		return ("%.1f km" % km).replace(".", ",")
	var m := km * 1000.0
	if m < 100.0 and absf(m - round(m)) > 0.05:
		return ("%.1f m" % m).replace(".", ",")   # 7,7 m in plaats van 8 m
	return "%d m" % int(round(m))


# ------------------------------------------------------------------ eigen eenheid

func _own_text(u: Unit) -> String:
	var out := PackedStringArray()

	var status := PackedStringArray()
	if u.parked_at != null and is_instance_valid(u.parked_at):
		status.append(("Op de grond op " if u.is_aircraft() else "Ligt in ") + u.parked_at.display_name)
	else:
		if u.speed_kmh > 0.0:
			status.append("%d km/u" % int(u.move_speed_kmh()))
		if u.is_aircraft():
			status.append("hoogte " + u.alt_text())
	if u.kind == Unit.Kind.FIGHTER:
		status.append("%d van %d toestellen" % [u.health, u.max_health])
	elif u.max_health > 1:
		status.append("staat %d/%d" % [u.health, u.max_health])
	# Brandstof staat in de kernregel bovenaan; hier alleen nog of het krap wordt.
	if u.max_fuel_s > 0.0 and u.return_to != null and u._resume_point != null:
		status.append("[color=%s]brandstof krap: terug naar de basis[/color]" % WARN_HTML)
	if u.ground != 0:
		# Land- en zee-eenheden: waar hij mag komen, en waarom dat zo is.
		status.append("blijft op %s" % ("land" if u.ground == 1 else "water"))
	if not status.is_empty():
		_section(out, "Status", " · ".join(status))

	if u.radar_range_km > 0.0:
		var cov := u.coverage_km()
		var state := "[color=#7dffa0]AAN[/color]" if u.emitting else "[color=#ff8a6a]UIT[/color]"
		var lines := PackedStringArray()
		var seen := " · ziet %s" % _count_text(u.tracks.size(), "contact", "contacten") if u.emitting else ""
		lines.append("Radar %s · %d km · %s%s" % [state, int(u.radar_range_km), QUALITY_NAMES.get(u.radar_quality, "?"), seen])
		if u.parked_at != null and u.is_aircraft():
			lines.append("Op de grond staat de radar uit")
		elif u.emitting:
			lines.append("Vliegtuigen tot %d km, laagvliegers tot %d km" % [int(cov.x), int(cov.y)])
		else:
			lines.append("Onzichtbaar voor antiradarraketten en vijandelijke jagers, maar blind")
		_section(out, "Sensoren", "\n".join(lines))

	if u.kind == Unit.Kind.FIGHTER and u.max_fuel_s > 0.0:
		var fuel := PackedStringArray()
		if u.afterburner:
			fuel.append("[color=#ffd27a]AAN[/color] · %d km/u · nog %d min brandstof" % [
				int(u.move_speed_kmh()), int(u.afterburner_seconds_left() / 60.0)])
		else:
			fuel.append("UIT · %d km/u · nog %d min brandstof" % [int(u.move_speed_kmh()), int(u.fuel_s / 60.0)])
		fuel.append("Aanzetten kost vier keer zoveel brandstof en vijandelijke radars zien je %d%% verder" % int(round((UnitFactory.AFTERBURNER_DETECT - 1.0) * 100.0)))
		_section(out, "Naverbrander", "\n".join(fuel))

	if u.max_ammo > 0:
		var lines := PackedStringArray()
		if u.loadout != "":
			var l: Dictionary = UnitFactory.LOADOUTS[u.loadout]
			lines.append("%s: %s" % [l["naam"], l["uitleg"]])
		else:
			lines.append(u.weapon_name)
		var ammo_color := "#ff8a6a" if u.ammo <= u.max_ammo / 4 else "#e8eef5"
		lines.append("[color=%s]%d/%d %s[/color] · bereik %d km · trefkans %d%% · %s tegelijk" % [
			ammo_color, u.ammo, u.max_ammo, u.ammo_noun, int(u.weapon_range_km), int(round(u.pk * 100.0)),
			_count_text(u.channels, "doel", "doelen")])
		var reload := _reload_text(u)
		if reload != "":
			lines.append(reload)
		_section(out, "Bewapening", "\n".join(lines))

	if u.rwr_range_km > 0.0:
		_section(out, "Radarwaarschuwing", _rwr_text(u))

	_section(out, "Huidig doel", _task_text(u))
	return "\n".join(out)


## De vaste actiebalk: de drie dingen die je bijna altijd doet, met uitleg als tooltip.
func _fill_bar(u: Unit, own: bool) -> void:
	for c in _bar.get_children():
		c.queue_free()
	if not own or u.kind == Unit.Kind.BASE:
		return
	# Staande orders: één knop per soort, die door de standen heen fietst (geldt voor de hele selectie).
	_bar_button(FIRE_NAMES[u.fire_mode],
		"Vuren: vrij schiet op alles wat in bereik komt, terug alleen als hij beschoten wordt, vast niet. Klik voor de volgende stand.",
		func(): main.set_fire_mode((u.fire_mode + 1) % 3))
	if u.radar_range_km > 0.0:
		_bar_button(RADAR_NAMES[u.radar_mode],
			"Radar: aan ziet veel maar verraadt hem, uit is blind maar onzichtbaar, contact zendt alleen als er vliegtuigen in de buurt zijn. Klik voor de volgende stand.",
			func(): main.set_radar_mode((u.radar_mode + 1) % 3))
	if u.kind == Unit.Kind.FIGHTER:
		_bar_button("Naverbrander (B)", "Sneller, maar vier keer zoveel brandstof en vijandelijke radars zien je verder.",
			func(): _toggle_ab(u))
	if u.movable and u.parked_at == null and u.return_to == null:
		var b := u.nearest_base()
		if b != null:
			_bar_button("Landen" if u.is_aircraft() else "Naar de haven",
				"Terug naar %s om te tanken en te herladen." % b.display_name,
				func(): u.order_return(b))


func _toggle_ab(u: Unit) -> void:
	if u.afterburner or u.can_afterburner():
		u.afterburner = not u.afterburner


func _bar_button(text: String, tip: String, call: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.tooltip_text = tip
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 12)
	btn.pressed.connect(call)
	_bar.add_child(btn)


## Tab Sensoren: status, radar en de radarwaarschuwing.
func _sensors_text(u: Unit) -> String:
	var out := PackedStringArray()
	var status := PackedStringArray()
	if u.ground != 0:
		# Land- en zee-eenheden: één regel met staat, snelheid en positie, en daarna de opdracht.
		_section(out, "Status", u.status_text())
		_section(out, "Opdracht", _move_text(u))
		if u.max_ammo > 0:
			_section(out, "Wapen", "%s · bereik %d km · %d/%d %s" % [
				u.weapon_name, int(u.weapon_range_km), u.ammo, u.max_ammo, u.ammo_noun])
		return "\n".join(out)
	if u.parked_at != null and is_instance_valid(u.parked_at):
		status.append(("Op de grond op " if u.is_aircraft() else "Ligt in ") + u.parked_at.display_name)
	# Brandstof staat in de kernregel bovenaan; hier alleen nog of het krap wordt.
	if u.max_fuel_s > 0.0 and u.return_to != null and u._resume_point != null:
		status.append("[color=%s]brandstof krap: terug naar de basis[/color]" % WARN_HTML)
	if u.ground != 0:
		# Land- en zee-eenheden: waar hij mag komen, en waarom dat zo is.
		status.append("blijft op %s" % ("land" if u.ground == 1 else "water"))
	if not status.is_empty():
		_section(out, "Status", " · ".join(status))
	if u.radar_range_km > 0.0:
		var cov := u.coverage_km()
		var state := "[color=#7dffa0]AAN[/color]" if u.emitting else "[color=#ff8a6a]UIT[/color]"
		var lines := PackedStringArray()
		var seen := " · ziet %s" % _count_text(u.tracks.size(), "contact", "contacten") if u.emitting else ""
		lines.append("Radar %s · %d km · %s%s" % [state, int(u.radar_range_km), QUALITY_NAMES.get(u.radar_quality, "?"), seen])
		if u.parked_at != null and u.is_aircraft():
			lines.append("Op de grond staat de radar uit")
		elif u.emitting:
			lines.append("Vliegtuigen tot %d km, laagvliegers tot %d km" % [int(cov.x), int(cov.y)])
			if u.radar_arc_deg < 179.5:
				lines.append("Kegel van %d° naar voren: het doel moet voor de neus hangen" % int(u.radar_arc_deg * 2.0))
		else:
			lines.append("Onzichtbaar voor antiradarraketten en vijandelijke jagers, maar blind")
		_section(out, "Radar", "\n".join(lines))
	if u.rwr_range_km > 0.0:
		_section(out, "Radarwaarschuwing", _rwr_text(u))
	return "\n".join(out)


## Tab Bewapening: waarmee hij schiet en waarop.
func _weapons_text(u: Unit) -> String:
	var out := PackedStringArray()
	if u.max_ammo > 0:
		var lines := PackedStringArray()
		if u.loadout != "":
			var l: Dictionary = UnitFactory.LOADOUTS[u.loadout]
			lines.append("%s: %s" % [l["naam"], l["uitleg"]])
		else:
			lines.append(u.weapon_name)
		var ammo_color := "#ff8a6a" if u.ammo <= u.max_ammo / 4 else "#e8eef5"
		lines.append("[color=%s]%d/%d %s[/color] · bereik %d km · trefkans %d%% · %s tegelijk" % [
			ammo_color, u.ammo, u.max_ammo, u.ammo_noun, int(u.weapon_range_km), int(round(u.pk * 100.0)),
			_count_text(u.channels, "doel", "doelen")])
		var reload := _reload_text(u)
		if reload != "":
			lines.append(reload)
		_section(out, "Wapens", "\n".join(lines))
	_section(out, "Huidig doel", _task_text(u))
	return "\n".join(out)


## Tab Vlucht: brandstof, naverbrander en waar hij heen gaat.
func _flight_text(u: Unit) -> String:
	var out := PackedStringArray()
	if u.kind == Unit.Kind.FIGHTER and u.max_fuel_s > 0.0:
		var fuel := PackedStringArray()
		if u.afterburner:
			fuel.append("[color=#ffd27a]Naverbrander AAN[/color] · %d km/u · nog %d min brandstof" % [
				int(u.move_speed_kmh()), int(u.afterburner_seconds_left() / 60.0)])
		else:
			fuel.append("Naverbrander uit · %d km/u · nog %d min brandstof" % [
				int(u.move_speed_kmh()), int(u.fuel_s / 60.0)])
		fuel.append("Aanzetten kost vier keer zoveel brandstof en vijandelijke radars zien je %d%% verder" % int(round((UnitFactory.AFTERBURNER_DETECT - 1.0) * 100.0)))
		_section(out, "Brandstof", "\n".join(fuel))
	if u.is_aircraft() and u.radar_range_km > 0.0:
		var h := PackedStringArray()
		h.append("Op %s hoogte ziet je radar een laag doel tot %d km" % [u.alt_text(), int(u.own_horizon_km())])
		if u.below_own_horizon():
			h.append("[color=%s]Onder je eigen horizon: je ziet minder ver dan je radar kan, en de vijand ziet jou later[/color]" % WARN_HTML)
		else:
			h.append("De horizon is geen beperking op deze hoogte; lager vliegen maakt je wel kleiner voor de vijand")
		_section(out, "Horizon", "\n".join(h))
	if u.movable:
		_section(out, "Beweging", _move_text(u))
	elif u.max_ammo <= 0 and u.radar_range_km > 0.0:
		_section(out, "Rol", "Waarschuwt vroeg; schiet zelf niet")
	return "\n".join(out)


## Wat de radarwaarschuwing van dit toestel hoort: richting en soort, geen positie.
func _rwr_text(u: Unit) -> String:
	if u.rwr_alerts.is_empty():
		return "Stil: geen vijandelijke radar binnen %d km" % int(u.rwr_range_km)
	var lines := PackedStringArray()
	lines.append("%s binnen %d km, rondom" % [_count_text(u.rwr_alerts.size(), "melding", "meldingen"), int(u.rwr_range_km)])
	var shown := 0
	for a in u.rwr_alerts:
		if shown >= 4:
			break
		shown += 1
		var strength := int(a["strength"])
		var verb := "zoekt"
		var color := "#e8eef5"
		if strength >= 4:
			verb = "raket onderweg"
			color = "#ff5a4a"
		elif strength == 3:
			verb = "LOCK"
			color = "#ff9a6a"
		lines.append("[color=%s]%03d° · %s · %s[/color]" % [color, int(a["bearing_deg"]), String(a["kind_name"]), verb])
	return "\n".join(lines)


func _reload_text(u: Unit) -> String:
	if u.ammo >= u.max_ammo:
		return ""
	var rate := u.reload_rate_s()
	if rate > 0.0:
		var left := (u.max_ammo - u.ammo) * rate
		return "Herlaadt: vol over %s (%s)" % [_game_time(left), _real_time(left)]
	if u.is_aircraft():
		return "Herladen kan alleen op de grond: laat hem landen"
	if u.kind == Unit.Kind.SHIP:
		return "Herladen kan alleen in de haven"
	return ""


func _task_text(u: Unit) -> String:
	var lines := PackedStringArray()
	var pt = u.priority_target  # ongetypeerd: kan al opgeruimd zijn
	if pt != null and is_instance_valid(pt) and pt.alive:
		var d := int(u.pos.distance_to(pt.pos))
		var why := ""
		if Sim.quality(u.team, pt) < 3:
			why = ", nog niet vuurklaar"
		elif d > u.weapon_range_km:
			why = ", nog buiten bereik"
		var what := "jaagt op" if u.chase else "eerst op"
		lines.append("[color=%s]Opgegeven doel: %s %s (%d km%s)[/color]" % [WARN_HTML, what, pt.seen_name(Sim.BLUE), d, why])
	if u.max_ammo > 0 and not (u.parked_at != null and u.is_aircraft()):
		var engaged := u.engaged_targets()
		if not engaged.is_empty():
			var parts := PackedStringArray()
			for t in engaged:
				parts.append("%s (%d km)" % [t.seen_name(Sim.BLUE), int(u.pos.distance_to(t.pos))])
			lines.append("[color=#ffd27a]Vuurt op %s[/color]" % ", ".join(parts))
		elif u.ammo <= 0:
			lines.append("Geen raketten meer")
		else:
			var ready := u.targets_in_range()
			var taken := 0
			for t in ready:
				if Sim.engaged.get(t, 0) > 0:
					taken += 1
			if ready.is_empty():
				lines.append("Geen vuurklaar doel binnen bereik")
			elif taken == ready.size():
				lines.append("%s binnen bereik, al onder vuur van anderen" % _count_text(ready.size(), "vuurklaar doel", "vuurklare doelen"))
			else:
				lines.append("%s binnen bereik" % _count_text(ready.size(), "vuurklaar doel", "vuurklare doelen"))
		if u.radar_range_km > 0.0 and not u.emitting:
			lines.append("Radar uit: schiet alleen op sporen die anderen delen")
	if u.movable:
		lines.append(_move_text(u))
	elif u.max_ammo <= 0 and u.radar_range_km > 0.0:
		lines.append("Waarschuwt vroeg; schiet zelf niet")
	return "\n".join(lines)


func _move_text(u: Unit) -> String:
	if u.parked_at != null:
		if u._resume_point != null:
			return "Tankt en laadt, en gaat daarna zelf terug naar zijn patrouille"
		if u.max_fuel_s > 0.0 and u.fuel_s < u.max_fuel_s:
			return "Tankt (%d%%) en wacht op een opdracht" % int(100.0 * u.fuel_s / u.max_fuel_s)
		return "Wacht op een opdracht"
	if u.return_to != null and is_instance_valid(u.return_to):
		var left := u.seconds_to(u.return_to.pos)
		var verb := "landen op" if u.is_aircraft() else "aanmeren in"
		var why := " (brandstof)" if u._resume_point != null else ""
		return "Op weg om te %s %s%s: aankomst over ~%s" % [verb, u.return_to.display_name, why, _real_time(left)]
	if u.destination == null:
		return "Ligt stil" if (u.kind == Unit.Kind.SHIP or u.kind == Unit.Kind.BOAT) else "Staat stil"
	var dest: Vector3 = u.destination
	var d := Geo.flat_distance(u.pos, dest)
	if u.loiter_radius_km > 0.0 and d <= u.loiter_radius_km + 2.0:
		return "Patrouilleert hier, in een cirkel van %d km" % int(u.loiter_radius_km)
	return "Op weg: nog %d km, aankomst over ~%s" % [int(d), _real_time(u.seconds_to(dest))]


# ------------------------------------------------------------------ basis

## Tab Bouwen: het budget en wat er in de wachtrij staat, met per regel hoe lang het nog duurt.
func _base_build_text(b: Unit) -> String:
	var out := PackedStringArray()
	_section(out, "Budget", "%d mln · eenheden kosten eenmalig, de bouw duurt spel- en echte tijd" % int(Sim.budget[b.team]))
	if b.build_queue.is_empty():
		_section(out, "Wachtrij", "Leeg: kies hierboven wat er gebouwd moet worden")
	else:
		var lines := PackedStringArray()
		for i in b.build_queue.size():
			var item: Dictionary = b.build_queue[i]
			var naam: String = Production.CATALOG[item["id"]]["naam"]
			if i == 0:
				lines.append("Bouwt nu %s: klaar over %s (%s)" % [naam, _game_time(item["left_s"]), _real_time(item["left_s"])])
			else:
				lines.append("%d. %s" % [i + 1, naam])
		_section(out, "Wachtrij", "\n".join(lines))
	return "\n".join(out)


func _base_text(b: Unit) -> String:
	var out := PackedStringArray()
	var status := PackedStringArray()
	status.append("staat %d/%d" % [b.health, b.max_health])
	var income := b.income_per_hour * float(b.health) / b.max_health
	var damaged := " (minder door schade)" if b.health < b.max_health else ""
	status.append("levert %d mln per uur speltijd%s" % [int(income), damaged])
	_section(out, "Status", " · ".join(status))

	var can := PackedStringArray()
	if b.can_land:
		can.append("vliegtuigen landen, tanken en herladen")
	if b.can_dock:
		can.append("schepen meren aan en herladen")
	can.append("kruisraketten mikken hierop")
	var txt := ", ".join(can)
	_section(out, "Wat hier kan", txt.substr(0, 1).to_upper() + txt.substr(1))

	var lines := PackedStringArray()
	lines.append("Budget %d mln" % int(Sim.budget[b.team]))
	for i in b.build_queue.size():
		var item: Dictionary = b.build_queue[i]
		var naam: String = Production.CATALOG[item["id"]]["naam"]
		if i == 0:
			lines.append("Bouwt %s: klaar over %s (%s)" % [naam, _game_time(item["left_s"]), _real_time(item["left_s"])])
		else:
			lines.append("Daarna: %s" % naam)
	_section(out, "Productie", "\n".join(lines))
	return "\n".join(out)


# ------------------------------------------------------------------ knoppen

## De knoppen voor een eigen eenheid, in secties: [{ title, buttons: [{ key, text, tip, disabled, pressed, call }] }].
func _own_actions(u: Unit) -> Array:
	if u.kind == Unit.Kind.BASE:
		return _base_actions(u)
	var out: Array = []

	var move: Array = []
	if u.movable:
		if u.parked_at != null:
			var b := u.parked_at
			if u.is_aircraft():
				move.append({"key": "up", "text": "Opstijgen", "tip": "Opstijgen en boven de basis patrouilleren",
					"call": func(): u.order_move(b.pos)})
			else:
				move.append({"key": "out", "text": "Uitvaren", "tip": "De haven uit, naar open zee",
					"call": func(): u.order_move(Land.find_spot(b.pos, false, 8.0, 40.0))})
		elif u.return_to == null:
			var b := u.nearest_base()
			if b != null:
				move.append({"key": "home%d" % b.get_instance_id(),
					"text": ("Landen op " if u.is_aircraft() else "Naar ") + Production.city(b),
					"tip": "Naar %s om te tanken en te herladen" % b.display_name,
					"call": func(): u.order_return(b)})
	if not move.is_empty():
		out.append({"title": "Opdracht", "buttons": move})

	if u.kind == Unit.Kind.FIGHTER:
		var lo: Array = []
		for id in UnitFactory.LOADOUTS:
			var l: Dictionary = UnitFactory.LOADOUTS[id]
			var problem := Flights.loadout_problem(u, id)
			var current: bool = u.loadout == id
			var loadout_id: String = id
			lo.append({"key": "lo" + id, "text": l["naam"], "pressed": current,
				"disabled": problem != "" and not current,
				"tip": l["uitleg"] + ("" if problem == "" or current else " (%s)" % problem),
				"call": func(): Flights.change_loadout(u, loadout_id)})
		out.append({"title": "Bewapening" if u.parked_at != null else "Bewapening (kiezen kan op de grond)", "buttons": lo})

		var fl: Array = []
		var sp := Flights.split_problem(u)
		fl.append({"key": "split", "text": "Splitsen", "disabled": sp != "",
			"tip": sp if sp != "" else "In twee vluchten verdelen",
			"call": _split_and_select.bind(u)})
		var sel: Array = main.selection.duplicate() if main else []
		if sel.size() > 1:
			var mp := Flights.merge_problem(sel)
			fl.append({"key": "merge", "text": "Samenvoegen", "disabled": mp != "",
				"tip": mp if mp != "" else "De geselecteerde jagers worden één vlucht",
				"call": func(): Flights.merge(sel, u)})
		out.append({"title": "Vlucht", "buttons": fl})

	if u.kind == Unit.Kind.FIGHTER:
		var ab: Array = []
		var can := u.can_afterburner()
		var problem := ""
		if u.max_fuel_s <= 0.0:
			problem = "Dit toestel heeft geen brandstof aan boord"
		elif not can and not u.afterburner:
			problem = "Brandstof te krap: onder %d min speltijd gaat hij niet aan" % int(UnitFactory.AFTERBURNER_MIN_FUEL_S / 60.0)
		# Kruishoogte en kruissnelheid in vaste stappen: laag vliegen houdt je onder de radarhorizon van
		# de vijand, maar knijpt je eigen radar af; sneller vliegen kost meer brandstof.
		if u.is_aircraft() and u.max_fuel_s > 0.0:
			var alt: Array = []
			var cur := u.alt_step_index()
			for i in UnitFactory.ALT_STEPS.size():
				var km: float = UnitFactory.ALT_STEPS[i]
				alt.append({"key": "alt%d" % i, "text": ("%.1f" % km).replace(".", ",") + " km",
					"pressed": i == cur,
					"tip": "Kruishoogte %.1f km: je radar ziet een laag doel dan tot %d km" % [km, int(Geo.radar_horizon_km(u.antenna_m + km * 1000.0, Unit.LOW_TARGET_M))],
					"call": func(): u.set_alt_km(km)})
			out.append({"title": "Kruishoogte", "buttons": alt})
			var spd: Array = []
			for i in UnitFactory.SPEED_STEPS.size():
				var f: float = UnitFactory.SPEED_STEPS[i]
				spd.append({"key": "spd%d" % i, "text": "%d km/u" % int(round(u.speed_kmh * f / 10.0) * 10.0),
					"pressed": i == u.speed_idx,
					"tip": "Rustig/hard: sneller is eerder bij het doel, maar kost meer brandstof" if f > 1.0 else "Zuiniger, maar je komt later",
					"call": func(): u.set_speed_step(i)})
			out.append({"title": "Kruissnelheid", "buttons": spd})
		ab.append({"key": "ab", "text": "Naverbrander", "pressed": u.afterburner,
			"disabled": not can and not u.afterburner,
			"tip": problem if problem != "" else
				"Sneller en wendbaarder, maar vier keer zoveel brandstof en vijandelijke radars zien je verder",
			"call": func(): u.afterburner = not u.afterburner})
		out.append({"title": "Naverbrander aan/uit (B)", "buttons": ab})

	if u.max_ammo > 0:
		var tg: Array = []
		if u.priority_target != null and is_instance_valid(u.priority_target) and u.priority_target.alive:
			tg.append({"key": "clear", "text": "Doel loslaten", "tip": "Weer zelf doelen kiezen",
				"call": func(): u.clear_target()})
		var n := 0
		for t in u.targets_in_range():
			if n >= 4:
				break
			if t == u.priority_target:
				continue
			var target: Unit = t
			tg.append({"key": "t%d" % t.get_instance_id(), "text": t.seen_name(Sim.BLUE),
				"tip": "Hier eerst op schieten (%d km)" % int(u.pos.distance_to(t.pos)),
				"call": func(): u.order_attack(target)})
			n += 1
		if not tg.is_empty():
			out.append({"title": "Doel kiezen (of rechterklik op een vijand)", "buttons": tg})
	return out


func _base_actions(b: Unit) -> Array:
	var out: Array = []
	# Drie rijen: lucht, zee en land. Wat er (nog) niet is, staat er als uitgegrijsde regel bij.
	for cat in [["lucht", "Lucht"], ["zee", "Zee"], ["land", "Land"]]:
		var row: Array = []
		for id in b.build_options:
			var c: Dictionary = Production.CATALOG[id]
			if String(c.get("cat", "")) != cat[0]:
				continue
			var problem := Production.problem(b, id)
			var item_id: String = id
			row.append({"key": "b" + id, "text": "%s · %d mln" % [c["naam"], int(c["kosten"])],
				"disabled": problem != "",
				"tip": "Bouwtijd %s (%s)%s" % [_game_time(c["tijd_s"]), _real_time(c["tijd_s"]),
					"" if problem == "" else ": " + problem],
				"call": func(): Production.queue(b, item_id)})
		if row.is_empty():
			row.append({"key": "none" + String(cat[0]), "text": "nog niets te bouwen", "disabled": true,
				"tip": "Deze categorie komt met de nieuwe eenheden", "call": func(): pass})
		out.append({"title": String(cat[1]), "buttons": row})

	if not b.build_queue.is_empty():
		var q: Array = []
		for i in b.build_queue.size():
			var item: Dictionary = b.build_queue[i]
			var c: Dictionary = Production.CATALOG[item["id"]]
			q.append({"key": "q%d%s" % [i, item["id"]], "text": "Annuleer: %s" % c["naam"],
				"tip": "Je krijgt %d mln terug" % int(c["kosten"]),
				"call": func(): Production.cancel(b, b.build_queue.find(item))})
		out.append({"title": "Wachtrij", "buttons": q})

	var parked := b.parked_units()
	if not parked.is_empty():
		var p: Array = []
		for u in parked:
			var unit: Unit = u
			p.append({"key": "p%d" % u.get_instance_id(), "text": u.display_name, "tip": "Selecteren",
				"call": func(): main.select_units([unit])})
		if parked.size() > 1:
			p.append({"key": "pall", "text": "Allemaal", "tip": "Alles op deze basis selecteren",
				"call": func(): main.select_units(parked)})
		out.append({"title": "Op de basis (klik om te selecteren)", "buttons": p})
	return out


## Bouwt de knoppen alleen opnieuw als er iets wezenlijks verandert; anders alleen de teksten.
## Zo gaat een klik nooit verloren doordat de knop net vervangen werd.
func _fill_actions(sections: Array) -> void:
	var sig := ""
	for sec in sections:
		sig += "#" + sec["title"]
		for b in sec["buttons"]:
			sig += "|%s:%s:%s" % [b["key"], b.get("disabled", false), b.get("pressed", false)]
	_actions.visible = not sections.is_empty()
	if sig == _action_sig:
		var i := 0
		for sec in sections:
			for b in sec["buttons"]:
				if i < _action_buttons.size():
					_action_buttons[i].text = b["text"]
					_action_buttons[i].tooltip_text = b.get("tip", "")
				i += 1
		return
	_action_sig = sig
	_action_buttons.clear()
	for c in _actions.get_children():
		c.queue_free()
	for sec in sections:
		var head := _label(_actions, 11)
		head.text = sec["title"].to_upper()
		head.modulate = Color(HEAD_COLOR)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 4)
		row.add_theme_constant_override("v_separation", 4)
		_actions.add_child(row)
		for b in sec["buttons"]:
			var btn := Button.new()
			btn.text = b["text"]
			btn.tooltip_text = b.get("tip", "")
			btn.disabled = b.get("disabled", false)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 12)
			if b.get("pressed", false):
				btn.toggle_mode = true
				btn.button_pressed = true
			btn.pressed.connect(_on_action.bind(b["call"]))
			row.add_child(btn)
			_action_buttons.append(btn)


func _on_action(action: Callable) -> void:
	action.call()
	_timer = 0.0  # meteen bijwerken


func _split_and_select(u: Unit) -> void:
	var other := Flights.split(u)
	if other != null:
		main.select_units([u, other], u)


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
	var aimed := PackedStringArray()
	for s in Sim.units:
		if not s.alive or s.team != Sim.BLUE:
			continue
		if u in s.tracks:
			seen_by.append("%s (%s)" % [s.display_name, QUALITY_NAMES.get(s.radar_quality, "?")])
		if s.max_ammo > 0 and s.ammo > 0 and s.can_engage(u) and s.pos.distance_to(u.pos) <= s.weapon_range_km:
			in_range.append(s.display_name)
		if s.priority_target == u:
			aimed.append(s.display_name)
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
	if not aimed.is_empty():
		task.append("[color=%s]Opgegeven doel van %s[/color]" % [WARN_HTML, ", ".join(aimed)])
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
		return "Je ziet alleen wat je sensoren weten. Rechterklik met eigen eenheden op dit contact: doel. Esc: selectie weg"
	if u.kind == Unit.Kind.BASE:
		return ""  # de vaste help rechtsonder zegt dit al; twee keer is één te veel
	var tips := PackedStringArray()
	if u.movable:
		tips.append("Rechterklik: erheen, op een vijand: doel")
	if u.radar_range_km > 0.0:
		tips.append("R: radar")
	tips.append("F: volgen")
	return " · ".join(tips)


# ------------------------------------------------------------------ hulpjes

func _section(out: PackedStringArray, title: String, text: String) -> void:
	if text.strip_edges() == "":
		return
	out.append("[font_size=11][color=%s]%s[/color][/font_size]\n%s" % [HEAD_COLOR, title.to_upper(), text])


static func _count_text(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


## Speltijd als "1 u 45 min" of "12 min".
static func _game_time(game_s: float) -> String:
	var m := int(ceil(maxf(game_s, 0.0) / 60.0))
	if m >= 60:
		return "%d u %02d min" % [m / 60, m % 60]
	return "%d min" % m


## Echte tijd bij de huidige tijdsfactor, als "1 min 5 s" of "40 s".
static func _real_time(game_s: float) -> String:
	var real := int(ceil(maxf(game_s, 0.0) / Sim.time_factor))
	if real >= 60:
		return "%d min %d s echt" % [real / 60, real % 60]
	return "%d s echt" % real
