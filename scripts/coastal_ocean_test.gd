extends Node3D

## Expanded beach-to-ocean integration test. Original GLB remains unchanged.
const BEACH_SCENE := preload("res://assets/models/beach/beach-with-waves-strip.glb")
const BEACH_STRIP_WIDTH := 24.0
const STRIP_COUNT := 12

func _ready() -> void:
	for index in range(STRIP_COUNT):
		var beach := BEACH_SCENE.instantiate() as Node3D
		beach.name = "BeachStrip_%02d" % index
		beach.position = Vector3((float(index) - float(STRIP_COUNT - 1) * 0.5) * BEACH_STRIP_WIDTH, 0.0, 0.0)
		add_child(beach)
	print("COASTAL_TEST_READY: %d beach strips joined to compatibility ocean" % STRIP_COUNT)
