class_name Geo
extends RefCounted
## Aardrijkskunde: van lengte- en breedtegraad naar kaartcoordinaten.
##
## 1 Godot-eenheid = 1 km. x = oost, z = zuid (noord is dus -z), y = hoogte in km.
## Projectie: azimutaal equidistant rond het midden van de kaart, op een bol.
## Afstanden vanaf het midden kloppen precies; tot 500 km ervandaan wijkt de schaal minder dan 1% af.
## tools/build_map.py gebruikt dezelfde formule, zodat kustlijnen en eenheden op elkaar passen.

const EARTH_RADIUS_KM := 6371.0

static var center_lat := 55.75
static var center_lon := 3.5


static func to_map(lat: float, lon: float, alt_km := 0.0) -> Vector3:
	var phi := deg_to_rad(lat)
	var lam := deg_to_rad(lon)
	var phi0 := deg_to_rad(center_lat)
	var lam0 := deg_to_rad(center_lon)
	var cos_c := sin(phi0) * sin(phi) + cos(phi0) * cos(phi) * cos(lam - lam0)
	var c := acos(clampf(cos_c, -1.0, 1.0))
	var k := 1.0
	if c > 1e-9:
		k = c / sin(c)
	var x := EARTH_RADIUS_KM * k * cos(phi) * sin(lam - lam0)
	var north := EARTH_RADIUS_KM * k * (cos(phi0) * sin(phi) - sin(phi0) * cos(phi) * cos(lam - lam0))
	return Vector3(x, alt_km, -north)


## Andersom: van een kaartpunt terug naar lengte- en breedtegraad (voor "positie 53,2 N 5,8 O").
static func to_latlon(p: Vector3) -> Vector2:
	var d := Vector2(p.x, p.z).length()
	var c := d / EARTH_RADIUS_KM
	var theta := atan2(p.x, -p.z)          # peiling vanaf het noorden
	var phi0 := deg_to_rad(center_lat)
	var lam0 := deg_to_rad(center_lon)
	var phi := asin(clampf(sin(phi0) * cos(c) + cos(phi0) * sin(c) * cos(theta), -1.0, 1.0))
	var lam := lam0 + atan2(sin(theta) * sin(c) * cos(phi0), cos(c) - sin(phi0) * sin(phi))
	return Vector2(rad_to_deg(phi), rad_to_deg(lam))


## Radarhorizon met het 4/3-aardemodel: hoe ver een radar op hoogte h1 een doel op hoogte h2 kan zien.
## Hoogtes in meters, uitkomst in km. Een kustradar op 30 m ziet een kruisraket op 30 m pas op ~45 km.
static func radar_horizon_km(antenna_m: float, target_m: float) -> float:
	return 4.12 * (sqrt(maxf(antenna_m, 0.0)) + sqrt(maxf(target_m, 0.0)))


static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
