extends SceneTree

func _initialize() -> void:
	var resource := load("res://assets/models/city/downtown_district.glb")
	if resource == null or not (resource is PackedScene):
		push_error("City GLB did not import as a PackedScene")
		quit(1)
		return
	var instance := (resource as PackedScene).instantiate()
	if instance == null:
		push_error("City GLB scene could not be instantiated")
		quit(1)
		return
	var counts := {"nodes": 0, "meshes": 0, "materials": 0}
	var bounds := AABB()
	_scan(instance, counts, bounds)
	print("CITY_IMPORT_RESULT=PASS")
	print("Imported root: ", instance.name)
	print("Imported nodes: ", counts.nodes)
	print("Mesh instances: ", counts.meshes)
	print("Surface materials: ", counts.materials)
	if counts.meshes == 0:
		push_error("Imported city contains no MeshInstance3D nodes")
		quit(1)
		return
	instance.free()
	quit(0)

func _scan(node: Node, counts: Dictionary, bounds: AABB) -> void:
	counts.nodes += 1
	if node is MeshInstance3D:
		counts.meshes += 1
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				if mesh_instance.get_active_material(surface) != null:
					counts.materials += 1
	for child in node.get_children():
		_scan(child, counts, bounds)
