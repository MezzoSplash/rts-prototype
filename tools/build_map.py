"""Bouwt een theaterkaart: Natural Earth kustlijnen -> km-coordinaten -> driehoeken (JSON voor Godot).

Gebruik (Noordzee, zoals in data/noordzee.json):
    pip install shapely mapbox-earcut numpy
    python build_map.py ne_10m_land.geojson ne_10m_lakes.geojson ../data/noordzee.json \
        --name Noordzee --lat 55.75 --lon 3.5 --half-x 440 --half-z 530

Voorbeeld Oost-Chinese Zee:
    python build_map.py ne_10m_land.geojson ne_10m_lakes.geojson ../data/oost_chinese_zee.json \
        --name "Oost-Chinese Zee" --lat 28.5 --lon 125.5 --half-x 550 --half-z 500

De geojson-bestanden komen van Natural Earth (publiek domein):
    https://github.com/nvkelso/natural-earth-vector/tree/master/geojson

Projectie: azimutaal equidistant op een bol (R = 6371 km), dezelfde formule als Geo.to_map() in Godot.
Godot: x = oost (km), z = zuid (km), dus noord is -z.
"""
import argparse, json, math, sys
import numpy as np
from shapely.geometry import shape, box, Polygon, MultiPolygon, LineString, MultiLineString
from shapely.ops import unary_union, transform  # noqa
import warnings
warnings.filterwarnings("ignore", category=DeprecationWarning)
import mapbox_earcut as earcut

R = 6371.0
LAT0, LON0 = 55.75, 3.5
HALF_X, HALF_Y = 440.0, 530.0
SIMPLIFY_KM = 0.2

def aeqd(lon, lat):
    phi, lam = math.radians(lat), math.radians(lon)
    phi0, lam0 = math.radians(LAT0), math.radians(LON0)
    cos_c = math.sin(phi0) * math.sin(phi) + math.cos(phi0) * math.cos(phi) * math.cos(lam - lam0)
    c = math.acos(max(-1.0, min(1.0, cos_c)))
    k = 1.0 if c < 1e-9 else c / math.sin(c)
    x = R * k * math.cos(phi) * math.sin(lam - lam0)
    y = R * k * (math.cos(phi0) * math.sin(phi) - math.sin(phi0) * math.cos(phi) * math.cos(lam - lam0))
    return x, y

def proj(x, y, z=None):
    if np.isscalar(x):
        return aeqd(x, y)
    xs, ys = zip(*[aeqd(a, b) for a, b in zip(x, y)])
    return xs, ys

def load(path):
    with open(path) as f:
        data = json.load(f)
    # ruim rechthoekig gebied in graden rond het midden, om snel te filteren
    dlat = HALF_Y / 100.0 + 1.5
    dlon = HALF_X / (100.0 * max(0.2, math.cos(math.radians(LAT0)))) + 2.0
    lonlat_box = box(LON0 - dlon, LAT0 - dlat, LON0 + dlon, LAT0 + dlat)
    geoms = []
    for feat in data["features"]:
        g = shape(feat["geometry"])
        if not g.intersects(lonlat_box):
            continue
        g = g.intersection(lonlat_box)
        if g.is_empty:
            continue
        geoms.append(transform(proj, g))
    clip = box(-HALF_X, -HALF_Y, HALF_X, HALF_Y)
    u = unary_union(geoms).buffer(0)
    u = u.intersection(clip).simplify(SIMPLIFY_KM, preserve_topology=True)
    return u, clip

def polygons(g):
    if isinstance(g, Polygon):
        return [g]
    if isinstance(g, MultiPolygon):
        return list(g.geoms)
    return [p for p in getattr(g, "geoms", []) if isinstance(p, Polygon)]

def triangulate(g, min_area=0.05):
    verts, idx = [], []
    for p in polygons(g):
        if p.area < min_area:
            continue
        rings = [np.array(p.exterior.coords[:-1])] + [np.array(r.coords[:-1]) for r in p.interiors]
        rings = [r for r in rings if len(r) >= 3]
        flat = np.concatenate(rings).astype(np.float64)
        ends = np.cumsum([len(r) for r in rings]).astype(np.uint32)
        tri = earcut.triangulate_float64(flat, ends)
        base = len(verts) // 2
        for x, y in flat:
            verts += [round(float(x), 3), round(float(-y), 3)]  # Godot z = -noord
        idx += [int(i) + base for i in tri]
    return {"vertices": verts, "indices": idx}

def coastlines(g, clip):
    edge = clip.exterior.buffer(0.05)
    lines = g.boundary.difference(edge)
    out = []
    parts = [lines] if isinstance(lines, LineString) else list(getattr(lines, "geoms", []))
    for ln in parts:
        if not isinstance(ln, LineString) or ln.length < 0.5:
            continue
        pts = []
        for x, y in ln.coords:
            pts += [round(x, 3), round(-y, 3)]
        out.append(pts)
    return out

def main(land_path, lakes_path, out_path, name):
    land, clip = load(land_path)
    lakes, _ = load(lakes_path)
    big_lakes = unary_union([q for q in polygons(lakes) if q.area >= 5.0])
    land = land.difference(big_lakes).buffer(0)
    data = {
        "name": name,
        "center_lat": LAT0, "center_lon": LON0,
        "half_x_km": HALF_X, "half_z_km": HALF_Y,
        "land": triangulate(land),
        "coast": coastlines(land, clip),
    }
    with open(out_path, "w") as f:
        json.dump(data, f, separators=(",", ":"))
    print("land verts", len(data["land"]["vertices"]) // 2, "tris", len(data["land"]["indices"]) // 3)
    print("coast lines", len(data["coast"]))

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("land")
    ap.add_argument("lakes")
    ap.add_argument("out")
    ap.add_argument("--name", default="Noordzee")
    ap.add_argument("--lat", type=float, default=55.75, help="breedtegraad van het midden")
    ap.add_argument("--lon", type=float, default=3.5, help="lengtegraad van het midden")
    ap.add_argument("--half-x", type=float, default=440.0, help="halve breedte in km")
    ap.add_argument("--half-z", type=float, default=530.0, help="halve hoogte in km")
    a = ap.parse_args()
    LAT0, LON0, HALF_X, HALF_Y = a.lat, a.lon, a.half_x, a.half_z
    main(a.land, a.lakes, a.out, a.name)
