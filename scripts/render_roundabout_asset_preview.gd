extends SceneTree

const ROUNDABOUT_SCENE := preload("res://assets/models/roundabout/roundabout.glb")

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var root := Node3D.new()
	root.name = "RoundaboutAssetPreview"
	get_root().add_child(root)

	var model := ROUNDABOUT_SCENE.instantiate() as Node3D
	model.name = "RoundaboutModel"
	root.add_child(model)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.52, 0.65, 0.75)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.84, 0.88)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	root.add_child(sun)

	var camera := Camera3D.new()
	camera.position = Vector3(78.0, 72.0, -88.0)
	camera.fov = 48.0
	camera.far = 500.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3.ZERO, Vector3.UP)

	await process_frame
	await process_frame
	await create_timer(1.0).timeout
	var image := get_root().get_texture().get_image()
	var error := image.save_png("res://roundabout_asset_preview.png")
	if error != OK:
		push_error("Could not save roundabout asset preview: %s" % error)
		quit(1)
		return
	print("ROUNDABOUT_ASSET_PREVIEW_SAVED=res://roundabout_asset_preview.png")
	quit(0)
