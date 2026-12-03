extends Node
## Modellen: elke soort eenheid heeft een model op schaal, en geen enkel model is leeg.
## Start met: godot --headless --path . -- --modelstest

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
	var kinds := [
		Unit.Kind.EWR, Unit.Kind.SAM, Unit.Kind.SHIP, Unit.Kind.FIGHTER, Unit.Kind.AWACS,
		Unit.Kind.BASE, Unit.Kind.CRUISE_MISSILE, Unit.Kind.ARM, Unit.Kind.INTERCEPTOR,
		Unit.Kind.TANK, Unit.Kind.BOAT, Unit.Kind.BOMBER,
	]
	for k in kinds:
		var holder := Node3D.new()
		UnitModels.build_into(holder, k, 0, true)
		var parts := holder.get_child_count()
		var box := AABB()
		var first := true
		for c in holder.get_children():
			var mi := c as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var b: AABB = mi.transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var langste := maxf(box.size.x, maxf(box.size.y, box.size.z)) * 1000.0
		var min_parts := 1 if k in [Unit.Kind.CRUISE_MISSILE, Unit.Kind.ARM, Unit.Kind.INTERCEPTOR] else 2
		_ok(parts >= min_parts, "%s heeft een model met %d delen" % [Unit.KIND_NAMES.get(k, str(k)), parts])
		_ok(langste > 4.0 and langste < 3000.0,
			"  en de maat klopt: %.0f m over de langste kant" % langste)
		holder.free()

	# De minimale beeldgrootte: zonder die drempel ziet de speler de modellen op ware schaal nooit.
	_ok(Unit.MIN_MODEL_PX >= 28.0 and Unit.MIN_MODEL_PX <= 48.0,
		"de minimale beeldgrootte van een model is 28-48 px (%d)" % int(Unit.MIN_MODEL_PX))
	_ok(Unit.lod_shows_model(4.0), "onder de drempel (4 km) toont de eenheid haar model")
	_ok(Unit.lod_shows_model(Unit.MODEL_VIEW_KM), "op de drempel zelf ook")
	_ok(not Unit.lod_shows_model(6.0), "boven de drempel (6 km) blijft het icoon")
	_ok(not Unit.lod_shows_model(400.0), "en op strategische afstand zeker")

	print("--- modelstest: %d checks, %d failures ---" % [checks, fails])
	print("MODELSTEST: %s" % ("OK" if fails == 0 else "FAILED"))
	get_tree().quit(0 if fails == 0 else 1)
