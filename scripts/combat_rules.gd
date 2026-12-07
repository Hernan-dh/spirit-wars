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
		PlaceholderUnit.Special.FROST:
			var footprint := _frost_cells(unit,target)
			controller.frost_field.freeze(footprint,unit.team,controller.tile_position)
			for victim in affected_units(unit,target):
				controller._magic_impact(unit,victim,.25)
				victim.frozen = true
			feedback = "Frost Path freezes %d hexes and holds enemies in place through their next turn." % footprint.size()
		PlaceholderUnit.Special.CINDER:
			var hits: PackedStringArray = []
			for victim in affected_units(unit,target):
				hits.append(_elemental_hit(unit,victim))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]
		PlaceholderUnit.Special.CHAIN:
			# Snapshot the jump and position before a lethal hit removes the target.
			var victims := affected_units(unit, target)
			var jump: PlaceholderUnit = victims[1] if victims.size() > 1 else null
			var origin := target.global_position + Vector3.UP
			var hits: PackedStringArray = []
			hits.append(_elemental_hit(unit, target))
			if jump != null:
				var jump_arrival := StormDragon.play_lightning(controller, origin, jump.global_position + Vector3.UP, true)
				await jump_arrival.finished
				hits.append(_elemental_hit(unit, jump))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]
		PlaceholderUnit.Special.BIND:
			controller._magic_impact(unit, target, .25)
			var removed_ward := target.warded
			target.warded = false
			target.bound = true
			feedback = "%s cannot move next turn." % target.display_name()
			if removed_ward:
				feedback += " Ward removed."
		PlaceholderUnit.Special.KNOCKBACK:
			var hits: PackedStringArray = []
			var victims := affected_units(unit, target)
			var landing := knockback_destination(unit, target)
			if target.miasma:
				CombatEffects.play_impact_ring(controller, target.global_position, SpiritPalette.LANTERN_FLAME)
			for victim in victims:
				hits.append(_elemental_hit(unit, victim))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]
			if target.health > 0:
				if landing != controller.unit_tiles[target]:
					controller.unit_tiles[target] = landing
					await target.play_move(PackedVector3Array([controller.tile_position(landing)]))
					feedback += " Pushed back one hex."
				else:
					feedback += " Knockback blocked."
		PlaceholderUnit.Special.MARK:
			controller._magic_impact(unit, target, .25)
			target.marked = true
			feedback = "%s marked. The next allied basic attack or fire/lightning special this turn deals +%d damage." % [target.display_name(), controller.tuning.mark_bonus]
		PlaceholderUnit.Special.WARD:
			controller._magic_impact(unit, target, .25)
			var cleansed := target.miasma
			target.miasma = false
			target.warded = true
			feedback = "%s is warded against 1 damage." % target.display_name()
			if cleansed:
				feedback += " Purification cleansed miasma."
		PlaceholderUnit.Special.SPLASH:
			var hits: PackedStringArray = []
			for victim in affected_units(unit, target):
				if victim != target:
					CombatEffects.play_impact_ring(controller, victim.global_position, SpiritPalette.MIASMA)
				var protected := victim.warded
				hits.append(controller._damage_unit(victim, controller.tuning.attack_damage, unit))
				if victim.health > 0 and not protected:
					victim.miasma = true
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
		PlaceholderUnit.Special.FROST:
			return "Freeze three hexes from the target away from the caster. Enemies cannot move on them until your next turn." + range_note
		PlaceholderUnit.Special.CINDER:
			return "Burn enemies along the path to the target. Consumes miasma and marks for bonus damage." + range_note
		PlaceholderUnit.Special.CHAIN:
			return "Deal %d damage, then jump to the nearest other enemy within 2 hexes of the target. Miasma and Mirage Mark grant bonus damage." % controller.tuning.attack_damage + range_note
		PlaceholderUnit.Special.BIND:
			return "Remove an enemy ward and prevent movement on its next turn." + range_note
		PlaceholderUnit.Special.KNOCKBACK:
			return "Deal %d damage and push the enemy one hex if clear. Ignite miasma for bonus damage and adjacent enemy splash; consume Mirage Mark for bonus damage." % controller.tuning.attack_damage + range_note
		PlaceholderUnit.Special.MARK:
			return "Mark an enemy for +%d damage on the next allied basic attack or fire/lightning special this turn." % controller.tuning.mark_bonus + range_note
		PlaceholderUnit.Special.WARD:
			return "Shield an ally from 1 damage until your next turn and cleanse miasma." + range_note
		PlaceholderUnit.Special.SPLASH:
			return "Deal %d damage to an enemy and adjacent enemies. Coat unwarded survivors in miasma until the end of their next turn." % controller.tuning.attack_damage + range_note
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
	if unit.special_kind() in [PlaceholderUnit.Special.CINDER,PlaceholderUnit.Special.FROST]:
		var victims: Array[PlaceholderUnit] = []
		var cells := _frost_cells(unit,target) if unit.special_kind() == PlaceholderUnit.Special.FROST else _cinder_cells(unit,target)
		for candidate in controller.units:
			if candidate.team == target.team and controller.unit_tiles[candidate] in cells:
				victims.append(candidate)
		return victims
	if _splash_footprint(unit, target):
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
	if unit.special_kind() == PlaceholderUnit.Special.FROST:
		return _frost_cells(unit,target)
	if unit.special_kind() == PlaceholderUnit.Special.CINDER:
		return _cinder_cells(unit,target)
	if _splash_footprint(unit, target):
		for offset: Vector2i in HexGrid.AXIAL_NEIGHBORS:
			if controller.tiles.has(center + offset):
				result.append(center + offset)
	elif unit.special_kind() == PlaceholderUnit.Special.CHAIN:
		for victim in affected_units(unit, target):
			var cell: Vector2i = controller.unit_tiles[victim]
			if cell not in result:
				result.append(cell)
	if unit.special_kind() == PlaceholderUnit.Special.KNOCKBACK:
		var damage: int = maxi(0, _elemental_damage(target) - (1 if target.warded else 0))
		if target.health > damage:
			var destination := knockback_destination(unit, target)
			if destination != center and destination not in result:
				result.append(destination)
	return result

