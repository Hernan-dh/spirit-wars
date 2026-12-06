extends SceneTree

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var scene = load("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	var controller = scene.get_node("Skirmish")
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	controller.tuning.attack_damage = 2
	controller.tuning.mark_bonus = 2
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	await process_frame
	var attacker = controller.units[0]
	var target = controller.units[7]
	assert(target in controller.available_targets(attacker))
	assert(controller.action_description(attacker, controller.Action.BASIC).contains("2 damage"))
	assert(controller.action_description(attacker, controller.Action.BASIC).contains("20 hexes"))
	var before: int = target.health
	target.marked = true
	assert(controller.try_attack(attacker, target))
	while controller.animating:
		await process_frame
	assert(target.health == maxi(0, before - 4))
	assert(not target.marked)
	var center := Vector3(0, 0, 0)
	var first: Array = controller._deployment_cells(center, 0, 1.0)
	controller.tuning.formation_spacing = 30.0
	var second: Array = controller._deployment_cells(center, 0, 1.0)
	assert(not first.is_empty() and not second.is_empty() and first[0] != second[0])
	print("Custom attack range, damage, mark bonus, descriptions, and formation verified")
	quit()

