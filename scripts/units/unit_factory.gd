class_name UnitFactory
extends RefCounted
## Alle eenheidstypes en hun getallen op één plek, zodat je ze makkelijk kunt bijstellen.
## Waarden zijn afgerond en geloofwaardig, geen exacte gegevens van echte systemen.


## Naverbrander: sneller, maar hij zuigt brandstof en verraadt zich. De getallen staan hier zodat ze
## bij de rest van de eenheidswaarden blijven.
const AFTERBURNER_SPEED := 1.4    ## snelheid maal dit
const AFTERBURNER_BURN := 4.0     ## brandstofverbruik maal dit
const AFTERBURNER_DETECT := 1.6   ## zichtbaarheid: vijandelijke radars zien hem dit keer verder
const AFTERBURNER_MIN_FUEL_S := 300.0 ## onder deze brandstof (speltijd) gaat hij niet meer aan


static func _make(u: Unit, kind: Unit.Kind, team: int, name: String, at: Vector3) -> Unit:
	u.kind = kind
	u.team = team
	u.display_name = name
	u.name = name.validate_node_name()
	u.pos = at
	return u


## Bewapening voor jagers. Kiezen kan alleen op de grond; daarna laadt de basis de nieuwe raketten.
## Per toestel; een koppel heeft er dus twee keer zoveel.
const LOADOUTS := {
	"middel": {
		"naam": "Middellange afstand", "wapen": "Lucht-luchtraketten, middellange afstand",
		"per_toestel": 3, "bereik": 80.0, "pk": 0.6, "snelheid": 4000.0, "brandstof_s": 9000.0,
		"uitleg": "3 raketten per toestel, 80 km",
	},
	"lang": {
		"naam": "Lange afstand", "wapen": "Lucht-luchtraketten, lange afstand",
		"per_toestel": 2, "bereik": 140.0, "pk": 0.45, "snelheid": 4600.0, "brandstof_s": 9000.0,
		"uitleg": "2 raketten per toestel, 140 km, minder trefkans",
	},
	"tank": {
		"naam": "Extra brandstof", "wapen": "Lucht-luchtraketten en een extra brandstoftank",
		"per_toestel": 2, "bereik": 80.0, "pk": 0.6, "snelheid": 4000.0, "brandstof_s": 14400.0,
		"uitleg": "2 raketten per toestel, 80 km, 4 uur in de lucht",
	},
}


static func ewr(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.EWR, Sim.BLUE, name, at)
	u.radar_range_km = 450.0
	u.antenna_m = 30.0
	u.radar_quality = 1        # ziet ver, maar alleen "er is iets"
	u.emitting = true
	u.height_m = 30.0
	u.model_size_km = 0.03
	return u


static func sam(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.SAM, Sim.BLUE, name, at)
	u.radar_range_km = 150.0
	u.antenna_m = 20.0         # radar op een mast
	u.radar_quality = 3        # vuurleidingsradar
	u.emitting = true
	u.weapon_name = "Luchtdoelraketten, middellange afstand"
	u.weapon_range_km = 120.0
	u.ammo = 8
	u.max_ammo = 8
	u.channels = 4
	u.pk = 0.7
	u.interceptor_speed_kmh = 3700.0
	u.reload_game_s = 600.0    # 1 raket per 10 minuten speltijd (30 s echt bij x20), eigen voorraad
	u.height_m = 10.0
	u.model_size_km = 0.07
	return u


static func frigate(name: String, at: Vector3, home_port: Unit = null) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.SHIP, Sim.BLUE, name, at)
	u.radar_range_km = 250.0
	u.antenna_m = 25.0
	u.radar_quality = 3
	u.emitting = true
	u.weapon_name = "Luchtdoelraketten voor vlootverdediging"
	u.weapon_range_km = 150.0
	u.ammo = 32
	u.max_ammo = 32
	u.channels = 6
	u.pk = 0.7
	u.interceptor_speed_kmh = 3700.0
	u.dock_reload_s = 90.0     # alleen in de haven: 32 raketten in 48 minuten speltijd
	u.speed_kmh = 55.0
	u.movable = true
	u.home = home_port
	u.height_m = 25.0
	u.model_size_km = 0.145
	u.health = 10               # taaiheid 10/10: een fregat slikt vijf torpedo's voor het zinkt
	u.max_health = 10
	return u


