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
	var caster := controller.units[12]
	var target := controller.units[7]
	var middle := controller.units[1]
	var ally := controller.units[2]
	for pair in [[caster,Vector2i(7,9)],[target,Vector2i(9,9)],[middle,Vector2i(8,9)],[ally,Vector2i(8,10)]]:
		controller.unit_tiles[pair[0]] = pair[1]
		pair[0].global_position = controller.tile_position(pair[1])
	target.miasma = true
	var victims := controller.combat_rules.affected_units(caster,target)
	assert(target in victims and middle in victims and ally not in victims)
	assert(Vector2i(8,9) in controller.combat_rules.affected_cells(caster,target))
	var hp := target.health
	var middle_hp := middle.health
	var ally_hp := ally.health
	assert(controller.try_action(caster,target,controller.Action.SPECIAL))
	assert(target.health == hp)
	while controller.animating:
		await process_frame
	assert(target.health == hp-controller.tuning.attack_damage-controller.tuning.reaction_bonus)
	assert(middle.health == middle_hp-controller.tuning.attack_damage and ally.health == ally_hp)
	assert(not target.miasma and caster.special_cooldown_remaining == 1)
	print("Wanyudo line footprint, enemy-only hits, fire reactions, timing, and cooldown verified")
	quit()
