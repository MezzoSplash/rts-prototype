class_name UnitFactory
extends RefCounted
## Alle eenheidstypes en hun getallen op één plek, zodat je ze makkelijk kunt bijstellen.
## Waarden zijn afgerond en geloofwaardig, geen exacte gegevens van echte systemen.


static func _make(u: Unit, kind: Unit.Kind, team: int, name: String, at: Vector3) -> Unit:
	u.kind = kind
	u.team = team
	u.display_name = name
	u.name = name.validate_node_name()
	u.pos = at
	return u


static func ewr(name: String, lat: float, lon: float) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.EWR, Sim.BLUE, name, Geo.to_map(lat, lon))
	u.radar_range_km = 450.0
	u.antenna_m = 30.0
	u.radar_quality = 1        # ziet ver, maar alleen "er is iets"
	u.emitting = true
	u.height_m = 30.0
	u.model_size_km = 0.03
	return u


static func sam(name: String, lat: float, lon: float) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.SAM, Sim.BLUE, name, Geo.to_map(lat, lon))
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
	u.reload_game_s = 600.0    # 1 raket per 10 minuten speltijd (30 s echt bij x20)
	u.height_m = 10.0
	u.model_size_km = 0.07
	return u


static func frigate(name: String, lat: float, lon: float) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.SHIP, Sim.BLUE, name, Geo.to_map(lat, lon))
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
	u.speed_kmh = 55.0
	u.movable = true
	u.height_m = 25.0
	u.model_size_km = 0.145
	return u


static func fighters(name: String, lat: float, lon: float, home_base: Unit) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.FIGHTER, Sim.BLUE, name, Geo.to_map(lat, lon, 8.0))
	u.cruise_alt_km = 8.0
	u.radar_range_km = 120.0
	u.antenna_m = 0.0
	u.radar_quality = 3
	u.emitting = true
	u.weapon_name = "Lucht-luchtraketten, middellange afstand"
	u.weapon_range_km = 80.0
	u.ammo = 6
	u.max_ammo = 6
	u.channels = 2
	u.pk = 0.6
	u.interceptor_speed_kmh = 4000.0
	u.reload_game_s = 120.0    # herbewapenen boven de eigen vliegbasis
	u.speed_kmh = 900.0
	u.movable = true
	u.loiter_radius_km = 15.0
	u.home = home_base
	u.destination = u.pos
	u.health = 2               # twee toestellen; elke treffer kost er één
	u.max_health = 2
	u.hit_factor = 0.8         # wendbaar: iets lastiger te raken dan een AWACS
	u.model_size_km = 0.019
	return u


## Rode jagers: zelfde soort toestel, maar met een passieve sensor die zendende radars
## van ver oppikt. Zo vinden ze een AWACS die zendt; staat zijn radar uit, dan moeten ze hem zelf zien.
static func red_fighters(name: String, at: Vector3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.FIGHTER, Sim.RED, name, at)
	u.cruise_alt_km = 10.0
	u.pos.y = 10.0
	u.radar_range_km = 120.0
	u.radar_quality = 3
	u.emitting = true
	u.passive_range_km = 450.0 # radarwaarschuwing: ziet zendende radars, niet wat er stil hangt
	u.weapon_name = "Lucht-luchtraketten, middellange afstand"
	u.weapon_range_km = 80.0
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


static func awacs(name: String, lat: float, lon: float) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.AWACS, Sim.BLUE, name, Geo.to_map(lat, lon, 9.0))
	u.cruise_alt_km = 9.0
	u.radar_range_km = 400.0
	u.radar_quality = 2        # ziet laag en ver, maar niet vuurklaar
	u.emitting = true
	u.detect_factor = 1.5      # groot toestel: vijandelijke radars zien hem anderhalf keer zo ver
	u.speed_kmh = 650.0
	u.movable = true
	u.loiter_radius_km = 40.0
	u.destination = u.pos
	u.model_size_km = 0.047
	return u


static func base(name: String, lat: float, lon: float, hp := 3) -> Unit:
	var u := _make(Unit.new(), Unit.Kind.BASE, Sim.BLUE, name, Geo.to_map(lat, lon))
	u.health = hp
	u.max_health = hp
	u.height_m = 20.0
	u.model_size_km = 2.4
	return u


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
