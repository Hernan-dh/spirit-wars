extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	# World-space placement must work even when the encounter has an offset.
	scene.position = Vector3(7, 0, -4)
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var naga := controller.units[6] as ShadowNaga
	var target := controller.units[7]
	var secondary := controller.units[3]
	var ally := controller.units[2]
	for pair in [[target, Vector2i(9,9)], [secondary, Vector2i(10,9)], [ally, Vector2i(9,10)]]:
		controller.unit_tiles[pair[0]] = pair[1]
		pair[0].global_position = controller.tile_position(pair[1])
	var point := target.global_position
	var primary_hp := target.health
	var secondary_hp := secondary.health
	var ally_hp := ally.health
	assert(controller.try_action(naga, target, controller.Action.SPECIAL))
	var saw_flight := false
	var saw_impact := false
	while controller.animating:
		var bolts := controller.find_children("MiasmaBolt*", "MeshInstance3D", false, false)
		var in_flight := bolts.any(func(bolt: MeshInstance3D) -> bool: return not bolt.is_queued_for_deletion())
		if in_flight:
			saw_flight = true
			assert(target.health == primary_hp and secondary.health == secondary_hp)
			assert(controller.find_children("MiasmaCloudBloom*", "Node3D", false, false).is_empty())
		if target.health < primary_hp:
			saw_impact = true
			assert(not in_flight)
			var blooms := controller.find_children("MiasmaCloudBloom*", "Node3D", false, false)
			assert(blooms.size() == 1)
			assert(blooms[0].global_position.is_equal_approx(point))
			assert(target.health == primary_hp - controller.tuning.attack_damage)
			assert(secondary.health == secondary_hp - controller.tuning.attack_damage)
			assert(ally.health == ally_hp)
		await process_frame
	assert(saw_flight and saw_impact)
	# Let the first cloud finish, then repeat with a lethal primary impact.
	await create_timer(1.8).timeout
	assert(controller.find_children("MiasmaCloud*", "Node3D", false, false).is_empty())
	naga.reset_actions()
	naga.special_cooldown_remaining = 0
	target.health = 1
	assert(controller.try_action(naga, target, controller.Action.SPECIAL))
	while controller.animating:
		await process_frame
	assert(not is_instance_valid(target))
	var blooms := controller.find_children("MiasmaCloudBloom*", "Node3D", false, false)
	assert(blooms.size() == 1 and blooms[0].global_position.is_equal_approx(point))
	await create_timer(1.8).timeout
	assert(controller.find_children("MiasmaCloud*", "Node3D", false, false).is_empty())
	assert(controller.find_children("MiasmaBolt*", "MeshInstance3D", false, false).is_empty())
	print("Miasma target positioning, final-projectile damage timing, splash synchronization, lethal hits, and cleanup verified")
	quit()
