extends RefCounted
## Ability rules and presentation text; the controller owns encounter state.

const StormDragon = preload("res://scripts/storm_dragon_wisp.gd")
const HexGrid = preload("res://scripts/hex_grid.gd")
const CombatEffects = preload("res://scripts/combat_effects.gd")
const SpiritPalette = preload("res://scripts/spirit_palette.gd")

var controller: Node3D

func _init(encounter: Node3D) -> void:
	controller = encounter

func targets_ally(unit: PlaceholderUnit, special: bool) -> bool:
	return special and unit.special_kind() == PlaceholderUnit.Special.WARD

func targets_marked_enemy(unit: PlaceholderUnit, special: bool) -> bool:
	return special and unit.special_kind() == PlaceholderUnit.Special.MARK

func can_target(unit: PlaceholderUnit, target: PlaceholderUnit, special: bool) -> bool:
	return not (special and unit.special_kind() == PlaceholderUnit.Special.BIND and target.bound)

func resolve_special(unit: PlaceholderUnit, target: PlaceholderUnit) -> String:
	var feedback := ""
	match unit.special_kind():
		PlaceholderUnit.Special.CHAIN:
			# Snapshot the jump and position before a lethal hit removes the target.
			var victims := affected_units(unit, target)
			var jump: PlaceholderUnit = victims[1] if victims.size() > 1 else null
			var origin := target.global_position + Vector3.UP
			var hits: PackedStringArray = []
			hits.append(controller._damage_unit(target, controller.tuning.attack_damage))
			if jump != null:
				StormDragon.play_lightning(controller, origin, jump.global_position + Vector3.UP, true)
				hits.append(controller._damage_unit(jump, controller.tuning.attack_damage))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]
		PlaceholderUnit.Special.BIND:
			var removed_ward := target.warded
			target.warded = false
			target.bound = true
			feedback = "%s cannot move next turn." % target.display_name()
			if removed_ward:
				feedback += " Ward removed."
		PlaceholderUnit.Special.KNOCKBACK:
			var damage: String = controller._damage_unit(target, controller.tuning.attack_damage)
			feedback = "%s: %s." % [unit.ability_name(), damage]
			if target.health > 0:
				var cell := knockback_destination(unit, target)
				if cell != controller.unit_tiles[target]:
					controller.unit_tiles[target] = cell
					await target.play_move(PackedVector3Array([controller.tile_position(cell)]))
					feedback += " Pushed back one hex."
				else:
					feedback += " Knockback blocked."
		PlaceholderUnit.Special.MARK:
			target.marked = true
			feedback = "%s marked. The next allied basic attack this turn deals +%d damage." % [target.display_name(), controller.tuning.mark_bonus]
		PlaceholderUnit.Special.WARD:
			target.warded = true
			feedback = "%s is warded against 1 damage." % target.display_name()
		PlaceholderUnit.Special.SPLASH:
			var hits: PackedStringArray = []
			for victim in affected_units(unit, target):
				if victim != target:
					CombatEffects.play_impact_ring(controller, victim.global_position, SpiritPalette.MIASMA)
				hits.append(controller._damage_unit(victim, controller.tuning.attack_damage))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]

	return feedback

func _splash_targets(target: PlaceholderUnit) -> Array[PlaceholderUnit]:
	var result: Array[PlaceholderUnit] = []
	var center: Vector2i = controller.unit_tiles[target]
	for unit in controller.units:
		if unit.team == target.team and controller.hex_distance(center, controller.unit_tiles[unit]) <= 1:
			result.append(unit)
	return result

func _knockback_cell(origin: Vector2i, destination: Vector2i) -> Vector2i:
	var direction: Vector3 = controller.tile_position(destination) - controller.tile_position(origin)
	var facing := Vector2(direction.x, direction.z).normalized()
	var best_dot := -INF
	var best_cell := destination
	for offset: Vector2i in HexGrid.AXIAL_NEIGHBORS:
		var candidate := Vector2(offset.x + offset.y * .5, offset.y * sqrt(3.0) * .5)
		var alignment := candidate.dot(facing)
		if alignment > best_dot:
			best_dot = alignment
			best_cell = destination + offset
	return best_cell

func description(unit: PlaceholderUnit, basic: bool, attack_range: int) -> String:
	var range_note := " Range: %d hexes." % attack_range
	if basic:
		return "Deal %d damage to one enemy." % controller.tuning.attack_damage + range_note
	match unit.special_kind():
		PlaceholderUnit.Special.CHAIN:
			return "Deal %d damage, then jump to the nearest other enemy within 2 hexes of the target." % controller.tuning.attack_damage + range_note
		PlaceholderUnit.Special.BIND:
			return "Remove an enemy ward and prevent movement on its next turn." + range_note
		PlaceholderUnit.Special.KNOCKBACK:
			return "Deal %d damage and push the enemy one hex if clear." % controller.tuning.attack_damage + range_note
		PlaceholderUnit.Special.MARK:
			return "Mark an enemy for +%d damage on the next allied basic attack this turn." % controller.tuning.mark_bonus + range_note
		PlaceholderUnit.Special.WARD:
			return "Shield an ally from 1 damage until your next turn." + range_note
		PlaceholderUnit.Special.SPLASH:
			return "Deal %d damage to an enemy and adjacent enemies." % controller.tuning.attack_damage + range_note
	return ""

func _chain_target(target: PlaceholderUnit) -> PlaceholderUnit:
	var nearest: PlaceholderUnit
	var best_distance := 3
	for candidate in controller.units:
		if candidate == target or candidate.team != target.team or candidate.health <= 0:
			continue
		var distance: int = controller.hex_distance(controller.unit_tiles[target], controller.unit_tiles[candidate])
		if distance < best_distance:
			nearest = candidate
			best_distance = distance
	return nearest

func affected_units(unit: PlaceholderUnit, target: PlaceholderUnit) -> Array[PlaceholderUnit]:
	if unit.special_kind() == PlaceholderUnit.Special.SPLASH:
		return _splash_targets(target)
	var result: Array[PlaceholderUnit] = [target]
	if unit.special_kind() == PlaceholderUnit.Special.CHAIN:
		var jump := _chain_target(target)
		if jump != null:
			result.append(jump)
	return result

func affected_cells(unit: PlaceholderUnit, target: PlaceholderUnit) -> Array[Vector2i]:
	var center: Vector2i = controller.unit_tiles[target]
	var result: Array[Vector2i] = [center]
	if unit.special_kind() == PlaceholderUnit.Special.SPLASH:
		for offset: Vector2i in HexGrid.AXIAL_NEIGHBORS:
			if controller.tiles.has(center + offset):
				result.append(center + offset)
	elif unit.special_kind() == PlaceholderUnit.Special.CHAIN:
		for victim in affected_units(unit, target):
			var cell: Vector2i = controller.unit_tiles[victim]
			if cell not in result:
				result.append(cell)
	elif unit.special_kind() == PlaceholderUnit.Special.KNOCKBACK:
		var damage: int = maxi(0, controller.tuning.attack_damage - (1 if target.warded else 0))
		if target.health > damage:
			var destination := knockback_destination(unit, target)
			if destination != center:
				result.append(destination)
	return result

func knockback_destination(unit: PlaceholderUnit, target: PlaceholderUnit) -> Vector2i:
	var origin: Vector2i = controller.unit_tiles[target]
	var cell := _knockback_cell(controller.unit_tiles[unit], origin)
	if controller.tiles.has(cell) and cell not in controller.unit_tiles.values():
		return cell
	return origin
