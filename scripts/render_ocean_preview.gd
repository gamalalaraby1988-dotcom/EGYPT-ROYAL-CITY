extends SceneTree

func _initialize() -> void:
    call_deferred("_render_preview")

func _render_preview() -> void:
    var scene := load("res://scenes/coastal_ocean_test.tscn") as PackedScene
    var root := scene.instantiate()
    root.name = "OceanPreviewRoot"
    get_root().add_child(root)

    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.58, 0.76, 0.86)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.72, 0.82, 0.92)
    environment.ambient_light_energy = 0.8
    world.environment = environment
    root.add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    sun.light_energy = 1.15
    root.add_child(sun)

    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 27.0, 43.0)
    camera.look_at(Vector3(0.0, 0.0, 20.0), Vector3.UP)
    camera.current = true
    root.add_child(camera)

    await process_frame
    await process_frame
    await create_timer(1.0).timeout

    var image := get_root().get_texture().get_image()
    var err := image.save_png("res://ocean_preview.png")
    if err != OK:
        push_error("Could not save ocean preview: %s" % err)
        quit(1)
        return
    print("OCEAN_PREVIEW_SAVED=res://ocean_preview.png")
    quit(0)
