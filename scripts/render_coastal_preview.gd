extends SceneTree

func _initialize() -> void:
	call_deferred("_render")

func _render() -> void:
	var packed := load("res://scenes/coastal_ocean_test.tscn") as PackedScene
	if packed == null:
		push_error("Could not load coastal ocean test scene")
		quit(1)
		return
	var root := packed.instantiate() as Node3D
	get_root().add_child(root)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.76, 0.87)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.82, 0.86, 0.9)
	env.ambient_light_energy = 0.9
	world.environment = env
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.2
	root.add_child(sun)
	var camera := Camera3D.new()
	camera.position = Vector3(48.0, 43.0, -54.0)
	camera.fov = 48.0
	camera.far = 700.0
	camera.current = true
	root.add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 66.0), Vector3.UP)
	await process_frame
	await process_frame
	await create_timer(1.5).timeout
	var img := get_root().get_texture().get_image()
	var err := img.save_png("res://coastal_ocean_preview.png")
	if err != OK:
		push_error("Failed to save coastal preview: %s" % err)
		quit(1)
		return
	print("COASTAL_PREVIEW_SAVED=res://coastal_ocean_preview.png")
	quit(0)
