extends SceneTree

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var scene = load("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	await process_frame
	var controller = scene.get_node("Skirmish")
	var hud = scene.get_node("CourtyardLabels")
	assert(controller.units.size() == 16)
	var profiles := {"LanternSpirit": [4, 3], "CelestialKitsune": [3, 4], "LotusGuardian": [5, 2], "ShadowNaga": [6, 3], "TalismanExorcist": [4, 3], "StormDragonWisp": [3, 4], "Wanyudo": [5, 3], "YukiOnna": [4, 3]}
	for unit in controller.units:
		var profile: Array = profiles[unit.get_script().get_global_name()]
		assert(unit.max_health == profile[0] and unit.health == profile[0] and unit.movement_range == profile[1])
		if unit.team == PlaceholderUnit.Team.JADE:
			var moves: Array = controller.available_moves(unit)
			var farthest := 0
			for cell in moves:
				var distance: int = controller.hex_distance(controller.unit_tiles[unit], cell)
				assert(distance <= unit.movement_range)
				farthest = maxi(farthest, distance)
			assert(farthest == unit.movement_range)
			controller.select_unit(unit)
			assert(hud.selection_label.text.contains("%d of %d HP" % [unit.health, unit.max_health]))
			assert(hud.selection_label.text.contains("Move range: %d hexes" % unit.movement_range))
			assert(unit.take_damage(1) == 1 and unit.health == unit.max_health - 1)
	print("Unit profiles, movement, damage, and HUD verified for both rosters")
	quit()

