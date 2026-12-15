extends SceneTree
## Fassaden-Audit: Material-/Kollision-Status fuer L1 und L2.
## Aufruf:
##   Godot --headless --path . -s res://tools/facade_audit.gd

var _f := 0
var _done := false

func _name(o: Node) -> String:
	return str(o.name)

func _audit_level(lvl: String) -> Dictionary:
	var path := "res://scenes/level_%d.tscn" % (1 if lvl == "L1" else 2)
	var scene: Node = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	var map: Node = scene.get_node("EchoCart_" + lvl)
	var facade_materials := {}
	var col_bodies := 0
	var col_shapes := 0
	var colonly_names := 0
	var bad_art_names := 0
	var bike_or_shelf_names := 0
	var stack: Array = [map]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var nm := _name(n)
		if n is StaticBody3D:
			col_bodies += 1
		if n is CollisionShape3D:
			col_shapes += 1
		if nm.find("-colonly") >= 0:
			colonly_names += 1
		if nm.find("Floor3D_Art_") >= 0:
			bad_art_names += 1
		if nm.find("Bike") >= 0 or nm.find("Shelf") >= 0:
			bike_or_shelf_names += 1
		if n is MeshInstance3D:
			var mesh := n as MeshInstance3D
			for i in range(mesh.get_surface_override_material_count() + 1):
				var mat: Material = null
				if i < mesh.get_surface_override_material_count():
					mat = mesh.get_surface_override_material(i)
				if mat == null:
					continue
				var mn := mat.resource_name
				if mn.is_empty():
					mn = mat.get_class()
				if mn.find("M_Facade_") >= 0:
					facade_materials[mn] = int(facade_materials.get(mn, 0)) + 1
		stack.append_array(n.get_children())
	root.remove_child(scene)
	scene.queue_free()
	return {
		"lvl": lvl,
		"facade_materials": facade_materials,
		"col_bodies": col_bodies,
		"col_shapes": col_shapes,
		"colonly_names": colonly_names,
		"bad_art_names": bad_art_names,
		"bike_or_shelf_names": bike_or_shelf_names,
	}

func _initialize() -> void:
	pass

func _physics_process(_d: float) -> bool:
	_f += 1
	if _f < 3 or _done:
		return false
	_done = true
	var l1 := _audit_level("L1")
	var l2 := _audit_level("L2")
	print("FACADE_AUDIT", JSON.stringify({"L1": l1, "L2": l2}))
	for item in [l1, l2]:
		print("FACADE_AUDIT_LEVEL", item)
	quit()
	return true