func knockback_destination(unit: PlaceholderUnit, target: PlaceholderUnit) -> Vector2i:
	var origin: Vector2i = controller.unit_tiles[target]
	var cell := _knockback_cell(controller.unit_tiles[unit], origin)
	if controller.tiles.has(cell) and cell not in controller.unit_tiles.values():
		return cell
	return origin

func _splash_footprint(unit: PlaceholderUnit, target: PlaceholderUnit) -> bool:
	return unit.special_kind() == PlaceholderUnit.Special.SPLASH or (unit.special_kind() == PlaceholderUnit.Special.KNOCKBACK and target.miasma)

func _elemental_damage(target: PlaceholderUnit) -> int:
	var damage: int = controller.tuning.attack_damage
	if target.miasma:
		damage += controller.tuning.reaction_bonus
	if target.marked:
		damage += controller.tuning.mark_bonus
	return damage

func _elemental_hit(unit: PlaceholderUnit, target: PlaceholderUnit) -> String:
	var damage := _elemental_damage(target)
	var reactions: PackedStringArray = []
	if target.miasma:
		reactions.append("Combustion" if unit.special_kind() in [PlaceholderUnit.Special.KNOCKBACK,PlaceholderUnit.Special.CINDER] else "Storm Surge")
		target.miasma = false
	if target.marked:
		reactions.append("Mirage Resonance")
		target.marked = false
	if not reactions.is_empty():
		CombatEffects.play_impact_ring(controller, target.global_position, SpiritPalette.KITSUNE_IMPACT)
	var result: String = controller._damage_unit(target, damage, unit)
	if not reactions.is_empty():
		result += " (" + ", ".join(reactions) + ")"
	return result

func reaction_hint(unit: PlaceholderUnit, target: PlaceholderUnit) -> String:
	var hints: PackedStringArray = []
	if unit.special_kind() in [PlaceholderUnit.Special.KNOCKBACK, PlaceholderUnit.Special.CHAIN, PlaceholderUnit.Special.CINDER]:
		var coated := 0
		var marked := 0
		for victim in affected_units(unit, target):
			coated += int(victim.miasma)
			marked += int(victim.marked)
		if coated > 0:
			var reaction := "Combustion" if unit.special_kind() in [PlaceholderUnit.Special.KNOCKBACK,PlaceholderUnit.Special.CINDER] else "Storm Surge"
			hints.append("%s: +%d damage to %d coated target(s)." % [reaction, controller.tuning.reaction_bonus, coated])
		if marked > 0:
			hints.append("Mirage Resonance: +%d damage to %d marked target(s)." % [controller.tuning.mark_bonus, marked])
	if unit.special_kind() == PlaceholderUnit.Special.WARD and target.miasma:
		hints.append("Purification: cleanse miasma")
	return "\n".join(hints)

func _cinder_cells(unit: PlaceholderUnit, target: PlaceholderUnit) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var start: Vector3 = unit.global_position
	var end: Vector3 = target.global_position
	for cell in controller.tiles:
		var point: Vector3 = controller.tile_position(cell)
		if Geometry2D.get_closest_point_to_segment(Vector2(point.x,point.z),Vector2(start.x,start.z),Vector2(end.x,end.z)).distance_to(Vector2(point.x,point.z)) < .72:
			result.append(cell)
	return result

func _frost_cells(unit: PlaceholderUnit, target: PlaceholderUnit) -> Array[Vector2i]:
	var center: Vector2i = controller.unit_tiles[target]
	var direction := _knockback_cell(controller.unit_tiles[unit],center)-center
	var result: Array[Vector2i] = []
	for i in 3:
		var cell := center+direction*i
		if controller.tiles.has(cell):
			result.append(cell)
	return result
