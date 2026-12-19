extends Node3D

## Procedural first-pass environment for EGYPT ROYAL CITY.
## All geometry is lightweight and generated at runtime; no external downloads required.

const CITY_SIZE := 220.0
const ROAD_WIDTH := 14.0
const ROAD_LENGTH := 190.0

func _ready() -> void:
	_build_sky()
	_build_lighting()
	_build_sea_and_ground()
	_build_roads()
	_build_sidewalks()
	_build_street_lights()
	_build_egyptian_columns()
	print("EGYPT ROYAL CITY: starter environment ready")


func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	return mat


func _mesh_instance(mesh: Mesh, material: Material, node_name: String, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	return instance


func _build_sky() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.42, 0.72)
	sky_material.sky_horizon_color = Color(0.72, 0.83, 0.91)
	sky_material.ground_bottom_color = Color(0.16, 0.20, 0.22)
	sky_material.ground_horizon_color = Color(0.58, 0.60, 0.57)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	environment.ambient_light_energy = 0.65
	var world_environment := WorldEnvironment.new()
	world_environment.name = "CityEnvironment"
	world_environment.environment = environment
	add_child(world_environment)


func _build_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.76)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)


func _build_sea_and_ground() -> void:
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(620.0, 620.0)
	var sea := _mesh_instance(sea_mesh, _material(Color(0.025, 0.29, 0.43), 0.28), "Sea", Vector3(0.0, -1.1, 0.0))
	add_child(sea)

	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(CITY_SIZE, CITY_SIZE)
	var ground := _mesh_instance(ground_mesh, _material(Color(0.78, 0.68, 0.49)), "CitySandGround", Vector3(0.0, -0.45, 0.0))
	add_child(ground)


func _build_roads() -> void:
	var asphalt := _material(Color(0.105, 0.12, 0.135), 0.96)
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(ROAD_WIDTH, 0.16, ROAD_LENGTH)
	add_child(_mesh_instance(road_mesh, asphalt, "MainRoadNorthSouth", Vector3(0.0, -0.02, 0.0)))

	var cross_mesh := BoxMesh.new()
	cross_mesh.size = Vector3(ROAD_LENGTH, 0.16, ROAD_WIDTH)
	add_child(_mesh_instance(cross_mesh, asphalt, "MainRoadEastWest", Vector3(0.0, -0.015, 0.0)))

	var yellow := _material(Color(1.0, 0.78, 0.08), 0.72)
	for z in range(-84, 85, 12):
		_add_box("YellowRoadMark", Vector3(0.22, 0.025, 5.0), Vector3(0.0, 0.075, float(z)), yellow)
	for x in range(-84, 85, 12):
		_add_box("YellowRoadMark", Vector3(5.0, 0.025, 0.22), Vector3(float(x), 0.08, 0.0), yellow)


func _build_sidewalks() -> void:
	var curb := _material(Color(0.78, 0.75, 0.67))
	var pavement := _material(Color(0.62, 0.59, 0.52))
	for side in [-1.0, 1.0]:
		var offset: float = side * (ROAD_WIDTH * 0.5 + 2.0)
		_add_box("SidewalkNorthSouth", Vector3(4.0, 0.28, ROAD_LENGTH), Vector3(offset, 0.06, 0.0), pavement)
		_add_box("CurbNorthSouth", Vector3(0.22, 0.34, ROAD_LENGTH), Vector3(side * (ROAD_WIDTH * 0.5 + 0.12), 0.09, 0.0), curb)
		_add_box("SidewalkEastWest", Vector3(ROAD_LENGTH, 0.28, 4.0), Vector3(0.0, 0.06, offset), pavement)
		_add_box("CurbEastWest", Vector3(ROAD_LENGTH, 0.34, 0.22), Vector3(0.0, 0.09, side * (ROAD_WIDTH * 0.5 + 0.12)), curb)


func _build_street_lights() -> void:
	var pole_mat := _material(Color(0.12, 0.13, 0.15), 0.55)
	var gold_mat := _material(Color(0.72, 0.48, 0.16), 0.42)
	for side in [-1.0, 1.0]:
		for z in range(-72, 73, 36):
			var x: float = side * 10.5
			_add_cylinder("StreetLightPole", 0.14, 6.0, Vector3(x, 3.0, float(z)), pole_mat)
			_add_box("StreetLightArm", Vector3(1.5, 0.12, 0.12), Vector3(x - side * 0.65, 5.8, float(z)), gold_mat)
			_add_box("StreetLightFixture", Vector3(0.7, 0.18, 0.38), Vector3(x - side * 1.35, 5.65, float(z)), _material(Color(1.0, 0.88, 0.56), 0.3))


func _build_egyptian_columns() -> void:
	var stone := _material(Color(0.83, 0.75, 0.58))
	var capital := _material(Color(0.72, 0.49, 0.19), 0.5)
	for side in [-1.0, 1.0]:
		for z in range(-60, 61, 30):
			var x: float = side * 18.0
			_add_cylinder("EgyptianStreetColumn", 0.72, 5.5, Vector3(x, 2.75, float(z)), stone, 12)
			_add_cylinder("ColumnGoldenCapital", 0.95, 0.45, Vector3(x, 5.55, float(z)), capital, 12)


func _add_box(node_name: String, size: Vector3, position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add_child(_mesh_instance(mesh, material, node_name, position))


func _add_cylinder(node_name: String, radius: float, height: float, position: Vector3, material: Material, radial_segments: int = 12) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = radial_segments
	add_child(_mesh_instance(mesh, material, node_name, position))
