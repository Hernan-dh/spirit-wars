extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func cast(controller: SkirmishController, unit: PlaceholderUnit, target: PlaceholderUnit, action: SkirmishController.Action) -> void:
	unit.special_cooldown_remaining = 0
	assert(controller.try_action(unit, target, action))
	while controller.animating:
		await process_frame

func run() -> void:
	var scene := preload("res://scenes/battlefields/moonwell_courtyard.tscn").instantiate()
	root.add_child(scene)
	while scene.get_node("Skirmish").animating:
		await process_frame
	var controller := scene.get_node("Skirmish") as SkirmishController
	controller.tuning = controller.tuning.duplicate()
	controller.tuning.attack_range = 20
	var guardian := controller.units[4]
	var kitsune := controller.units[2]
	var exorcist := controller.units[8]
	var target := controller.units[7]
	var ally := controller.units[0]
	await cast(controller, guardian, ally, controller.Action.SPECIAL)
	var ward = ally._status_manifestations.get_node("LotusWard")
	assert(ward.visible)
	await create_timer(1.2).timeout
	assert(ward.visible)
	ally.take_damage(1)
	assert(not ward.visible and not ally.warded)

	await cast(controller, kitsune, target, controller.Action.SPECIAL)
	var mark = target._status_manifestations.get_node("MirageMark")
	assert(mark.visible)
	await cast(controller, ally, target, controller.Action.BASIC)
	assert(not mark.visible and not target.marked)
	# Reapply to check simultaneous statuses and their independent expiration.
	kitsune.reset_actions()
	await cast(controller, kitsune, target, controller.Action.SPECIAL)
	await cast(controller, exorcist, target, controller.Action.SPECIAL)
	var bind = target._status_manifestations.get_node("BindingSeal")
	assert(bind.visible and mark.visible)
	guardian.reset_actions()
	await cast(controller, guardian, ally, controller.Action.SPECIAL)
	assert(ward.visible)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not mark.visible and bind.visible and ward.visible)
	controller.end_turn()
	while controller.animating:
		await process_frame
	assert(not bind.visible and not ward.visible)
	assert(not target._status_manifestations.is_processing())
	target.warded = true
	target.marked = true
	target.bound = true
	var manifestations = target._status_manifestations
	target.take_damage(99)
	assert(not manifestations._ward.visible and not manifestations._mark.visible and not manifestations._bind.visible)
	assert(not manifestations.is_processing())
	print("Persistent ward, mark, bind, consumption, turn expiry, stacking, and defeat cleanup verified")
	quit()