## Kruishoogte en kruissnelheid: vaste, afgeronde stappen. Laag vliegen houdt je onder de radarhorizon
## van de vijand, maar je eigen radar reikt dan ook minder ver (4/3-aardemodel in Geo.radar_horizon_km).
## Sneller vliegen kost meer brandstof.
const ALT_STEPS := [0.1, 1.0, 5.0, 8.0, 12.0]   ## km
const SPEED_STEPS := [0.7, 0.85, 1.0, 1.15]      ## factor op de eigen kruissnelheid


## Een tank: 62 ton, 120 mm kanon, weg 68 km/u (Leopard 2, openbare cijfers).
## In het spel: 40 km/u (ontwerpdocument), kanon 4 km, 42 granaten, schade 1 per treffer,
## zichtbaarheid 7/10, taaiheid 8/10.
static func tank(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.TANK, Sim.BLUE, name, at)
	u.ground = 1                # alleen land
	u.direct_fire = true
	u.weapon_name = "120 mm kanon"
	u.weapon_range_km = 4.0     # effectief direct vuur; verderop schiet een kanon niet meer raak
	u.ammo = 42
	u.max_ammo = 42
	u.ammo_noun = "granaten"
	u.channels = 1
	u.pk = 0.8
	u.speed_kmh = 40.0          # ontwerpdocument: tank 40 km/u op de kaart
	u.movable = true
	u.height_m = 2.8
	u.model_size_km = 0.0077    # romp 7,7 m; met het kanon erbij 9,7 m
	u.weapon_damage = 1         # één granaat = één punt schade
	u.fire_interval_s = 120.0   # 6 echte seconden herladen; bij x20 is dat 2 minuten speltijd
	u.detect_factor = 1.0       # zichtbaarheid 7/10: groot en warm, maar klein naast een schip
	u.health = 8                # taaiheid 8/10 = acht treffers voor hij uitvalt
	u.max_health = 8
	return u


## Een motortorpedoboot: 45 m, 40 knopen (74 km/u), torpedo's op ~10 km (MTP-klasse, openbare cijfers).
## In het spel: 70 km/u, torpedo's 10 km, 4 stuks, zichtbaarheid 5/10, taaiheid 4/10.
static func boat(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.BOAT, Sim.BLUE, name, at)
	u.ground = 2                # alleen water
	u.direct_fire = true
	u.weapon_name = "Torpedo's"
	u.weapon_range_km = 10.0
	u.ammo = 4
	u.max_ammo = 4
	u.ammo_noun = "torpedo's"
	u.weapon_damage = 2         # een torpedo is twee punten: een boot van 4 zinkt na twee treffers
	u.fire_interval_s = 300.0
	u.channels = 1
	u.pk = 0.75
	u.speed_kmh = 70.0
	u.movable = true
	u.height_m = 6.0
	u.model_size_km = 0.045     # 45 m
	u.detect_factor = 0.7       # zichtbaarheid 5/10: laag op het water, kleine radarromp
	u.health = 4                # taaiheid 4/10 = vier treffers voor hij zinkt
	u.max_health = 4
	return u


## Een vlucht van 1 tot 4 jagers (standaard een koppel van twee).
## Een rode tank: dezelfde cijfers als de blauwe, andere kleur en team.
static func red_tank(name: String, at: Vector3) -> Unit:
	var u := tank(name, at)
	u.team = Sim.RED
	u.name = name.validate_node_name()
	return u


## Een rode motortorpedoboot, net als de blauwe.
static func red_boat(name: String, at: Vector3) -> Unit:
	var u := boat(name, at)
	u.team = Sim.RED
	u.name = name.validate_node_name()
	return u


