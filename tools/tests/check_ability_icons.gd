extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	var hud := scene.get_node("CourtyardLabels")
	var paths: Array[String] = []
	for unit in controller.units:
		if unit.team != PlaceholderUnit.Team.JADE:
			continue
		controller.select_unit(unit)
		assert(hud.attack_button.icon == unit.basic_attack_icon)
		assert(hud.ability_button.icon == unit.special_ability_icon)
		assert(hud.attack_button.text.contains(unit.basic_attack_name()))
		assert(hud.ability_button.text.contains(unit.ability_name()))
		for icon: Texture2D in [unit.basic_attack_icon, unit.special_ability_icon]:
			assert(icon != null and icon.get_width() == 64 and icon.get_height() == 64)
			assert(icon.resource_path not in paths)
			paths.append(icon.resource_path)
		var special_icon: Texture2D = hud.ability_button.icon
		assert(controller.aim_selected_action(controller.Action.SPECIAL))
		assert(hud.ability_button.icon == special_icon and hud.ability_button.text.begins_with("Cancel"))
		controller.aim_selected_action(controller.Action.SPECIAL)
		unit.special_cooldown_remaining = 1
		controller.select_unit(unit)
		assert(hud.ability_button.disabled and hud.ability_button.icon == special_icon)
		assert(hud.ability_button.text.contains("Recharges in 1 turn"))
		unit.special_cooldown_remaining = 0
	assert(paths.size() == 14)
	controller.select_unit(null)
	assert(hud.attack_button.icon == null and hud.ability_button.icon == null)
	print("All fourteen unique ability icons, unit selection, targeting, cooldown states, and deselection verified")
	quit()
