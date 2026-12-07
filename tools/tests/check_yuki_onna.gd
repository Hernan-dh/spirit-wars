extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var caster := controller.units[14]
	var target := controller.units[7]
	var second := controller.units[1]
	var ally := controller.units[2]
	var walker := controller.units[3]
	for pair in [[caster,Vector2i(7,9)],[target,Vector2i(9,9)],[second,Vector2i(10,9)],[ally,Vector2i(9,10)],[walker,Vector2i(11,8)]]:
		controller.unit_tiles[pair[0]] = pair[1]
		pair[0].global_position = controller.tile_position(pair[1])
	var cells := controller.combat_rules.affected_cells(caster,target)
	assert(cells == [Vector2i(9,9),Vector2i(10,9),Vector2i(11,9)])
	var victims := controller.combat_rules.affected_units(caster,target)
	assert(target in victims and second in victims and ally not in victims)
	var hp := target.health
	assert(controller.try_action(caster,target,controller.Action.SPECIAL))
	assert(not target.frozen and controller.frost_field.cells.is_empty())
	while controller.animating:
		await process_frame
	assert(target.frozen and second.frozen and not ally.frozen)
	assert(target.health == hp and caster.special_cooldown_remaining == 1)
	assert(controller.frost_field.cells.size() == 3)
	assert(target._status_manifestations._frozen.visible)
	assert(Vector2i(11,9) in controller.available_moves(ally))
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(controller.can_use_action(target) and controller.available_moves(target).is_empty())
	controller.select_unit(target)
	assert(scene.get_node("CourtyardLabels").selection_label.text.contains("Frozen"))
	assert(scene.get_node("CourtyardLabels").actions_label.text.contains("frozen"))
	assert(Vector2i(11,9) not in controller.available_moves(walker))
	assert(controller.frost_field.cells.size() == 3)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not target.frozen and not second.frozen)
	assert(not target._status_manifestations._frozen.visible)
	assert(controller.frost_field.cells.is_empty())
	print("Yuki-onna footprint, impact timing, ally safety, frozen movement, attacks, terrain expiry, and thaw visuals verified")
	quit()
