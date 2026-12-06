extends SceneTree

func _initialize() -> void:
	call_deferred("_check_binding_seal")

func _check_binding_seal() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	var controller := scene.get_node("Skirmish") as SkirmishController
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	var exorcist: TalismanExorcist
	var target: TalismanExorcist
	for unit in controller.units:
		if unit is TalismanExorcist:
			if unit.team == PlaceholderUnit.Team.JADE:
				exorcist = unit
			else:
				target = unit
	assert(exorcist != null and target != null)
	assert(not exorcist.get_node("ExorcistVisual/BodyRig/Hat").get_children().is_empty())

	var special := SkirmishController.Action.SPECIAL
	target.warded = true
	assert(target in controller.available_targets(exorcist, special))
	assert(controller.try_action(exorcist, target, special))
	while controller.animating:
		await process_frame
	assert(target.bound and not target.warded and target.health == target.max_health)
	assert(target.get_node("Badge").text.ends_with(" B"))
	exorcist.action_used = false
	assert(target not in controller.available_targets(exorcist, special))

	controller.end_turn()
	while controller.animating:
		await process_frame
	controller.select_unit(target)
	var hud := scene.get_node("CourtyardLabels")
	assert(hud.selection_label.text.contains("Bound"))
	assert(controller.available_moves(target).is_empty())
	assert(controller.can_use_action(target))
	assert(controller.try_attack(target, exorcist))
	while controller.animating:
		await process_frame
	assert(exorcist.health == exorcist.max_health - controller.tuning.attack_damage)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not target.bound)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not controller.available_moves(target).is_empty())
	print("Exorcist deployment, Binding Seal, Talisman Bolt, and status UI verified")
	quit()
