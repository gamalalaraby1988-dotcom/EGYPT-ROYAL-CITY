# Re-run trigger: validate the corrected camera framing in the beach preview.
extends SceneTree

const MODEL_PATH := "res://assets/models/beach/beach-with-waves-strip.glb"

func _initialize() -> void:
    call_deferred("_render")

func _render() -> void:
    var packed := load(MODEL_PATH) as PackedScene
    if packed == null:
        push_error("Could not import beach GLB as PackedScene")
        quit(1)
        return
    var root := Node3D.new()
    root.name = "BeachAssetPreview"
    get_root().add_child(root)
    var model := packed.instantiate()
    root.add_child(model)

    await process_frame
    var bounds := _bounds_for(root)
    if bounds.size.length() < 0.01:
        push_error("Beach model has no visible mesh bounds")
        quit(1)
        return
    print("BEACH_AABB_POSITION=", bounds.position, " SIZE=", bounds.size)

    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.57, 0.76, 0.87)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.82, 0.86, 0.9)
    env.ambient_light_energy = 0.9
    world.environment = env
    root.add_child(world)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.25
    root.add_child(sun)

    var center := bounds.get_center()
    var span: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
    var camera := Camera3D.new()
    camera.position = center + Vector3(span * 0.9, span * 0.75, span * 1.25)
    camera.current = true
    camera.fov = 48.0
    camera.far = maxf(1000.0, span * 10.0)
    root.add_child(camera)
    camera.look_at(center, Vector3.UP)

    await process_frame
    await process_frame
    await create_timer(1.0).timeout
    var img := get_root().get_texture().get_image()
    var err := img.save_png("res://beach_asset_preview.png")
    if err != OK:
        push_error("Failed to save beach preview: %s" % err)
        quit(1)
        return
    print("BEACH_PREVIEW_SAVED=res://beach_asset_preview.png")
    quit(0)

func _bounds_for(node: Node) -> AABB:
    var found := false
    var total := AABB()
    if node is MeshInstance3D and node.mesh != null:
        total = node.global_transform * node.get_aabb()
        found = true
    for child in node.get_children():
        var child_bounds := _bounds_for(child)
        if child_bounds.size.length() > 0.0001:
            if found:
                total = total.merge(child_bounds)
            else:
                total = child_bounds
                found = true
    return total if found else AABB()
