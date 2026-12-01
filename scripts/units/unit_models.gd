class_name UnitModels
extends RefCounted
## Eenvoudige 3D-modellen op ware grootte (1 eenheid = 1 km, dus 0.15 = 150 meter).
## Ver weg zijn ze kleiner dan een pixel; dan toont de eenheid een symbool.
## Vervang deze blokjes later door echte modellen; houd dezelfde schaal aan.

const GREY := Color(0.62, 0.65, 0.68)
const DARK := Color(0.3, 0.32, 0.35)
const WHITE := Color(0.92, 0.92, 0.9)


static func build(u: Unit) -> void:
	match u.kind:
		Unit.Kind.SHIP:
			_part(u, _box(0.018, 0.012, 0.145), GREY, Vector3(0, 0.006, 0))
			_part(u, _box(0.013, 0.016, 0.045), WHITE, Vector3(0, 0.02, 0.012))
			_part(u, _cyl(0.0012, 0.022), DARK, Vector3(0, 0.038, 0.01))
		Unit.Kind.FIGHTER:
			for side in [-0.08, 0.08]:  # twee jets, 160 m uit elkaar
				_jet(u, Vector3(side, 0, side * 0.5))
		Unit.Kind.AWACS:
			_part(u, _box(0.0045, 0.0045, 0.046), WHITE, Vector3.ZERO)
			_part(u, _box(0.044, 0.001, 0.008), WHITE, Vector3(0, 0, 0.002))
			_part(u, _box(0.014, 0.0008, 0.004), WHITE, Vector3(0, 0.001, 0.021))
			_part(u, _cyl(0.0046, 0.0012), DARK, Vector3(0, 0.0045, 0.006))
		Unit.Kind.EWR:
			_part(u, _cyl(0.006, 0.025), GREY, Vector3(0, 0.0125, 0))
			var dome := SphereMesh.new()
			dome.radius = 0.009
			dome.height = 0.018
			_part(u, dome, WHITE, Vector3(0, 0.032, 0))
		Unit.Kind.SAM:
			for x in [-0.03, -0.01, 0.01, 0.03]:
				_part(u, _box(0.0032, 0.0032, 0.011), Color(0.38, 0.42, 0.32), Vector3(x, 0.0025, 0.02), Vector3(-0.6, 0, 0))
			_part(u, _box(0.0045, 0.006, 0.003), Color(0.38, 0.42, 0.32), Vector3(0, 0.004, -0.025))
		Unit.Kind.BASE:
			_part(u, _box(2.2, 0.004, 1.4), DARK, Vector3.ZERO)
			_part(u, _box(0.05, 0.005, 2.4), Color(0.45, 0.46, 0.48), Vector3(0.4, 0.001, 0))
		Unit.Kind.CRUISE_MISSILE:
			_part(u, _cyl(0.00026, 0.0062), Color(0.5, 0.52, 0.48), Vector3.ZERO, Vector3(PI / 2, 0, 0))
			_part(u, _box(0.0026, 0.0002, 0.0006), Color(0.5, 0.52, 0.48), Vector3(0, 0, 0.0005))
		Unit.Kind.ARM:
			_part(u, _cyl(0.00018, 0.0042), WHITE, Vector3.ZERO, Vector3(PI / 2, 0, 0))
		Unit.Kind.INTERCEPTOR:
			_part(u, _cyl(0.00023, 0.0058), WHITE, Vector3.ZERO, Vector3(PI / 2, 0, 0))


static func _jet(u: Unit, at: Vector3) -> void:
	_part(u, _box(0.0025, 0.0025, 0.019), GREY, at)
	_part(u, _box(0.013, 0.0006, 0.006), GREY, at + Vector3(0, 0, 0.002))
	_part(u, _box(0.0006, 0.004, 0.004), GREY, at + Vector3(0, 0.002, 0.008))


static func _part(u: Unit, mesh: Mesh, color: Color, offset := Vector3.ZERO, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = offset
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.model.add_child(mi)


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	return c
