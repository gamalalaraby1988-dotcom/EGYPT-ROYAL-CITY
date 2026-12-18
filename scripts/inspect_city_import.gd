extends SceneTree

const ROAD_TERMS := ["road", "street", "asphalt", "highway", "lane", "sidewalk", "curb", "pavement", "roadway"]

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
	var report := {"nodes": 0, "meshes": 0, "materials": 0, "road_named_meshes": 0}
	_scan(instance, report, "")
	print("CITY_IMPORT_RESULT=PASS")
	print("Imported root: ", instance.name)
	print("Imported nodes: ", report.nodes)
	print("Mesh instances: ", report.meshes)
	print("Surface materials: ", report.materials)
	print("Road-related named mesh count: ", report.road_named_meshes)
	instance.free()
	quit(0)

func _scan(node: Node, report: Dictionary, parent_path: String) -> void:
	report.nodes += 1
	var node_path := parent_path + "/" + str(node.name)
	if node is MeshInstance3D:
		report.meshes += 1
		var mesh_instance := node as MeshInstance3D
		var surface_count := 0
		if mesh_instance.mesh != null:
			surface_count = mesh_instance.mesh.get_surface_count()
			for surface in range(surface_count):
				if mesh_instance.get_active_material(surface) != null:
					report.materials += 1
		var lower_name := node_path.to_lower()
		var is_road_related := false
		for term in ROAD_TERMS:
			if lower_name.contains(term):
				is_road_related = true
				break
		if is_road_related:
			report.road_named_meshes += 1
			print("ROAD_CANDIDATE: ", node_path, " | surfaces=", surface_count)
		else:
			print("MESH_NODE: ", node_path, " | surfaces=", surface_count)
	for child in node.get_children():
		_scan(child, report, node_path)