## Een rode bommenwerper (Tu-22M3-klasse): 900 km/u kruissnelheid, vier zware raketten, lanceert op
## 400 km van het doel en gaat daarna terug. Openbare cijfers: Tu-22M3 draagt 6 Kh-22's, vliegt
## maximaal 2.300 km/u maar op kruissnelheid rond 900.
static func red_bomber(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.BOMBER, Sim.RED, name, Vector3(at.x, 10.0, at.z))
	u.cruise_alt_km = 10.0
	u.speed_kmh = 900.0
	u.movable = true
	u.height_m = 10.0
	u.model_size_km = 0.042     # 42 m romp
	u.detect_factor = 1.5       # groot toestel: radars zien hem verder
	u.weapon_name = "Zware antischipraketten"
	u.weapon_range_km = 400.0
	u.ammo = 4
	u.max_ammo = 4
	u.channels = 1
	u.pk = 0.6
	u.health = 1                # één treffer en hij is weg
	u.max_health = 1
	u.rwr_range_km = 300.0
	return u


static func fighters(name: String, at: Vector3, home_base: Unit, jets := 2, loadout := "middel") -> Unit:
	var u := _make(Unit.new(), Unit.Kind.FIGHTER, Sim.BLUE, name, Vector3(at.x, 8.0, at.z))
	u.cruise_alt_km = 8.0
	u.radar_range_km = 120.0
	u.radar_arc_deg = 60.0     # een jager kijkt alleen vooruit: hij moet zijn neus naar het doel draaien
	u.rwr_range_km = 300.0     # radarwaarschuwing rondom, verder dan de eigen radar reikt
	u.antenna_m = 0.0
	u.radar_quality = 3
	u.emitting = true
	u.channels = 2
	u.dock_reload_s = 120.0    # herbewapenen alleen op de grond: 1 raket per 2 minuten speltijd
	u.speed_kmh = 900.0
	u.movable = true
	u.loiter_radius_km = 15.0
	u.home = home_base
	u.destination = u.pos
	u.health = jets            # aantal toestellen; elke treffer kost er één
	u.max_health = jets
	u.hit_factor = 0.8         # wendbaar: iets lastiger te raken dan een AWACS
	u.model_size_km = 0.019
	apply_loadout(u, loadout, true)
	return u


## Rode jagers: zelfde soort toestel, maar met een passieve sensor die zendende radars
## van ver oppikt. Zo vinden ze een AWACS die zendt; staat zijn radar uit, dan moeten ze hem zelf zien.
static func red_fighters(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.FIGHTER, Sim.RED, name, at)
	u.cruise_alt_km = 10.0
	u.pos.y = 10.0
	u.radar_range_km = 120.0
	u.radar_arc_deg = 60.0     # kegel naar voren; een AWACS moet dus voor de neus hangen
	u.radar_quality = 3
	u.emitting = true
	u.rwr_range_km = 450.0     # hoort blauwe radars rondom, ook die van de AWACS op 400 km
	u.weapon_name = "Lucht-luchtraketten, middellange afstand"
	u.weapon_range_km = 80.0
	u.per_jet_ammo = 2
	u.ammo = 4
	u.max_ammo = 4
	u.channels = 2
	u.pk = 0.6
	u.interceptor_speed_kmh = 4000.0
	u.speed_kmh = 900.0
	u.movable = true
	u.health = 2
	u.max_health = 2
	u.hit_factor = 0.8
	u.model_size_km = 0.019
	return u


static func awacs(name: String, at: Vector3, home_base: Unit = null) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.AWACS, Sim.BLUE, name, Vector3(at.x, 9.0, at.z))
	u.cruise_alt_km = 9.0
	u.radar_range_km = 400.0
	u.radar_arc_deg = 180.0    # de dome onder het toestel kijkt rondom, zoals in het echt
	u.rwr_range_km = 400.0     # hoort vijandelijke jagerradars ruim voordat ze zijn eigen radar halen
	u.radar_quality = 2        # ziet laag en ver, maar niet vuurklaar
	u.emitting = true
	u.detect_factor = 1.5      # groot toestel: vijandelijke radars zien hem anderhalf keer zo ver
	u.speed_kmh = 650.0
	u.movable = true
	u.loiter_radius_km = 40.0
	u.destination = u.pos
	u.home = home_base
	u.max_fuel_s = 28800.0     # 8 uur speltijd (24 minuten echt)
	u.fuel_s = u.max_fuel_s
	u.model_size_km = 0.047
	return u


