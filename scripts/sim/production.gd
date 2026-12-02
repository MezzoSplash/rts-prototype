class_name Production
extends RefCounted
## Bouwen op bases: wat er kan, wat het kost en hoe lang het duurt.
## Elke basis heeft een wachtrij. Het geld gaat er af bij het inplannen en komt terug bij annuleren.
## Nieuwe vliegtuigen staan op de grond en nieuwe schepen liggen in de haven, tot je ze een opdracht geeft.

const MAX_QUEUE := 5

## kosten in mln; tijd in seconden speltijd (bij x20 is 1200 s speltijd één echte minuut)
## "cat" bepaalt in welke rij van de tab Bouwen het staat: lucht, zee of land.
const CATALOG := {
	"koppel": {"naam": "Koppel jagers", "kosten": 160.0, "tijd_s": 1200.0, "cat": "lucht"},
	"awacs": {"naam": "AWACS", "kosten": 400.0, "tijd_s": 2400.0, "cat": "lucht"},
	"fregat": {"naam": "Luchtverdedigingsfregat", "kosten": 600.0, "tijd_s": 3600.0, "cat": "zee"},
	"sam": {"naam": "SAM-batterij", "kosten": 250.0, "tijd_s": 1800.0, "cat": "land"},
	"tank": {"naam": "Tank", "kosten": 120.0, "tijd_s": 900.0, "cat": "land"},
	"boot": {"naam": "Motortorpedoboot", "kosten": 140.0, "tijd_s": 900.0, "cat": "zee"},
}


## Waarom het niet kan, of "" als het wel kan.
static func problem(b: Unit, id: String) -> String:
	if not b.alive:
		return "de basis is vernietigd"
	if not id in b.build_options:
		return "kan hier niet gebouwd worden"
	if b.build_queue.size() >= MAX_QUEUE:
		return "de wachtrij is vol"
	if Sim.budget[b.team] < CATALOG[id]["kosten"]:
		return "te weinig budget"
	return ""


static func queue(b: Unit, id: String) -> bool:
	if problem(b, id) != "":
		return false
	Sim.budget[b.team] -= CATALOG[id]["kosten"]
	b.build_queue.append({"id": id, "left_s": CATALOG[id]["tijd_s"]})
	return true


## Annuleren geeft het volle bedrag terug.
static func cancel(b: Unit, index: int) -> void:
	if index < 0 or index >= b.build_queue.size():
		return
	var item: Dictionary = b.build_queue[index]
	Sim.budget[b.team] += CATALOG[item["id"]]["kosten"]
	b.build_queue.remove_at(index)


## Alleen het eerste item in de rij wordt gebouwd; de rest wacht.
static func tick(b: Unit, dt: float) -> void:
	if b.build_queue.is_empty():
		return
	var item: Dictionary = b.build_queue[0]
	item["left_s"] -= dt
	if item["left_s"] <= 0.0:
		b.build_queue.remove_at(0)
		var u := _spawn(b, item["id"])
		if u and b.team == Sim.BLUE:
			Sim.say("%s is klaar op %s" % [u.display_name, b.display_name], Unit.GOOD_COLOR)


static func _spawn(b: Unit, id: String) -> Unit:
	match id:
		"koppel":
			var f := Sim.add_unit(UnitFactory.fighters(next_number("Koppel"), b.pos, b))
			f.park_at(b, true)
			return f
		"awacs":
			var a := Sim.add_unit(UnitFactory.awacs(unique_name("AWACS"), b.pos, b))
			a.park_at(b, true)
			return a
		"fregat":
			var s := Sim.add_unit(UnitFactory.frigate(unique_name("Fregat %s" % city(b)), b.pos, b))
			s.park_at(b, true)
			return s
		"sam":
			var spot := Land.find_spot(b.pos, true, 5.0, 25.0)  # op land, een stukje van de basis af
			return Sim.add_unit(UnitFactory.sam(unique_name("SAM %s" % city(b)), spot))
		"tank":
			var dry := Land.find_spot(b.pos, true, 3.0, 20.0)   # op het land, dicht bij de basis
			return Sim.add_unit(UnitFactory.tank(unique_name("Tank %s" % city(b)), dry))
		"boot":
			# een eind van de haven af, anders vallen de labels van de haven en de boot over elkaar
			var wet := Land.find_spot(b.pos, false, 8.0, 30.0)
			return Sim.add_unit(UnitFactory.boat(unique_name("MTB %s" % city(b)), wet))
	return null


## "Vliegbasis Leeuwarden" -> "Leeuwarden", "Marinehaven Den Helder" -> "Den Helder"
static func city(b: Unit) -> String:
	var parts := b.display_name.split(" ", false, 1)
	return parts[1] if parts.size() > 1 else b.display_name


## "Koppel 3" als Koppel 1 en 2 al bestaan of bestonden.
static var _highest := {}

static func next_number(prefix: String) -> String:
	var n: int = _highest.get(prefix, 0)
	for u in Sim.units:
		if u.display_name.begins_with(prefix + " "):
			var tail := u.display_name.substr(prefix.length() + 1)
			if tail.is_valid_int():
				n = maxi(n, tail.to_int())
	n += 1
	_highest[prefix] = n
	return "%s %d" % [prefix, n]


## De naam zelf als die vrij is, anders met een nummer erachter ("AWACS 2").
static func unique_name(want: String) -> String:
	var taken := {}
	for u in Sim.units:
		if u.alive:
			taken[u.display_name] = true
	if not taken.has(want):
		return want
	var i := 2
	while taken.has("%s %d" % [want, i]):
		i += 1
	return "%s %d" % [want, i]
