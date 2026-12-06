extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	var controller := scene.get_node("Skirmish") as SkirmishController
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	var caster: PlaceholderUnit = controller.units[10]
	var target: PlaceholderUnit = controller.units[1]
	var jump: PlaceholderUnit = controller.units[3]
	var ally: PlaceholderUnit = controller.units[2]
	controller.unit_tiles[target] = Vector2i(5,5)
	controller.unit_tiles[jump] = Vector2i(6,5)
	controller.unit_tiles[ally] = Vector2i(5,6)
	target.health = 1
	var jump_hp := jump.health
	var ally_hp := ally.health
	assert(controller.try_action(caster, target, SkirmishController.Action.SPECIAL))
	while controller.animating:
		await process_frame
	assert(not is_instance_valid(target))
	assert(jump.health == jump_hp - controller.tuning.attack_damage)
	assert(ally.health == ally_hp)
	assert(caster.action_used)
	print("Chain Lightning handles lethal hits, jumps once, and preserves allies")
	quit()
