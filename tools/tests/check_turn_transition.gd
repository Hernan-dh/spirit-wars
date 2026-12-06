extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	var jade := controller.units[0]
	var ember := controller.units[1]
	var hud := scene.get_node("CourtyardLabels")
	ember.special_cooldown_remaining = 1
	ember.action_used = true
	ember.warded = true
	controller.select_unit(jade)
	controller._pending_clicks.append(Vector2(500,500))
	controller.end_turn()
	var transition = controller._turn_transition
	assert(controller.active_team == PlaceholderUnit.Team.EMBER and controller.turn_number == 2)
	assert(controller.animating and transition._overlay.visible)
	assert(transition._title.text == "EMBER'S TURN")
	assert(controller.selected_unit == null and controller._pending_clicks.is_empty())
	assert(ember.special_cooldown_remaining == 0 and not ember.action_used and not ember.warded)
	assert(hud.end_turn_button.disabled)
	assert(not controller.can_act(ember))
	assert(not controller.try_attack(ember, jade))
	controller.select_unit(ember)
	assert(controller.selected_unit == null)
	controller.end_turn()
	assert(controller.turn_number == 2)
	await create_timer(.23).timeout
	assert(transition._overlay.visible and transition._overlay.modulate.a > .9)
	while controller.animating:
		await process_frame
	assert(not transition._overlay.visible)
	assert(not hud.end_turn_button.disabled and controller.can_act(ember))
	assert(controller.feedback.contains("Ember's turn"))
	controller.end_turn()
	assert(transition._title.text == "JADE'S TURN" and controller.turn_number == 3)
	while controller.animating:
		await process_frame
	assert(controller.can_act(jade))
	controller.battle_over = true
	controller.end_turn()
	assert(controller.turn_number == 3 and not transition._overlay.visible)
	print("Both team handoffs, visible banners, input lock, click cleanup, single turn advancement, cooldowns, and battle-over guard verified")
	quit()
