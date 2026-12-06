extends SceneTree
## Run with Compatibility rendering and --fixed-fps 60 to test MultiMesh motion.

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This check requires graphical rendering for MultiMesh instance transforms.")
		quit(1)
		return
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var attacker := controller.units[0]
	var target := controller.units[1]
	var origin := target.global_transform
	var cell: Vector2i = controller.unit_tiles[target]
	var tile_transform: Transform3D = controller.tiles[cell].global_transform
	var rig_origin := target.motion_root.position
	var plant := MultiMeshInstance3D.new()
	var shared := MultiMesh.new()
	shared.transform_format = MultiMesh.TRANSFORM_3D
	shared.mesh = SphereMesh.new()
	shared.instance_count = 2
	plant.multimesh = shared
	scene.add_child(plant)
	var close := Transform3D(Basis.IDENTITY, target.global_position + Vector3(.4,0,.4))
	var far := Transform3D(Basis.IDENTITY, target.global_position + Vector3(8,0,8))
	shared.set_instance_transform(0, close)
	shared.set_instance_transform(1, far)
	controller._environment_impacts._plants.append(plant)
	var hp := target.health
	assert(controller.try_attack(attacker, target))
	while target.health == hp:
		await process_frame
	assert(target.global_transform == origin)
	assert(controller.unit_tiles[target] == cell)
	assert(target.motion_root.position != rig_origin)
	assert(target._hit_reaction._overlays.size() > 0)
	assert(plant.multimesh != shared)
	await create_timer(.07).timeout
	assert(plant.multimesh.get_instance_transform(0) != close)
	assert(plant.multimesh.get_instance_transform(1) == far)
	assert(shared.get_instance_transform(0) == close)
	# An overlapping impact must restore the initial transforms, not accumulate sway.
	controller._magic_impact(attacker, target)
	while controller.animating:
		await process_frame
	await create_timer(.9).timeout
	assert(target.motion_root.position.is_equal_approx(rig_origin))
	assert(target.global_transform == origin)
	assert(controller.tiles[cell].global_transform == tile_transform)
	assert(plant.multimesh.get_instance_transform(0) == close)
	for instance in target._hit_reaction._overlays:
		assert(instance.material_overlay == target._hit_reaction._overlays[instance])
	assert(controller._environment_impacts._sways.is_empty())
	for child in controller._environment_impacts.get_children():
		assert(not String(child.name).begins_with("MagicalImpact"))
	print("Hit recoil, overlay restoration, environmental sway, shared resource safety, overlapping impacts, and cleanup verified")
	quit()
