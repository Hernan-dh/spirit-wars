extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var lantern := controller.units[0]
	var enemy := controller.units[7]
	var dragon := controller.units[11]
	var hud := scene.get_node("CourtyardLabels")
	var special := controller.Action.SPECIAL
	for i in controller.units.size():
		assert(controller.units[i].special_cooldown_turns == 1)
		assert(controller.units[i].special_cooldown_remaining == 0)
	controller.select_unit(lantern)
	assert(hud.ability_button.text.ends_with("Ready") and not hud.ability_button.disabled)
	assert(controller.aim_selected_action(special))
	assert(controller.aim_selected_action(special))
	assert(lantern.special_cooldown_remaining == 0 and not lantern.action_used)
	assert(not controller.try_action(lantern, controller.units[2], special))
	assert(lantern.special_cooldown_remaining == 0 and not lantern.action_used)
	assert(controller.try_action(lantern, enemy, special))
	assert(lantern.special_cooldown_remaining == 1)
	while controller.animating:
		await process_frame
	lantern.reset_actions()
	assert(not controller.can_use_action(lantern, special))
	assert(controller.can_use_action(lantern, controller.Action.BASIC))
	assert(controller.available_targets(lantern, special).is_empty())
	assert(not controller.try_action(lantern, enemy, special))
	assert(not lantern.action_used and lantern.special_cooldown_remaining == 1)
	controller.select_unit(lantern)
	assert(hud.ability_button.disabled and hud.ability_button.text.contains("1 turn"))
	assert(not hud.attack_button.disabled)
	assert(controller.units[2].special_cooldown_remaining == 0)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(lantern.special_cooldown_remaining == 1)
	assert(controller.try_action(dragon, controller.units[4], special))
	while controller.animating:
		await process_frame
	assert(dragon.special_cooldown_remaining == 1)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(lantern.special_cooldown_remaining == 0 and dragon.special_cooldown_remaining == 1)
	controller.select_unit(lantern)
	assert(not hud.ability_button.disabled and hud.ability_button.text.ends_with("Ready"))
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(lantern.special_cooldown_remaining == 0 and dragon.special_cooldown_remaining == 0)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(lantern.special_cooldown_remaining == 0 and dragon.special_cooldown_remaining == 0)
	controller.select_unit(lantern)
	assert(controller.can_use_action(lantern, special))
	assert(hud.ability_button.text.ends_with("Ready") and not hud.ability_button.disabled)
	controller.battle_over = true
	controller.restart_encounter()
	await scene_changed
	controller = current_scene.get_node("Skirmish")
	for unit in controller.units:
		assert(unit.special_cooldown_remaining == 0)
	while controller.animating:
		await process_frame
	print("Per-unit cooldowns, invalid/cancelled targeting, basic attacks, team-specific ticking, UI availability, and restart verified")
	quit()
