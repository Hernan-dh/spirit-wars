extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func cast(controller: SkirmishController, unit: PlaceholderUnit, target: PlaceholderUnit) -> void:
	unit.reset_actions()
	unit.special_cooldown_remaining = 0
	assert(controller.try_action(unit, target, controller.Action.SPECIAL))
	while controller.animating:
		await process_frame

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	var controller := scene.get_node("Skirmish") as SkirmishController
	while controller.animating:
		await process_frame
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var naga := controller.units[6]
	var lantern := controller.units[0]
	var kitsune := controller.units[2]
	var guardian := controller.units[4]
	var dragon := controller.units[10]
	var target := controller.units[7]
	var secondary := controller.units[1]
	for pair in [[target, Vector2i(9,9)], [secondary, Vector2i(10,9)], [kitsune, Vector2i(9,10)]]:
		controller.unit_tiles[pair[0]] = pair[1]
		pair[0].global_position = controller.tile_position(pair[1])
	secondary.warded = true
	await cast(controller, naga, target)
	assert(target.miasma and not secondary.miasma)
	assert(secondary.health == secondary.max_health and not secondary.warded)
	assert(target._status_manifestations._miasma.visible)
	await cast(controller, kitsune, target)
	assert(target.marked)
	var victims := controller.combat_rules.affected_units(lantern, target)
	assert(target in victims and secondary in victims and kitsune not in victims)
	var cells := controller.combat_rules.affected_cells(lantern, target)
	assert(cells.size() >= 7)
	assert(controller.combat_rules.reaction_hint(lantern, target).contains("Combustion"))
	assert(controller.combat_rules.reaction_hint(lantern, target).contains("Mirage Resonance"))
	var hp := target.health
	var secondary_hp := secondary.health
	await cast(controller, lantern, target)
	assert(target.health == hp - controller.tuning.attack_damage - controller.tuning.reaction_bonus - controller.tuning.mark_bonus)
	assert(secondary.health == secondary_hp - controller.tuning.attack_damage)
	assert(not target.miasma and not target.marked)
	assert(not target._status_manifestations._miasma.visible)
	assert(controller.feedback.contains("Combustion") and controller.feedback.contains("Mirage Resonance"))
	assert(kitsune.health == kitsune.max_health)
	# Clear occupied cells and set up a fresh coating for the storm reaction.
	target.health = target.max_health
	secondary.health = secondary.max_health
	await cast(controller, naga, target)
	hp = target.health
	assert(target.miasma)
	assert(controller.combat_rules.reaction_hint(dragon, target).contains("Storm Surge"))
	await cast(controller, dragon, target)
	assert(target.health == hp - controller.tuning.attack_damage - controller.tuning.reaction_bonus)
	assert(not target.miasma)
	assert(controller.feedback.contains("Storm Surge"))
	# Cleanse a coated ally, including when a ward is already present.
	kitsune.miasma = true
	kitsune.warded = true
	assert(kitsune in controller.available_targets(guardian, controller.Action.SPECIAL))
	await cast(controller, guardian, kitsune)
	assert(not kitsune.miasma and kitsune.warded)
	target.miasma = true
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(target.miasma)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not target.miasma and not target._status_manifestations._miasma.visible)
	print("Combustion splash, storm surge, Mirage Resonance, ward protection, purification, previews, and expiry verified")
	quit()