## Een basis: doelwit van kruisraketten, levert budget, en bouwt, laat landen of laat aanmeren.
static func base(name: String, at: Vector3, hp := 3, income := 100.0) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.BASE, Sim.BLUE, name, at)
	u.health = hp
	u.max_health = hp
	u.income_per_hour = income
	u.height_m = 20.0
	# Een basis verdedigt zich tegen wat over land of zee aan komt: kort bereik, één punt per schot.
	u.direct_fire = true
	u.health = 10               # een basis is geen tank: hij slikt tien treffers
	u.max_health = 10
	u.weapon_name = "Nabijheidsverdediging"
	u.weapon_range_km = 6.0
	u.weapon_damage = 1
	u.pk = 0.5
	u.fire_interval_s = 60.0
	u.channels = 1
	u.ammo_unlimited = true
	u.model_size_km = 2.4
	return u


## Bewapening wisselen. full: meteen vol (nieuw toestel); anders leeg, en de basis laadt bij.
static func apply_loadout(u: Unit, id: String, full := false) -> void:
	var l: Dictionary = LOADOUTS[id]
	u.loadout = id
	u.weapon_name = l["wapen"]
	u.per_jet_ammo = l["per_toestel"]
	u.weapon_range_km = l["bereik"]
	u.pk = l["pk"]
	u.interceptor_speed_kmh = l["snelheid"]
	u.max_fuel_s = l["brandstof_s"]
	refresh_flight(u)
	if full:
		u.ammo = u.max_ammo
		u.fuel_s = u.max_fuel_s
	else:
		u.ammo = 0
		u.fuel_s = minf(u.fuel_s, u.max_fuel_s)


## Raketten en kanalen volgen het aantal toestellen: elk toestel draagt zijn eigen raketten.
static func refresh_flight(u: Unit) -> void:
	if u.kind != Unit.Kind.FIGHTER or u.per_jet_ammo <= 0:
		return
	u.max_ammo = u.per_jet_ammo * u.health
	u.channels = u.health
	u.ammo = mini(u.ammo, u.max_ammo)


static func cruise_missile(from: Vector3, via: Array[Vector3], target: Unit) -> Missile:
	var m := Missile.new()
	_make(m, Unit.Kind.CRUISE_MISSILE, Sim.RED, "Kruisraket", from)
	m.speed_kmh = 850.0
	m.cruise_alt_km = 0.03     # 30 m boven zee: onder de radarhorizon
	m.pos.y = m.cruise_alt_km
	m.height_m = 30.0
	m.detect_factor = 0.5      # klein: radars zien hem op de helft van hun bereik
	m.target = target
	m.aim = target.pos
	m.waypoints = via
	m.max_flight_km = 2500.0
	m.model_size_km = 0.0062
	return m


static func arm(from: Vector3, target: Unit) -> Missile:
	var m := Missile.new()
	_make(m, Unit.Kind.ARM, Sim.RED, "ARM", from)
	m.speed_kmh = 2400.0
	m.cruise_alt_km = 12.0
	m.pos.y = m.cruise_alt_km
	m.detect_factor = 0.6
	m.hit_factor = 0.6         # snel en klein: lastiger te onderscheppen
	m.target = target
	m.aim = target.pos
	m.pk = 0.85
	m.max_flight_km = 2000.0
	m.model_size_km = 0.0042
	return m


static func interceptor(shooter: Unit, target: Unit) -> Missile:
	var m := Missile.new()
	var start := shooter.pos + Vector3(0, 0.01, 0)
	_make(m, Unit.Kind.INTERCEPTOR, shooter.team, "Onderschepper", start)
	m.speed_kmh = shooter.interceptor_speed_kmh
	m.target = target
	m.shooter = shooter
	m.pk = shooter.pk
	m.max_flight_km = shooter.weapon_range_km * 1.6
	m.model_size_km = 0.0058
	return m
