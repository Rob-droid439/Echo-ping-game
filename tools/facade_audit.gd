extends SceneTree
## Fassaden-Audit fuer L1 und L2 (echte Mesh-/Surface-Materialien, Texturen, UVs, Kollisionen).
## Aufruf:
##   Godot --headless --path . -s res://tools/facade_audit.gd
## Exitcode 0 = alle Erwartungen erfuellt, 1 = mindestens eine Abweichung.
##
## Das Audit liest die tatsaechlich gerenderten Oberflaechen ueber
## MeshInstance3D.get_active_material(i) (nicht nur Surface-Overrides) und
## vergleicht die Kollisionsstruktur zur Laufzeit mit den -col/-colonly-Namen
## im Quell-GLB. Erwartungswerte = geprueftes Baseline-/Fassaden-Soll.

const EXPECTED := {
	"L1": {
		"mesh_instances": 1003,
		"surfaces": 1050,
		"facade_surfaces": 314,
		"facade_textures": 10,
		"glb_meshes": 1040,
		"facade_materials": {
			"M_Facade_ConcreteNeutral": 78,
			"M_Facade_ConcreteWarm": 101,
			"M_Facade_DoorDark": 5,
			"M_Facade_MetalBlueGray": 44,
			"M_Facade_MetalDark": 86,
		},
		"static_bodies": 349,
		"collision_shapes": 349,
		"col_nodes": 263,
		"colonly_nodes": 86,
	},
	"L2": {
		"mesh_instances": 683,
		"surfaces": 730,
		"facade_surfaces": 190,
		"facade_textures": 11,
		"glb_meshes": 668,
		"facade_materials": {
			"M_Facade_ConcreteNeutral": 38,
			"M_Facade_ConcreteWarm": 8,
			"M_Facade_DoorDark": 8,
			"M_Facade_GlassDark": 82,
			"M_Facade_MetalBlueGray": 34,
			"M_Facade_MetalDark": 20,
		},
		"static_bodies": 229,
		"collision_shapes": 229,
		"col_nodes": 159,
		"colonly_nodes": 70,
	},
}

const FACADE_TEXTURE_STEMS := {
	"M_Facade_ConcreteNeutral": "concrete_neutral",
	"M_Facade_ConcreteWarm": "concrete_warm",
	"M_Facade_MetalDark": "metal_dark",
	"M_Facade_MetalBlueGray": "metal_bluegray",
	"M_Facade_DoorDark": "door_dark",
	"M_Facade_GlassDark": "glass_dark",
}

## Glas nutzt im aktuellen Stand bewusst keine Normal-Map.
const FACADE_WITHOUT_NORMAL := {
	"M_Facade_GlassDark": true,
}

const MIN_TEXTURE_SIZE := 512


