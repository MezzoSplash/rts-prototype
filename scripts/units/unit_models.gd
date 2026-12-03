class_name UnitModels
extends RefCounted
## Eenvoudige 3D-modellen op ware grootte (1 eenheid = 1 km, dus 0.15 = 150 meter).
## Ver weg zijn ze kleiner dan een pixel; dan toont de eenheid een symbool.
## Vervang deze blokjes later door echte modellen; houd dezelfde schaal aan.
## Het infopaneel gebruikt dezelfde modellen voor zijn plaatje (build_into).

const GREY := Color(0.62, 0.65, 0.68)
const RED_GREY := Color(0.5, 0.4, 0.38)
const DARK := Color(0.3, 0.32, 0.35)
const WHITE := Color(0.92, 0.92, 0.9)


static func build(u: Unit) -> void:
	build_into(u.model, u.kind, u.team)


## Bouwt het model van een soort eenheid onder parent.
## team: 0 = blauw, 1 = rood. single: bij jagers één toestel in plaats van het koppel (voor het plaatje).
static func build_into(parent: Node3D, kind: Unit.Kind, team := 0, single := false) -> void:
	var body := GREY if team == 0 else RED_GREY
	match kind:
		Unit.Kind.TANK:
			# Leopard 2: romp 7,7 m, 3,5 m breed, 1,5 m hoog; rupsbanden, toren met loop en mantel.
			_part(parent, _box(0.0035, 0.0014, 0.0077), body, Vector3(0, 0.0007, -0.001))
			_part(parent, _box(0.0008, 0.0009, 0.0080), DARK, Vector3(-0.0021, 0.0004, -0.001))
			_part(parent, _box(0.0008, 0.0009, 0.0080), DARK, Vector3(0.0021, 0.0004, -0.001))
			_part(parent, _box(0.0026, 0.0008, 0.0040), body, Vector3(0, 0.0019, 0))
			_part(parent, _cyl(0.0007, 0.0010), DARK, Vector3(0, 0.0021, 0.0018), Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.00018, 0.0045), DARK, Vector3(0, 0.0021, 0.0040), Vector3(PI / 2, 0, 0))
		Unit.Kind.BOAT:
			# Motortorpedoboot: 45 m lang, 6 m breed; scherpe boeg, dek, brug, mast, twee buizen.
			_part(parent, _box(0.006, 0.0022, 0.036), body, Vector3(0, 0.0011, 0.004))
			_part(parent, _cyl(0.003, 0.009), body, Vector3(0, 0.0011, 0.040), Vector3(PI / 2, 0, 0))
			_part(parent, _box(0.005, 0.0006, 0.043), GREY, Vector3(0, 0.0024, 0.001))
			_part(parent, _box(0.004, 0.0018, 0.008), WHITE, Vector3(0, 0.0031, 0.006))
			_part(parent, _cyl(0.0003, 0.008), DARK, Vector3(0, 0.0060, 0.004))
			_part(parent, _box(0.0012, 0.0009, 0.004), DARK, Vector3(-0.002, 0.0022, -0.012))  # torpedobuizen
			_part(parent, _box(0.0012, 0.0009, 0.004), DARK, Vector3(0.002, 0.0022, -0.012))
		Unit.Kind.SHIP:
			# Fregat van 145 m: scherpe romp, dek, brug met mast, kanon voorop, helidek achter.
			_part(parent, _box(0.016, 0.009, 0.130), body, Vector3(0, 0.0045, 0))
			_part(parent, _cyl(0.008, 0.020), body, Vector3(0, 0.005, 0.072), Vector3(PI / 2, 0, 0))
			_part(parent, _box(0.013, 0.002, 0.120), GREY, Vector3(0, 0.010, 0))
			_part(parent, _box(0.011, 0.012, 0.030), WHITE, Vector3(0, 0.017, 0.012))
			_part(parent, _cyl(0.0010, 0.020), DARK, Vector3(0, 0.032, 0.014))
			_part(parent, _cyl(0.0012, 0.012), DARK, Vector3(0, 0.016, 0.042), Vector3(PI / 2, 0, 0))
			_part(parent, _box(0.008, 0.0006, 0.016), DARK, Vector3(0, 0.0105, -0.052))
		Unit.Kind.FIGHTER:
			if single:
				_jet(parent, Vector3.ZERO, body)
			else:
				# vier plekken in formatie, 160 m uit elkaar; de eenheid laat er zoveel zien als ze toestellen heeft
				for at in [Vector3(-0.08, 0, -0.04), Vector3(0.08, 0, 0.04), Vector3(-0.24, 0, 0.12), Vector3(0.24, 0, 0.2)]:
					_jet(parent, at, body)
		Unit.Kind.BOMBER:
			# Tu-22M3: 42 m romp, zwenkvleugels naar achter op de pylonen, staart, vier motoren.
			_part(parent, _cyl(0.0026, 0.038), body, Vector3.ZERO, Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.0026, 0.006), body, Vector3(0, 0, 0.020), Vector3(PI / 2, 0, 0))
			_part(parent, _box(0.024, 0.0009, 0.010), body, Vector3(0, 0.002, -0.006), Vector3(0, 0.45, 0))
			_part(parent, _box(0.008, 0.004, 0.007), body, Vector3(0, 0.001, 0.013))
			_part(parent, _box(0.0008, 0.0045, 0.004), body, Vector3(0, 0.0025, -0.016))
			_part(parent, _cyl(0.0014, 0.006), DARK, Vector3(0.0035, -0.001, -0.014), Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.0014, 0.006), DARK, Vector3(-0.0035, -0.001, -0.014), Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.0014, 0.006), DARK, Vector3(0.0055, 0.001, -0.012), Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.0014, 0.006), DARK, Vector3(-0.0055, 0.001, -0.012), Vector3(PI / 2, 0, 0))
		Unit.Kind.AWACS:
			_part(parent, _box(0.0045, 0.0045, 0.046), WHITE, Vector3.ZERO)
			_part(parent, _box(0.044, 0.001, 0.008), WHITE, Vector3(0, 0, 0.002))
			_part(parent, _box(0.014, 0.0008, 0.004), WHITE, Vector3(0, 0.001, 0.021))
			_part(parent, _cyl(0.0046, 0.0012), DARK, Vector3(0, 0.0045, 0.006))
		Unit.Kind.EWR:
			# Radarpost: mast met een vlakke antenne, een schuilplaats en een voertuig ernaast.
			_part(parent, _cyl(0.004, 0.020), GREY, Vector3(0, 0.010, 0))
			_part(parent, _box(0.024, 0.0012, 0.004), WHITE, Vector3(0, 0.022, 0))
			_part(parent, _box(0.008, 0.005, 0.012), GREY, Vector3(-0.010, 0.0025, 0))
			_part(parent, _box(0.004, 0.003, 0.008), DARK, Vector3(0.009, 0.0015, 0.004))
		Unit.Kind.SAM:
			# Lanceervoertuig: vrachtwagen met vier raketten in een kast die omhoog staat.
			_part(parent, _box(0.005, 0.004, 0.014), Color(0.38, 0.42, 0.32), Vector3(0, 0.002, 0))
			_part(parent, _cyl(0.0016, 0.010), DARK, Vector3(-0.002, 0.001, 0.001), Vector3(PI / 2, 0, 0))
			_part(parent, _cyl(0.0016, 0.010), DARK, Vector3(0.002, 0.001, 0.001), Vector3(PI / 2, 0, 0))
			for x in [-0.003, -0.001, 0.001, 0.003]:
				_part(parent, _box(0.0016, 0.0016, 0.011), Color(0.45, 0.48, 0.4), Vector3(x, 0.006, 0.01), Vector3(-0.35, 0, 0))
			_part(parent, _box(0.004, 0.005, 0.003), Color(0.38, 0.42, 0.32), Vector3(0, 0.004, -0.005))
		Unit.Kind.BASE:
			# Vliegbasis of haven op ware voet: 2,4 km asfalt, rolweg, parking en een gebouw.
			_part(parent, _box(2.2, 0.004, 1.4), DARK, Vector3.ZERO)
			_part(parent, _box(0.05, 0.005, 2.4), Color(0.45, 0.46, 0.48), Vector3(0.4, 0.001, 0))
			_part(parent, _box(0.9, 0.005, 0.05), Color(0.45, 0.46, 0.48), Vector3(0.2, 0.001, -0.5))
			_part(parent, _box(0.06, 0.006, 0.06), GREY, Vector3(-0.3, 0.002, 0.3))
		Unit.Kind.CRUISE_MISSILE:
			_part(parent, _cyl(0.00026, 0.0062), Color(0.5, 0.52, 0.48), Vector3.ZERO, Vector3(PI / 2, 0, 0))
			_part(parent, _box(0.0026, 0.0002, 0.0006), Color(0.5, 0.52, 0.48), Vector3(0, 0, 0.0005))
		Unit.Kind.ARM:
			_part(parent, _cyl(0.00018, 0.0042), WHITE, Vector3.ZERO, Vector3(PI / 2, 0, 0))
		Unit.Kind.INTERCEPTOR:
			_part(parent, _cyl(0.00023, 0.0058), WHITE, Vector3.ZERO, Vector3(PI / 2, 0, 0))


## Eén jet: romp, vleugels en staart (3 delen, in die volgorde).
static func _jet(parent: Node3D, at: Vector3, color: Color) -> void:
	# Straaljager van ~19 m: ronde romp met een puntige neus, pijlvleugels, staartvlak en kielvlak.
	_part(parent, _cyl(0.0012, 0.015), color, at, Vector3(PI / 2, 0, 0))
	_part(parent, _cyl(0.0012, 0.005), color, at + Vector3(0, 0, 0.010), Vector3(PI / 2, 0, 0))
	_part(parent, _box(0.013, 0.0006, 0.005), color, at + Vector3(0, 0, 0.001))
	_part(parent, _box(0.006, 0.0005, 0.003), color, at + Vector3(0, 0, -0.008))
	_part(parent, _box(0.0006, 0.004, 0.0035), color, at + Vector3(0, 0.002, -0.007))


static func _part(parent: Node3D, mesh: Mesh, color: Color, offset := Vector3.ZERO, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	mi.position = offset
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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
