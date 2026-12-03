extends Control
## De radarkegel van een geselecteerde jager, als 2D-overlay boven de kaart.
##
## Waarom niet in 3D: een platte waaier op zee-niveau viel in deze renderer weg tussen de kaart en
## de ringen. Als overlay teken je hem altijd, met dezelfde hoek als de simulatie gebruikt.
##
## Alleen een eigen, levende en zendende jager met een kegel (radar_arc_deg < 180) krijgt er een.

var camera: Camera3D
var units_source: Callable = Callable()  ## levert de selectie (main.selection)

const COLOR := Color(0.42, 0.74, 1.0, 0.75)
const SPOKE_DEG := 15.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if camera == null or not is_instance_valid(camera):
		return
	var units: Array = units_source.call() if units_source.is_valid() else []
	for u in units:
		if not is_instance_valid(u) or not u.alive or not u.is_aircraft():
			continue
		if not u.selected or not u.emitting or u.radar_arc_deg >= 179.5 or u.radar_range_km <= 0.0:
			continue
		_draw_cone(u)


func _draw_cone(u: Unit) -> void:
	var origin := Vector3(u.position.x, 0.05, u.position.z)  # het punt op zee waar de radar door de aarde kijkt
	var radius: float = u.coverage_km().x
	var half := deg_to_rad(u.radar_arc_deg)
	var heading := deg_to_rad(u.heading_deg)
	var poly := PackedVector2Array()
	# De top van de kegel bij het toestel zelf, en een lijn naar zijn punt op zee: zo hangt de kegel
	# niet onderaan het scherm los van het icoon op 8 km hoogte.
	poly.append(camera.unproject_position(u.position))
	var drop := camera.unproject_position(Vector3(u.position.x, 0.05, u.position.z))
	draw_line(camera.unproject_position(u.position), drop, Color(COLOR, 0.5), 1.4)
	var steps := 48
	for i in steps + 1:
		var a := heading - half + 2.0 * half * float(i) / float(steps)
		var p := Vector3(origin.x + sin(a) * radius, origin.y, origin.z - cos(a) * radius)
		poly.append(camera.unproject_position(p))
	draw_colored_polygon(poly, Color(COLOR, 0.16))
	var edge := poly.duplicate()
	edge.append(poly[0])
	draw_polyline(edge, COLOR, 1.6)
	# spaken naar de randen en een paar tussenin, zodat de kegel ook leesbaar is zonder de rand
	var spokes := maxi(1, int(u.radar_arc_deg / SPOKE_DEG))
	var centre := camera.unproject_position(u.position)
	for i in spokes + 1:
		var a := heading - half + 2.0 * half * float(i) / float(spokes)
		var p := Vector3(origin.x + sin(a) * radius, origin.y, origin.z - cos(a) * radius)
		draw_line(centre, camera.unproject_position(p), Color(COLOR, 0.35), 1.0)
