class_name Scenario
extends RefCounted
## Fase 1: de verdediger (blauw) aan de Nederlandse kust.
## Echte plaatsen, maar de opstelling is verzonnen.

const START_BUDGET := 500.0      ## mln aan het begin

static var targets: Array[Unit] = []


static func spawn_blue() -> void:
	targets.clear()
	Sim.budget[Sim.BLUE] = START_BUDGET

	var leeuwarden := Sim.add_unit(UnitFactory.base("Vliegbasis Leeuwarden", Geo.to_map(53.228, 5.760), 3, 100.0))
	leeuwarden.can_land = true
	leeuwarden.model_note = "vliegbasis"
	leeuwarden.build_options.assign(["koppel", "awacs", "sam", "tank"])

	var den_helder := Sim.add_unit(UnitFactory.base("Marinehaven Den Helder", Geo.to_map(52.960, 4.780), 3, 100.0))
	den_helder.model_note = "marinehaven"
	den_helder.can_dock = true
	den_helder.build_options.assign(["fregat", "sam", "boot"])

	var rotterdam := Sim.add_unit(UnitFactory.base("Haven Rotterdam", Geo.to_map(51.955, 4.050), 3, 150.0))
	rotterdam.model_note = "haven"
	rotterdam.can_dock = true    # schepen kunnen hier aanmeren en herladen, maar niet gebouwd worden
	rotterdam.build_options.assign(["sam"])

	targets.append(leeuwarden)
	targets.append(den_helder)
	targets.append(rotterdam)

	Sim.add_unit(UnitFactory.ewr("EWR Friesland", Geo.to_map(53.300, 5.600)))
	# Eén eigen tank naast de EWR: de radar is het eerste doel van rood over land, en zonder
	# verdediging was één granaat genoeg. Hij blijft staan en vecht als de rode tanks in bereik komen.
	# Twee tanks: één tegen twee rode tanks was kansloos (twee blauwe is Gianni's keuze).
	var ewr_spot := Geo.to_map(53.300, 5.600)
	Sim.add_unit(UnitFactory.tank("Tank Friesland 1", Land.find_spot(ewr_spot, true, 2.0, 8.0)))
	Sim.add_unit(UnitFactory.tank("Tank Friesland 2", Land.find_spot(ewr_spot + Vector3(5.0, 0.0, 5.0), true, 1.0, 8.0)))
	Sim.add_unit(UnitFactory.sam("SAM Den Helder", Geo.to_map(52.900, 4.760)))
	Sim.add_unit(UnitFactory.sam("SAM Rotterdam", Geo.to_map(51.930, 4.200)))
	# Een zwijgende SAM op de aanvluchtroute: hij krijgt zijn vuurleiding via de datalink van de EWR en
	# de AWACS, maar zendt zelf niet - de jagers horen hem dus niet aankomen.
	var hinderlaag := Sim.add_unit(UnitFactory.sam("SAM Hinderlaag", Land.find_spot(Geo.to_map(53.55, 4.90), true, 2.0, 10.0)))
	hinderlaag.radar_mode = 1
	hinderlaag.radar_range_km = 0.0
	Sim.add_unit(UnitFactory.frigate("Fregat Noord", Geo.to_map(53.750, 4.350), den_helder))
	Sim.add_unit(UnitFactory.awacs("AWACS", Geo.to_map(54.000, 5.300), leeuwarden))
	Sim.add_unit(UnitFactory.fighters("Koppel 1", Geo.to_map(53.228, 5.760), leeuwarden))
	Sim.add_unit(UnitFactory.fighters("Koppel 2", Geo.to_map(53.300, 5.950), leeuwarden))

	# Rood komt ook over land en over zee: een landingsgroep op de waddenkust en een boot in de
	# Noordzee. Past bij de amfibische landingen uit het ontwerpdocument.
	# Op het vasteland (26 km oost van Leeuwarden, met een vrije landroute erheen): een eiland
	# leek leuk voor een landing, maar dan komt rood nooit bij een doel.
	var landing := Land.find_spot(Geo.to_map(53.33, 6.11), true, 2.0, 12.0)
	Sim.add_unit(UnitFactory.red_tank("Rode tank 1", landing))
	Sim.add_unit(UnitFactory.red_tank("Rode tank 2", landing + Vector3(3.0, 0.0, 2.0)))
	Sim.add_unit(UnitFactory.red_boat("Rode MTB 1", Land.find_spot(Geo.to_map(53.55, 4.10), false, 4.0, 25.0)))

	# Blauw heeft ook een boot, anders kan alleen rood het fregat beschieten.
	Sim.add_unit(UnitFactory.boat("MTB Den Helder", Land.find_spot(den_helder.pos, false, 8.0, 30.0)))
