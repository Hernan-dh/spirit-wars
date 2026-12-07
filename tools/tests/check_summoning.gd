extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var controller := scene.get_node("Skirmish") as SkirmishController
	assert(controller.animating and controller.units.size() == 16)
	var unit := controller.units[0]
	assert(unit.summoning and not controller.can_act(unit))
	var turn := controller.turn_number
	controller.end_turn()
	assert(controller.turn_number == turn)
	await process_frame
	var effect := unit.get_node("SummoningSpirit")
	var records: Array = effect._saved.duplicate()
	assert(not records.is_empty())
	while controller.animating:
		await process_frame
	assert(not unit.summoning and controller.can_act(unit))
	assert(unit.get_node("Badge").visible)
	for record in records:
		var mesh: MeshInstance3D = record["instance"]
		assert(mesh.material_override == record["override"])
		for surface in record["surfaces"].size():
			assert(mesh.get_surface_override_material(surface) == record["surfaces"][surface])
	await process_frame
	assert(not unit.has_node("SummoningSpirit"))
	# A unit deployed after the opening receives the same entrance sequence.
	var cell: Vector2i = controller.available_moves(unit)[0]
	var newcomer := preload("res://scenes/units/lantern_spirit.tscn").instantiate()
	controller._deploy(newcomer, PlaceholderUnit.Team.JADE, 0, cell)
	assert(newcomer.summoning and not controller.can_act(newcomer))
	while newcomer.summoning:
		await process_frame
	assert(controller.can_act(newcomer))
	controller.battle_over = true
	controller.restart_encounter()
	await scene_changed
	controller = current_scene.get_node("Skirmish")
	assert(controller.animating)
	while controller.animating:
		await process_frame
	assert(controller.units.size() == 16 and controller.turn_number == 1)
	print("Summoning locks, material restoration, late deployment, cleanup, and restart verified")
	quit()
