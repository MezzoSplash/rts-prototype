class_name RtsCamera
extends Camera3D
## RTS-camera met traploze zoom: van 150 meter (één schip) tot het hele theater.
## Dichtbij kijk je schuin, ver weg bijna recht van boven.

const MIN_DIST := 0.15
const MAX_DIST := 1800.0
const ZOOM_STEP := 1.15

var focus := Vector3.ZERO
var distance := 700.0
var yaw := 0.0
var follow: Node3D = null
var _drag := false


func _ready() -> void:
	fov = 50.0
	current = true
	_apply()


func focus_on(p: Vector3, dist := -1.0) -> void:
	focus = p
	if dist > 0.0:
		distance = clampf(dist, MIN_DIST, MAX_DIST)
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			distance = maxf(distance / ZOOM_STEP, MIN_DIST)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			distance = minf(distance * ZOOM_STEP, MAX_DIST)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_drag = mb.pressed
	elif event is InputEventMouseMotion and _drag:
		var mm := event as InputEventMouseMotion
		var km_per_px := km_per_pixel()
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		focus -= (right * mm.relative.x - fwd * mm.relative.y) * km_per_px
		follow = null


func _process(delta: float) -> void:
	var pan := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		pan.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		pan.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		pan.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		pan.y -= 1.0
	if Input.is_key_pressed(KEY_Q):
		yaw += 1.4 * delta
	if Input.is_key_pressed(KEY_E):
		yaw -= 1.4 * delta
	if pan != Vector2.ZERO:
		follow = null
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		focus += (right * pan.x + fwd * pan.y).normalized() * distance * 0.9 * delta
	if follow != null:
		if is_instance_valid(follow) and follow.is_inside_tree():
			focus = follow.global_position
		else:
			follow = null
	_apply()


func _apply() -> void:
	var t := clampf(inverse_lerp(log(MIN_DIST), log(MAX_DIST), log(distance)), 0.0, 1.0)
	var pitch := deg_to_rad(lerpf(28.0, 84.0, t))  # graden naar beneden
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	position = focus + dir * distance
	look_at(focus, Vector3.UP)
	# near/far meeschalen houdt de dieptebuffer scherp, van 1 meter tot 1000 km
	near = clampf(distance * 0.004, 0.0005, 3.0)
	far = maxf(distance * 8.0, 4000.0)


## Hoeveel km één pixel is, in het midden van het beeld.
func km_per_pixel() -> float:
	var h := get_viewport().get_visible_rect().size.y
	return 2.0 * distance * tan(deg_to_rad(fov) * 0.5) / maxf(h, 1.0)
