class_name Flights
extends RefCounted
## Koppels wijzigen: een vlucht splitsen of vluchten samenvoegen, tot vier toestellen.
## Raketten gaan mee met hun toestel; brandstof is per vlucht, dus samengevoegd telt de laagste.

const JOIN_KM := 20.0   ## in de lucht moeten ze zo dicht bij elkaar zijn om samen te voegen


static func split_problem(u: Unit) -> String:
	if u.kind != Unit.Kind.FIGHTER or u.team != Sim.BLUE:
		return "alleen jagers"
	if u.health < 2:
		return "één toestel valt niet te splitsen"
	return ""


## Splitst een vlucht in tweeën. De nieuwe vlucht krijgt een eigen naam en staat of vliegt naast de oude.
static func split(u: Unit) -> Unit:
	if split_problem(u) != "":
		return null
	var n := u.health
	var give := n / 2
	var keep := n - give
	var home: Unit = u.home if is_instance_valid(u.home) else null
	var other := UnitFactory.fighters(Production.next_number("Koppel"), u.pos, home, give, u.loadout)
	var other_ammo := int(round(u.ammo * float(give) / n))
	u.health = keep
	u.max_health = keep
	u.ammo -= other_ammo
	UnitFactory.refresh_flight(u)
	other.ammo = mini(other_ammo, other.max_ammo)
	other.fuel_s = u.fuel_s
	other.emitting = u.emitting
	other._was_emitting = u._was_emitting
	Sim.add_unit(other)
	if u.parked_at != null:
		other.park_at(u.parked_at, true)
	else:
		other.pos = u.pos + Vector3(1.5, 0.0, 1.5)
		other.prev_pos = other.pos
		other.destination = u.destination if u.destination != null else u.pos
	Sim.say("%s splitst: %s gaat verder met %d %s" % [
		u.display_name, other.display_name, give, "toestel" if give == 1 else "toestellen"])
	return other


## Waarom deze vluchten niet samen kunnen, of "" als het kan.
static func merge_problem(units: Array) -> String:
	var flights: Array[Unit] = []
	for u in units:
		if is_instance_valid(u) and u.alive and u.kind == Unit.Kind.FIGHTER and u.team == Sim.BLUE:
			flights.append(u)
	if flights.size() < 2:
		return "selecteer twee of meer vluchten jagers"
	if flights.size() != units.size():
		return "alleen jagers kunnen samen"
	var total := 0
	for u in flights:
		total += u.health
	if total > Unit.MAX_JETS:
		return "samen %d toestellen; het maximum is %d" % [total, Unit.MAX_JETS]
	var lead := flights[0]
	for u in flights:
		if u.loadout != lead.loadout:
			return "verschillende bewapening; kies eerst dezelfde"
		if (u.parked_at == null) != (lead.parked_at == null):
			return "eerst allemaal landen, of allemaal in de lucht"
		if u.parked_at != null and u.parked_at != lead.parked_at:
			return "ze staan op verschillende bases"
		if u.parked_at == null and Geo.flat_distance(u.pos, lead.pos) > JOIN_KM:
			return "in de lucht moeten ze binnen %d km van elkaar zijn" % int(JOIN_KM)
	return ""


## Voegt alles samen in lead; de andere vluchten verdwijnen (ze gaan op in lead, niet verloren).
static func merge(units: Array, lead: Unit) -> Unit:
	if merge_problem(units) != "" or not lead in units:
		return null
	var jets := 0
	var ammo := 0
	var fuel := lead.fuel_s
	var names := PackedStringArray()
	for u in units:
		jets += u.health
		ammo += u.ammo
		fuel = minf(fuel, u.fuel_s)
		if u != lead:
			names.append(u.display_name)
			u.alive = false  # opgegaan in de nieuwe vlucht; telt niet als verlies
	lead.health = jets
	lead.max_health = jets
	UnitFactory.refresh_flight(lead)
	lead.ammo = mini(ammo, lead.max_ammo)
	lead.fuel_s = fuel
	Sim.say("%s en %s vormen samen %s met %d toestellen" % [
		lead.display_name, ", ".join(names), lead.display_name, jets])
	return lead


# ------------------------------------------------------------------ bewapening

static func loadout_problem(u: Unit, id: String) -> String:
	if u.kind != Unit.Kind.FIGHTER or u.team != Sim.BLUE:
		return "alleen jagers"
	if not UnitFactory.LOADOUTS.has(id):
		return "onbekende bewapening"
	if u.parked_at == null:
		return "alleen op de grond"
	if u.loadout == id:
		return "heeft deze al"
	return ""


## Nieuwe bewapening: de oude raketten gaan eraf en de basis laadt de nieuwe bij.
static func change_loadout(u: Unit, id: String) -> bool:
	if loadout_problem(u, id) != "":
		return false
	UnitFactory.apply_loadout(u, id, false)
	var load_s := u.max_ammo * u.dock_reload_s
	Sim.say("%s krijgt %s; laden duurt %d min speltijd" % [
		u.display_name, UnitFactory.LOADOUTS[id]["naam"].to_lower(), int(load_s / 60.0)])
	return true
