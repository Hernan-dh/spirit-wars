extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	var controller := scene.get_node("Skirmish") as SkirmishController
	var victim := controller.units[1]
	var cell: Vector2i = controller.unit_tiles[victim]

	victim.warded = true
	controller._damage_unit(victim, 99)
	assert(victim.health == 0 and victim.collision_layer == 0)
	assert(not victim.visible)
	assert(not controller.unit_tiles.values().has(cell))
	assert(victim not in controller.units)
	var effects := controller.get_children().filter(func(child): return String(child.name).begins_with("DefeatedSpirit"))
	assert(effects.size() == 1)
	var effect: Node3D = effects[0]
	assert(effect.get_child_count() > 32)
	assert(not effect._materials.is_empty())
	var material: ShaderMaterial = effect._materials[0]
	await create_timer(.4).timeout
	assert(not is_instance_valid(victim))
	assert(is_instance_valid(effect))
	assert(float(material.get_shader_parameter("progress")) > 0.0)
	await create_timer(1.0).timeout
	assert(not is_instance_valid(effect))
	print("Defeat pose survives pawn removal, releases the hex immediately, dissolves, and cleans itself up")
	quit()
