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
	for unit in controller.units:
		unit.health = 99
	var enemy := controller.units[7]
	var adjacent := controller.units[1]
	controller.unit_tiles[enemy] = Vector2i(9,9)
	controller.unit_tiles[adjacent] = Vector2i(10,9)
	enemy.global_position = controller.tile_position(Vector2i(9,9))
	adjacent.global_position = controller.tile_position(Vector2i(10,9))
	for actor in controller.units.duplicate():
		if actor.team != PlaceholderUnit.Team.JADE:
			continue
		for action in [controller.Action.BASIC, controller.Action.SPECIAL]:
			actor.reset_actions()
			actor.special_cooldown_remaining = 0
			var special: bool = action == controller.Action.SPECIAL
			var target: PlaceholderUnit = controller.units[0] if special and actor.special_kind() == PlaceholderUnit.Special.WARD else enemy
			target.warded = false
			target.marked = false
			target.bound = false
			target.miasma = false
			target.frozen = false
			var health := target.health
			var turn := controller.turn_number
			var state := {"released": 0, "impacted": 0, "completed": 0}
			actor.attack_released.connect(func(value: bool) -> void:
				assert(value == special and target.health == health)
				state["released"] += 1
			, CONNECT_ONE_SHOT)
			actor.attack_impacted.connect(func(value: bool) -> void:
				assert(value == special and state["released"] == 1)
				assert(target.health == health and not target.marked and not target.bound and not target.warded and not target.miasma)
				if special:
					var volley := ""
					var ring := ""
					match actor.special_kind():
						PlaceholderUnit.Special.KNOCKBACK:
							volley = "LanternFirebolt*"
							ring = "LanternImpact*"
						PlaceholderUnit.Special.MARK:
							volley = "MirageFox*"
							ring = "MirageImpact*"
						PlaceholderUnit.Special.WARD:
							volley = "LotusWardPetal*"
							ring = "LotusWardImpact*"
						PlaceholderUnit.Special.SPLASH:
							volley = "MiasmaBolt*"
							ring = "MiasmaImpact*"
					if not volley.is_empty():
						for projectile in controller.find_children(volley, "MeshInstance3D", false, false):
							assert(projectile.is_queued_for_deletion())
						assert(not controller.find_children(ring, "MeshInstance3D", false, false).is_empty())
				state["impacted"] += 1
			, CONNECT_ONE_SHOT)
			actor.attack_completed.connect(func(value: bool) -> void:
				assert(value == special and state["impacted"] == 1)
				assert(is_zero_approx(actor.attack_pose) and not actor.casting_special)
				state["completed"] += 1
			, CONNECT_ONE_SHOT)
			controller.select_unit(actor)
			var jump: PlaceholderUnit
			var jump_health := 0
			var primary_frame := -1
			var jump_frame := -1
			if special and actor.special_kind() == PlaceholderUnit.Special.CHAIN:
				jump = controller.combat_rules.affected_units(actor, target)[1]
				jump.miasma = false
				jump.marked = false
				jump_health = jump.health
			assert(controller.try_action(actor, target, action))
			while controller.animating:
				assert(not controller.can_act(actor))
				assert(not controller.try_move(actor, controller.unit_tiles[actor]))
				assert(not controller.try_attack(controller.units[2], enemy))
				assert(not controller.aim_selected_action(controller.Action.SPECIAL))
				controller.select_unit(controller.units[2])
				assert(controller.selected_unit == actor)
				controller.end_turn()
				assert(controller.turn_number == turn)
				if state["impacted"] == 0:
					assert(target.health == health and not target.marked and not target.bound and not target.warded and not target.miasma)
				else:
					if primary_frame < 0:
						primary_frame = Engine.get_process_frames()
					if jump != null and jump.health != jump_health and jump_frame < 0:
						jump_frame = Engine.get_process_frames()
				await process_frame
			assert(state == {"released": 1, "impacted": 1, "completed": 1})
			assert(controller.can_act(actor) and controller.turn_number == turn)
			if not special or actor.special_kind() in [PlaceholderUnit.Special.KNOCKBACK, PlaceholderUnit.Special.SPLASH, PlaceholderUnit.Special.CHAIN, PlaceholderUnit.Special.CINDER]:
				assert(target.health == health - controller.tuning.attack_damage)
			elif actor.special_kind() == PlaceholderUnit.Special.MARK:
				assert(target.marked)
			elif actor.special_kind() == PlaceholderUnit.Special.WARD:
				assert(target.warded)
			elif actor.special_kind() == PlaceholderUnit.Special.BIND:
				assert(target.bound)
			elif actor.special_kind() == PlaceholderUnit.Special.FROST:
				assert(target.frozen)
			if jump != null:
				assert(jump_frame > primary_frame and jump.health == jump_health - controller.tuning.attack_damage)
	print("All sixteen actions resolve once at impact, chain hits arrive sequentially, and input remains locked through recovery")
	quit()
