extends Node
## Sensortest: bewijst de radarkegel en de radarwaarschuwing zonder beeld.
## Start met: godot --headless --path . -- --sensortest
##
## Wat het bewijst:
## 1. een jager ziet een doel alleen binnen zijn kegel (voor de neus), niet erachter;
## 2. een grondradar met 180 graden ziet rondom, dus ook achter zich;
## 3. de radarwaarschuwing hoort een vijandelijke radar verder dan de eigen radar kijkt, met een peiling
##    en zonder positie (geen contact);
## 4. een vuurleidingsradar (SAM) die het toestel ziet, geeft een LOCK-melding (sterkte 3).

var fails := 0
var checks := 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  PASS ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _ready() -> void:
	Sim.running = false
	for u in Sim.units.duplicate():
		u.alive = false
	Sim._cleanup()
	Sim.contacts = [{}, {}]

	# Blauwe jager boven zee, rode jager 60 km noordelijk (peiling 0), ver buiten de eigen radar? Nee:
	# binnen bereik, zodat alleen de kegel het verschil maakt.
	var blue := UnitFactory.fighters("Test Blauw", Geo.to_map(52.0, 4.0, 8.0), null)
	Sim.add_unit(blue)
	var red := UnitFactory.red_fighters("Test Rood", Geo.to_map(52.54, 4.0, 10.0))  # ~60 km noord
	Sim.add_unit(red)
	blue.heading_deg = 0.0
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) >= 3, "met de neus naar het doel ziet de jager hem vuurklaar (%d)" % Sim.quality(Sim.BLUE, red))

	blue.heading_deg = 180.0  # neus naar zuid, doel ligt achter
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) == 0, "met het doel achter zich ziet de jager niets (%d)" % Sim.quality(Sim.BLUE, red))

	# Grondradar: rondom, dus ook met het doel achter zich.
	var ewr := UnitFactory.ewr("Test EWR", Geo.to_map(52.0, 4.0))
	Sim.add_unit(ewr)
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) >= 1, "de EWR ziet hetzelfde doel wel (%d)" % Sim.quality(Sim.BLUE, red))

	# Radarwaarschuwing: rode jager hoort de blauwe EWR (450 km) terwijl zijn eigen radar 120 km haalt.
	red.heading_deg = 0.0
	Sim._update_sensors()
	var peak := red.rwr_peak()
	_ok(not peak.is_empty(), "de rode jager krijgt een radarwaarschuwing")
	if not peak.is_empty():
		_ok(int(peak["strength"]) >= 1, "met een peiling erbij (sterkte %d, peiling %d°)" % [int(peak["strength"]), int(peak["bearing_deg"])])
		_ok(int(peak["bearing_deg"]) > 135 and int(peak["bearing_deg"]) < 225,
			"de peiling wijst naar de EWR in het zuiden (%d°)" % int(peak["bearing_deg"]))
	_ok(red.tracks.is_empty(), "de RWR geeft geen positie: geen enkel spoor")

	# LOCK: een SAM met vuurleidingsradar ziet de rode jager en die hoort dat hij belicht wordt.
	var sam := UnitFactory.sam("Test SAM", Geo.to_map(52.0, 4.0))
	Sim.add_unit(sam)
	red.pos = Geo.to_map(52.5, 4.0, 10.0)  # ~55 km, binnen de SAM-radar van 150 km
	red.prev_pos = red.pos
	Sim._update_sensors()
	_ok(Sim.quality(Sim.BLUE, red) >= 3, "de SAM heeft de rode jager vuurklaar")
	var lock := red.rwr_peak()
	_ok(not lock.is_empty() and int(lock["strength"]) >= 3,
		"de rode jager hoort dat hij gelockt wordt (sterkte %d)" % (int(lock["strength"]) if not lock.is_empty() else -1))

	print("SENSORTEST: %s (%d checks, %d failures)" % ["OK" if fails == 0 else "FAIL", checks, fails])
	get_tree().quit(0 if fails == 0 else 1)
