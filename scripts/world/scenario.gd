class_name Scenario
extends RefCounted
## Fase 1: de verdediger (blauw) aan de Nederlandse kust.
## Echte plaatsen, maar de opstelling is verzonnen.

static var targets: Array[Unit] = []


static func spawn_blue() -> void:
	targets.clear()
	var leeuwarden := Sim.add_unit(UnitFactory.base("Vliegbasis Leeuwarden", 53.228, 5.760))
	var den_helder := Sim.add_unit(UnitFactory.base("Marinehaven Den Helder", 52.960, 4.780))
	var rotterdam := Sim.add_unit(UnitFactory.base("Haven Rotterdam", 51.955, 4.050))
	targets.append(leeuwarden)
	targets.append(den_helder)
	targets.append(rotterdam)

	Sim.add_unit(UnitFactory.ewr("EWR Friesland", 53.300, 5.600))
	Sim.add_unit(UnitFactory.sam("SAM Den Helder", 52.900, 4.760))
	Sim.add_unit(UnitFactory.sam("SAM Rotterdam", 51.930, 4.200))
	Sim.add_unit(UnitFactory.frigate("Fregat Noord", 53.750, 4.350))
	Sim.add_unit(UnitFactory.awacs("AWACS", 54.000, 5.300))
	Sim.add_unit(UnitFactory.fighters("Koppel 1", 53.228, 5.760, leeuwarden))
	Sim.add_unit(UnitFactory.fighters("Koppel 2", 53.300, 5.950, leeuwarden))