func _initialize() -> void:
	var all: Dictionary = {}
	var all_ok := true
	for lvl in ["L1", "L2"]:
		var res: Dictionary = _audit_level(lvl)
		all[lvl] = res
		if not bool(res["ok"]):
			all_ok = false
	print("FACADE_AUDIT", JSON.stringify(all))
	for lvl in ["L1", "L2"]:
		print("FACADE_AUDIT_LEVEL ", JSON.stringify(all[lvl]))
	print("FACADE_AUDIT_RESULT: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)


func _audit_level(lvl: String) -> Dictionary:
	var idx: int = 1 if lvl == "L1" else 2
	var exp: Dictionary = EXPECTED[lvl]
	var scene: Node = (load("res://scenes/level_%d.tscn" % idx) as PackedScene).instantiate()
	var map: Node = scene.get_node("EchoCart_" + lvl)

	var mesh_instances := 0
	var surfaces := 0
	var missing_materials := 0
	var missing_mesh_resources := 0
	var material_counts: Dictionary = {}
	var facade_counts: Dictionary = {}
	var facade_surface_count := 0
	var static_bodies := 0
	var collision_shapes := 0
	var collision_bodies_with_visual := 0
	var collision_bodies_without_visual := 0
	var unusual_collision_bodies := 0
	var bad_art_names := 0
	var bike_or_shelf_names := 0
	var legacy_facade_refs := 0

	var fctx: Dictionary = {
		"lvl": lvl,
		"material_errors": 0,
		"texture_errors": 0,
		"setting_errors": 0,
		"uv_missing": 0,
		"uv_nonfinite": 0,
		"uv_tiled": 0,
		"albedo_paths": {},
		"normal_paths": {},
		"material_info": {},
		"sample_errors": [],
	}

	var stack: Array[Node] = [map]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var nm: String = str(n.name)
		if nm.find("Floor3D_Art_") >= 0:
			bad_art_names += 1
		if nm.find("Bike") >= 0 or nm.find("Shelf") >= 0:
			bike_or_shelf_names += 1

		if n is StaticBody3D:
			static_bodies += 1
			var body := n as StaticBody3D
			var parent: Node = body.get_parent()
			# Godot entfernt beim Import das Suffix: ehemalige -col-Nodes sind
			# StaticBody3D-Kinder ihres sichtbaren MeshInstance3D, ehemalige
			# -colonly-Nodes haengen an einem reinen Node3D ohne Mesh.
			if parent is MeshInstance3D:
				collision_bodies_with_visual += 1
			else:
				collision_bodies_without_visual += 1
			if body.get_child_count() != 1 or not (body.get_child(0) is CollisionShape3D):
				unusual_collision_bodies += 1

		if n is CollisionShape3D:
			collision_shapes += 1

		if n is MeshInstance3D:
			mesh_instances += 1
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				missing_mesh_resources += 1
			else:
				var mesh: Mesh = mi.mesh
				var surf_count: int = mesh.get_surface_count()
				surfaces += surf_count
				for si in range(surf_count):
					var mat: Material = mi.get_active_material(si)
					if mat == null:
						missing_materials += 1
						continue
					var mn: String = mat.resource_name
					if mn.is_empty():
						mn = "<unnamed:" + mat.get_class() + ">"
					material_counts[mn] = int(material_counts.get(mn, 0)) + 1
					var lower_name: String = mn.to_lower()
					if lower_name.find("facade_panel") >= 0 or lower_name.find("facade_damage") >= 0:
						legacy_facade_refs += 1
					if mn.begins_with("M_Facade_"):
						facade_surface_count += 1
						facade_counts[mn] = int(facade_counts.get(mn, 0)) + 1
						_audit_facade_surface(mn, mat, mesh, si, nm, fctx)

		for child in n.get_children():
			stack.append(child)

	var glb_info: Dictionary = _read_glb_info(lvl)
	var glb_legacy_refs: int = int(glb_info.get("legacy_refs", 0))
	legacy_facade_refs += glb_legacy_refs

	var facade_textures_total: int = int(fctx["albedo_paths"].size()) + int(fctx["normal_paths"].size())
	var albedo_list: Array = fctx["albedo_paths"].keys()
	albedo_list.sort()
	var normal_list: Array = fctx["normal_paths"].keys()
	normal_list.sort()

	var errors: Array[String] = []
	_check_eq(errors, "mesh_instances", mesh_instances, int(exp["mesh_instances"]))
	_check_eq(errors, "surfaces", surfaces, int(exp["surfaces"]))
	_check_eq(errors, "missing_materials", missing_materials, 0)
	_check_eq(errors, "missing_mesh_resources", missing_mesh_resources, 0)
	_check_eq(errors, "facade_surfaces", facade_surface_count, int(exp["facade_surfaces"]))
	if facade_counts != exp["facade_materials"]:
		errors.append("facade_materials expected=%s actual=%s" % [JSON.stringify(exp["facade_materials"]), JSON.stringify(facade_counts)])
	_check_eq(errors, "facade_materials_used", facade_counts.size(), exp["facade_materials"].size())
	_check_eq(errors, "facade_textures", facade_textures_total, int(exp["facade_textures"]))
	_check_eq(errors, "facade_material_errors", int(fctx["material_errors"]), 0)
	_check_eq(errors, "facade_texture_errors", int(fctx["texture_errors"]), 0)
	_check_eq(errors, "facade_setting_errors", int(fctx["setting_errors"]), 0)
	_check_eq(errors, "facade_uv_missing", int(fctx["uv_missing"]), 0)
	_check_eq(errors, "facade_uv_nonfinite", int(fctx["uv_nonfinite"]), 0)
	_check_eq(errors, "facade_uv_tiled", int(fctx["uv_tiled"]), int(exp["facade_surfaces"]))
	_check_eq(errors, "legacy_facade_refs", legacy_facade_refs, 0)
	_check_eq(errors, "static_bodies", static_bodies, int(exp["static_bodies"]))
	_check_eq(errors, "collision_shapes", collision_shapes, int(exp["collision_shapes"]))
	_check_eq(errors, "unusual_collision_bodies", unusual_collision_bodies, 0)
	_check_eq(errors, "collision_bodies_with_visual", collision_bodies_with_visual, int(exp["col_nodes"]))
	_check_eq(errors, "collision_bodies_without_visual", collision_bodies_without_visual, int(exp["colonly_nodes"]))
	_check_eq(errors, "glb_parse_ok", 1 if bool(glb_info.get("ok", false)) else 0, 1)
	_check_eq(errors, "glb_col_nodes", int(glb_info.get("col_nodes", -1)), int(exp["col_nodes"]))
	_check_eq(errors, "glb_colonly_nodes", int(glb_info.get("colonly_nodes", -1)), int(exp["colonly_nodes"]))
	_check_eq(errors, "glb_meshes", int(glb_info.get("meshes", -1)), int(exp["glb_meshes"]))
	_check_eq(errors, "glb_facade_materials", int(glb_info.get("facade_materials", -1)), exp["facade_materials"].size())
	_check_eq(errors, "glb_legacy_facade_refs", glb_legacy_refs, 0)
	_check_eq(errors, "bad_art_names", bad_art_names, 0)
	_check_eq(errors, "bike_or_shelf_names", bike_or_shelf_names, 0)
	# Laufzeit-Kollisionsstruktur und GLB-Suffixe muessen exakt zusammenpassen.
	_check_eq(errors, "runtime_vs_glb_col", collision_bodies_with_visual, int(glb_info.get("col_nodes", -1)))
	_check_eq(errors, "runtime_vs_glb_colonly", collision_bodies_without_visual, int(glb_info.get("colonly_nodes", -1)))

	scene.free()

	return {
		"lvl": lvl,
		"ok": errors.is_empty(),
		"errors": errors,
		"mesh_instances": mesh_instances,
		"surfaces": surfaces,
		"missing_materials": missing_materials,
		"missing_mesh_resources": missing_mesh_resources,
		"facade_surfaces": facade_surface_count,
		"facade_materials": facade_counts,
		"facade_material_details": fctx["material_info"],
		"facade_textures": {
			"albedo": albedo_list,
			"normal": normal_list,
			"count": facade_textures_total,
		},
		"facade_material_errors": int(fctx["material_errors"]),
		"facade_texture_errors": int(fctx["texture_errors"]),
		"facade_setting_errors": int(fctx["setting_errors"]),
		"facade_uv_missing": int(fctx["uv_missing"]),
		"facade_uv_nonfinite": int(fctx["uv_nonfinite"]),
		"facade_uv_tiled": int(fctx["uv_tiled"]),
		"facade_sample_errors": fctx["sample_errors"],
		"legacy_facade_refs": legacy_facade_refs,
		"collisions": {
			"static_bodies": static_bodies,
			"collision_shapes": collision_shapes,
			"with_visual_mesh": collision_bodies_with_visual,
			"without_visual_mesh": collision_bodies_without_visual,
			"unusual_bodies": unusual_collision_bodies,
			"glb_col_nodes": int(glb_info.get("col_nodes", -1)),
			"glb_colonly_nodes": int(glb_info.get("colonly_nodes", -1)),
		},
		"glb": glb_info,
		"bad_art_names": bad_art_names,
		"bike_or_shelf_names": bike_or_shelf_names,
	}


func _audit_facade_surface(mn: String, mat: Material, mesh: Mesh, si: int, mesh_name: String, ctx: Dictionary) -> void:
	var stem: String = str(FACADE_TEXTURE_STEMS.get(mn, ""))
	if stem.is_empty():
		ctx["material_errors"] = int(ctx["material_errors"]) + 1
		_sample_error(ctx, "unbekanntes Fassadenmaterial %s an %s" % [mn, mesh_name])
		return
	var bm := mat as BaseMaterial3D
	if bm == null:
		ctx["material_errors"] = int(ctx["material_errors"]) + 1
		_sample_error(ctx, "%s an %s ist kein BaseMaterial3D (%s)" % [mn, mesh_name, mat.get_class()])
		return

	var albedo: Texture2D = bm.albedo_texture
	var normal: Texture2D = bm.normal_texture
	var need_normal: bool = not FACADE_WITHOUT_NORMAL.has(mn)
	var albedo_ok: bool = _facade_texture_ok(albedo, stem, false, ctx)
	var normal_ok := true
	if need_normal:
		normal_ok = bm.normal_enabled and _facade_texture_ok(normal, stem, true, ctx)
	elif normal != null:
		# Falls Glas doch eine Normal-Map traegt, wird sie nur erfasst, nicht gefordert.
		var optional_path: String = normal.resource_path
		if not optional_path.is_empty():
			ctx["normal_paths"][optional_path] = true

	if not albedo_ok or not normal_ok:
		ctx["texture_errors"] = int(ctx["texture_errors"]) + 1
		_sample_error(ctx, "Textur/Normal ungueltig an %s (%s), albedo=%s normal=%s" % [mesh_name, mn, albedo_ok, normal_ok])

	var settings_ok: bool = (
		bm.cull_mode == BaseMaterial3D.CULL_DISABLED
		and bm.texture_repeat
		and bm.uv1_scale.is_equal_approx(Vector3.ONE)
		and bm.albedo_color.is_equal_approx(Color.WHITE)
		and bm.metallic >= 0.0 and bm.metallic <= 1.0
		and bm.roughness >= 0.0 and bm.roughness <= 1.0
	)
	if not settings_ok:
		ctx["setting_errors"] = int(ctx["setting_errors"]) + 1
		_sample_error(ctx, "Materialeinstellungen unerwartet an %s (%s): cull=%d repeat=%s uv1=%s color=%s metal=%.2f rough=%.2f" % [
			mesh_name, mn, bm.cull_mode, bm.texture_repeat, str(bm.uv1_scale), str(bm.albedo_color), bm.metallic, bm.roughness])

	var info: Dictionary = ctx["material_info"]
	if not info.has(mn):
		info[mn] = {
			"class": bm.get_class(),
			"albedo": albedo.resource_path.get_file() if albedo != null else "",
			"normal": normal.resource_path.get_file() if need_normal and normal != null else "",
			"albedo_size": [albedo.get_width(), albedo.get_height()] if albedo != null else [],
			"normal_size": [normal.get_width(), normal.get_height()] if need_normal and normal != null else [],
			"metallic": snappedf(bm.metallic, 0.001),
			"roughness": snappedf(bm.roughness, 0.001),
			"double_sided": bm.cull_mode == BaseMaterial3D.CULL_DISABLED,
		}

	var arrays: Array = mesh.surface_get_arrays(si)
	var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
	if uvs == null:
		ctx["uv_missing"] = int(ctx["uv_missing"]) + 1
		_sample_error(ctx, "UV fehlt an %s (%s)" % [mesh_name, mn])
		return
	var uv_array: PackedVector2Array = uvs
	if uv_array.size() == 0:
		ctx["uv_missing"] = int(ctx["uv_missing"]) + 1
		_sample_error(ctx, "UV leer an %s (%s)" % [mesh_name, mn])
		return
	var finite := true
	var tiled := false
	for uv in uv_array:
		if not is_finite(uv.x) or not is_finite(uv.y):
			finite = false
			break
		if uv.x < -0.001 or uv.x > 1.001 or uv.y < -0.001 or uv.y > 1.001:
			tiled = true
	if not finite:
		ctx["uv_nonfinite"] = int(ctx["uv_nonfinite"]) + 1
		_sample_error(ctx, "nicht-finite UV an %s (%s)" % [mesh_name, mn])
	if tiled:
		ctx["uv_tiled"] = int(ctx["uv_tiled"]) + 1


func _facade_texture_ok(tex: Texture2D, stem: String, is_normal: bool, ctx: Dictionary) -> bool:
	if tex == null:
		return false
	var suffix := "_nor.png" if is_normal else ".png"
	var expected_suffix := "art_facade_%s%s" % [stem, suffix]
	var path: String = tex.resource_path
	var fname: String = path.get_file()
	var ok := true
	if not fname.ends_with(expected_suffix):
		ok = false
	if path.is_empty() or not FileAccess.file_exists(path):
		ok = false
	if tex.get_width() < MIN_TEXTURE_SIZE or tex.get_height() < MIN_TEXTURE_SIZE:
		ok = false
	var lower_name: String = fname.to_lower()
	if lower_name.find("facade_panel") >= 0 or lower_name.find("facade_damage") >= 0:
		ok = false
		ctx["legacy_texture_refs"] = int(ctx.get("legacy_texture_refs", 0)) + 1
	if not path.is_empty():
		if is_normal:
			ctx["normal_paths"][path] = true
		else:
			ctx["albedo_paths"][path] = true
	return ok


func _sample_error(ctx: Dictionary, msg: String) -> void:
	var samples: Array = ctx["sample_errors"]
	if samples.size() < 12:
		samples.append(msg)


func _read_glb_info(lvl: String) -> Dictionary:
	var info: Dictionary = {
		"ok": false,
		"path": "res://assets/maps/EchoCart_%s.glb" % lvl,
		"col_nodes": -1,
		"colonly_nodes": -1,
		"meshes": -1,
		"facade_materials": -1,
		"legacy_refs": -1,
	}
	var path: String = str(info["path"])
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return info
	f.get_buffer(12) # magic + version + total length
	var chunk_len: int = f.get_32()
	var chunk_type: int = f.get_32()
	if chunk_type != 0x4E4F534A or chunk_len <= 0 or f.get_length() < 20 + chunk_len:
		return info
	var txt: String = f.get_buffer(chunk_len).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return info
	var doc: Dictionary = parsed
	var col_nodes := 0
	var colonly_nodes := 0
	var nodes: Array = doc.get("nodes", [])
	for node in nodes:
		if not (node is Dictionary):
			continue
		var nm: String = str((node as Dictionary).get("name", ""))
		if nm.ends_with("-col"):
			col_nodes += 1
		elif nm.ends_with("-colonly"):
			colonly_nodes += 1
	var facade_mats := 0
	var legacy_refs := 0
	for mat in doc.get("materials", []):
		if not (mat is Dictionary):
			continue
		var m: Dictionary = mat
		var mn: String = str(m.get("name", ""))
		if mn.begins_with("M_Facade_"):
			facade_mats += 1
		var low: String = mn.to_lower()
		if low.find("facade_panel") >= 0 or low.find("facade_damage") >= 0:
			legacy_refs += 1
	for img in doc.get("images", []):
		if not (img is Dictionary):
			continue
		var iname: String = str((img as Dictionary).get("name", "")).to_lower()
		if iname.find("facade_panel") >= 0 or iname.find("facade_damage") >= 0:
			legacy_refs += 1
	info["ok"] = true
	info["col_nodes"] = col_nodes
	info["colonly_nodes"] = colonly_nodes
	info["meshes"] = (doc.get("meshes", []) as Array).size()
	info["facade_materials"] = facade_mats
	info["legacy_refs"] = legacy_refs
	return info


func _check_eq(errors: Array[String], label: String, actual: int, expected: int) -> void:
	if actual != expected:
		errors.append("%s expected=%d actual=%d" % [label, expected, actual])
