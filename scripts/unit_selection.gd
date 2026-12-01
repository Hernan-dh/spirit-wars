class_name SkirmishController
extends Node3D
## Local hot-seat turns, authoritative action checks, and physics-step picking.
signal state_changed

const HexGrid = preload("res://scripts/hex_grid.gd")
const SpiritPalette = preload("res://scripts/spirit_palette.gd")
const CombatEffects = preload("res://scripts/combat_effects.gd")

const MOVE_RANGE := 3
const ATTACK_RANGE := 3
const ATTACK_DAMAGE := 1
const FORMATION_SPACING := 4.88
const FRONT_RANK_OFFSET := 4.95
const BACK_RANK_GAP := 1.41
const MARK_BONUS := 1

enum Action { NONE, BASIC, SPECIAL }

const NO_WINNER := -1
const GROUND_LAYER := 1
const UNIT_LAYER := 2
const PICK_MASK := GROUND_LAYER | UNIT_LAYER

const HIGHLIGHT_INNER_RADIUS := 0.58
const HIGHLIGHT_OUTER_RADIUS := 0.65
const HIGHLIGHT_RINGS := 24
const HIGHLIGHT_RING_SEGMENTS := 6
const HIGHLIGHT_HEIGHT_OFFSET := 0.04

@export_node_path("Node3D") var battlefield_path: NodePath = ^"../BattlefieldGrid"
@export var roster: Array[PackedScene]

var selected_unit: PlaceholderUnit
var active_team: PlaceholderUnit.Team = PlaceholderUnit.Team.JADE
var turn_number := 1
var feedback := ""
var units: Array[PlaceholderUnit] = []
var tiles: Dictionary[Vector2i, Node3D] = {}
var unit_tiles: Dictionary[PlaceholderUnit, Vector2i] = {}
var _highlights: Dictionary[Vector2i, MeshInstance3D] = {}
var _highlight_mesh: TorusMesh
var _highlight_move_material: StandardMaterial3D
var _highlight_target_material: StandardMaterial3D
var _highlight_ally_material: StandardMaterial3D
var _pending_clicks: Array[Vector2] = []
var _badge_view_height := 0.0
var targeting: Action = Action.NONE
var animating := false
var battle_over := false
# NO_WINNER represents no winner (including an empty encounter).
var winner := NO_WINNER
var _restarting := false

func _ready() -> void:
	_build_highlight_resources()
	var battlefield := get_node_or_null(battlefield_path)
	if battlefield == null:
		push_error("SkirmishController needs a battlefield at %s." % battlefield_path)
		return
	feedback = "Select a %s unit to begin." % active_team_name()
	for child in battlefield.get_children():
		if not child is Node3D or not HexGrid.has_cell(child):
			continue
		var tile := child as Node3D
		var cell := HexGrid.cell_of(tile)
		tiles[cell] = tile
		_highlights[cell] = _make_highlight(tile)
	if tiles.is_empty():
		push_error("SkirmishController found no hex tiles under %s." % battlefield_path)
		return
	_spawn_roster(battlefield.global_position + Vector3.BACK * HexGrid.CENTER_Z)
	_fit_team_badges()
	_check_battle_result()
	if not battle_over:
		_refresh()

func _spawn_roster(center: Vector3) -> void:
	var seen: Dictionary[Script, bool] = {}
	var slot := 0
	for scene in roster:
		if scene == null:
			continue
		var node := scene.instantiate()
		var jade := node as PlaceholderUnit
		if jade == null:
			node.free()
			push_error("Roster entries must be unit scenes: %s." % scene.resource_path)
			continue
		var unit_type := jade.get_script() as Script
		if seen.has(unit_type):
			jade.free()
			continue
		var jade_cells := _deployment_cells(center, slot, 1.0)
		var ember_cells := _deployment_cells(center, slot, -1.0)
		if jade_cells.is_empty() or ember_cells.is_empty():
			jade.free()
			push_error("The battlefield does not have a free deployment hex for both teams.")
			break
		seen[unit_type] = true
		_deploy(jade, PlaceholderUnit.Team.JADE, slot, jade_cells[0])
		_deploy(scene.instantiate() as PlaceholderUnit, PlaceholderUnit.Team.EMBER, slot, ember_cells[0])
		slot += 1

func _deployment_cells(center: Vector3, slot: int, side: float) -> Array[Vector2i]:
	var offset_x := (float(slot % 2) - .5) * FORMATION_SPACING
	var rank := floori(slot * .5)
	var offset_z := FRONT_RANK_OFFSET + float(1 - rank) * BACK_RANK_GAP
	var desired := center + Vector3(offset_x * side, 0, offset_z * side)
	var cells: Array[Vector2i] = []
	var occupied := unit_tiles.values()
	for cell in tiles:
		if (tile_position(cell).z - center.z) * side > 0.0 and cell not in occupied:
			cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return tile_position(a).distance_squared_to(desired) < tile_position(b).distance_squared_to(desired)
	)
	return cells

func _deploy(unit: PlaceholderUnit, team: PlaceholderUnit.Team, slot: int, cell: Vector2i) -> void:
	unit.team = team
	unit.unit_number = slot + 1
	unit.name = "%s%02d" % [PlaceholderUnit.name_for(team), slot + 1]
	unit.position = to_local(tile_position(cell))
	units.append(unit)
	unit_tiles[unit] = cell
	add_child(unit)

func _build_highlight_resources() -> void:
	_highlight_mesh = TorusMesh.new()
	_highlight_mesh.inner_radius = HIGHLIGHT_INNER_RADIUS
	_highlight_mesh.outer_radius = HIGHLIGHT_OUTER_RADIUS
	_highlight_mesh.rings = HIGHLIGHT_RINGS
	_highlight_mesh.ring_segments = HIGHLIGHT_RING_SEGMENTS
	_highlight_move_material = _highlight_material(SpiritPalette.HIGHLIGHT_MOVE, "MoveHighlight")
	_highlight_target_material = _highlight_material(SpiritPalette.HIGHLIGHT_TARGET, "TargetHighlight")
	_highlight_ally_material = _highlight_material(SpiritPalette.LOTUS_WARD, "AllyHighlight")

func _highlight_material(color: Color, title: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = title
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _make_highlight(tile: Node3D) -> MeshInstance3D:
	var marker := MeshInstance3D.new()
	marker.mesh = _highlight_mesh
	marker.material_override = _highlight_move_material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(marker)
	marker.position.y = HexGrid.surface_height(tile) + HIGHLIGHT_HEIGHT_OFFSET
	marker.visible = false
	return marker

func active_team_name() -> String:
	return PlaceholderUnit.name_for(active_team)

func can_act(unit: PlaceholderUnit) -> bool:
	return not battle_over and not animating and is_instance_valid(unit) and unit in units and unit.health > 0 and unit.team == active_team

func result_text() -> String:
	if winner == NO_WINNER:
		return "Draw — no surviving units"
	return "%s wins!" % PlaceholderUnit.name_for(winner)

func _team_has_survivors(team: PlaceholderUnit.Team) -> bool:
	for unit in units:
		if unit.health > 0 and unit.team == team:
			return true
	return false

func _check_battle_result() -> void:
	if battle_over:
		return
	var jade_alive := _team_has_survivors(PlaceholderUnit.Team.JADE)
	var ember_alive := _team_has_survivors(PlaceholderUnit.Team.EMBER)
	if jade_alive and ember_alive:
		return
	battle_over = true
	winner = PlaceholderUnit.Team.JADE if jade_alive else (PlaceholderUnit.Team.EMBER if ember_alive else NO_WINNER)
	targeting = Action.NONE
	_pending_clicks.clear()
	if is_instance_valid(selected_unit):
		selected_unit.set_selected(false)
	selected_unit = null
	feedback = result_text()
	_refresh()

func restart_encounter() -> void:
	if not battle_over or _restarting:
		return
	_restarting = true
	var error := get_tree().reload_current_scene()
	if error != OK:
		_restarting = false
		feedback = "Could not restart the encounter. Please try again."
		state_changed.emit()

func can_use_action(unit: PlaceholderUnit) -> bool:
	return can_act(unit) and not unit.action_used

func hex_distance(a: Vector2i, b: Vector2i) -> int:
	return HexGrid.distance(a, b)

func targets_ally(unit: PlaceholderUnit, action: Action) -> bool:
	return action == Action.SPECIAL and unit.special_kind() == PlaceholderUnit.Special.WARD

func available_targets(unit: PlaceholderUnit, action: Action = Action.BASIC) -> Array[PlaceholderUnit]:
	var result: Array[PlaceholderUnit] = []
	if not can_use_action(unit) or action == Action.NONE:
		return result
	var ally := targets_ally(unit, action)
	var mark := action == Action.SPECIAL and unit.special_kind() == PlaceholderUnit.Special.MARK
	for target in units:
		if (target.team == unit.team) != ally or target.health <= 0:
			continue
		if (ally and target.warded) or (mark and target.marked):
			continue
		if hex_distance(unit_tiles[unit], unit_tiles[target]) <= ATTACK_RANGE:
			result.append(target)
	return result

func try_attack(unit: PlaceholderUnit, target: PlaceholderUnit) -> bool:
	return try_action(unit, target, Action.BASIC)

func try_action(unit: PlaceholderUnit, target: PlaceholderUnit, action: Action) -> bool:
	if not can_use_action(unit):
		return false
	if target not in available_targets(unit, action):
		feedback = "Choose a highlighted %s within %d hexes." % [
			"ally" if targets_ally(unit, action) else "enemy", ATTACK_RANGE]
		state_changed.emit()
		return false
	unit.action_used = true
	feedback = "%s is attacking." % unit.display_name() if action == Action.BASIC else "%s is using %s." % [unit.display_name(), unit.ability_name()]
	_begin_animation()
	_resolve_action(unit, target, action)
	return true

func _resolve_action(unit: PlaceholderUnit, target: PlaceholderUnit, action: Action) -> void:
	var special := action == Action.SPECIAL
	await unit.play_attack(target.global_position, special)
	if special:
		await _resolve_special(unit, target)
	else:
		var bonus := MARK_BONUS if target.marked else 0
		target.marked = false
		var damage := _damage_unit(target, ATTACK_DAMAGE + bonus)
		feedback = "%s: %s." % [unit.basic_attack_name(), damage]
	_finish_animation()

func _resolve_special(unit: PlaceholderUnit, target: PlaceholderUnit) -> void:
	match unit.special_kind():
		PlaceholderUnit.Special.KNOCKBACK:
			var damage := _damage_unit(target, ATTACK_DAMAGE)
			feedback = "%s: %s." % [unit.ability_name(), damage]
			if target.health > 0:
				var cell := _knockback_cell(unit_tiles[unit], unit_tiles[target])
				if tiles.has(cell) and cell not in unit_tiles.values():
					unit_tiles[target] = cell
					await target.play_move(PackedVector3Array([tile_position(cell)]))
					feedback += " Pushed back one hex."
				else:
					feedback += " Knockback blocked."
		PlaceholderUnit.Special.MARK:
			target.marked = true
			feedback = "%s marked. The next allied basic attack this turn deals +%d damage." % [target.display_name(), MARK_BONUS]
		PlaceholderUnit.Special.WARD:
			target.warded = true
			feedback = "%s is warded against 1 damage." % target.display_name()
		PlaceholderUnit.Special.SPLASH:
			var hits: PackedStringArray = []
			for victim in _splash_targets(target):
				if victim != target:
					CombatEffects.play_impact_ring(self, victim.global_position, SpiritPalette.MIASMA)
				hits.append(_damage_unit(victim, ATTACK_DAMAGE))
			feedback = "%s: %s." % [unit.ability_name(), "; ".join(hits)]

func _splash_targets(target: PlaceholderUnit) -> Array[PlaceholderUnit]:
	var result: Array[PlaceholderUnit] = []
	var center := unit_tiles[target]
	for unit in units:
		if unit.team == target.team and hex_distance(center, unit_tiles[unit]) <= 1:
			result.append(unit)
	return result

func _knockback_cell(origin: Vector2i, destination: Vector2i) -> Vector2i:
	var direction := tile_position(destination) - tile_position(origin)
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

func _damage_unit(target: PlaceholderUnit, damage: int) -> String:
	var warded := target.warded
	var dealt := target.take_damage(damage)
	var description := "%s took %d damage" % [target.display_name(), dealt]
	if warded:
		description += " (ward absorbed 1)"
	if target.health == 0:
		description += " and was defeated"
		units.erase(target)
		unit_tiles.erase(target)
		if selected_unit == target:
			target.set_selected(false)
			selected_unit = null
		target.queue_free()
	return description

func _begin_animation() -> void:
	animating = true
	targeting = Action.NONE
	_pending_clicks.clear()
	_refresh()

func _finish_animation() -> void:
	animating = false
	_check_battle_result()
	if not battle_over:
		_refresh()

func available_moves(unit: PlaceholderUnit) -> Array[Vector2i]:
	var routes := _move_routes(unit)
	routes.erase(unit_tiles.get(unit, Vector2i.ZERO))
	return routes.keys()

func _move_routes(unit: PlaceholderUnit) -> Dictionary[Vector2i, Vector2i]:
	var previous: Dictionary[Vector2i, Vector2i] = {}
	if not can_act(unit) or unit.has_moved:
		return previous
	# Breadth-first search counts the shortest walk around occupied hexes.
	var origin := unit_tiles[unit]
	var frontier: Array[Vector2i] = [origin]
	var distances: Dictionary[Vector2i, int] = {origin: 0}
	previous[origin] = origin
	var occupied := unit_tiles.values()
	var index := 0
	while index < frontier.size():
		var current := frontier[index]
		index += 1
		if distances[current] >= MOVE_RANGE:
			continue
		for offset: Vector2i in HexGrid.AXIAL_NEIGHBORS:
			var cell := current + offset
			if not tiles.has(cell) or cell in occupied or distances.has(cell):
				continue
			distances[cell] = distances[current] + 1
			frontier.append(cell)
			previous[cell] = current
	return previous

func tile_position(cell: Vector2i) -> Vector3:
	return HexGrid.tile_position(tiles[cell])

func try_move(unit: PlaceholderUnit, cell: Vector2i) -> bool:
	if battle_over or animating:
		return false
	var routes := _move_routes(unit)
	var origin: Vector2i = unit_tiles.get(unit, Vector2i.ZERO)
	if not routes.has(cell) or cell == origin:
		if not can_act(unit):
			feedback = "Select a %s unit to act." % active_team_name()
		elif unit.has_moved:
			feedback = "%s has already moved this turn." % unit.display_name()
		else:
			feedback = "Choose a highlighted hex within %d steps." % MOVE_RANGE
		state_changed.emit()
		return false
	var route := PackedVector3Array()
	var step := cell
	while step != origin:
		route.append(tile_position(step))
		step = routes[step]
	route.reverse()
	unit_tiles[unit] = cell
	unit.has_moved = true
	feedback = "%s is moving." % unit.display_name()
	_begin_animation()
	_animate_move(unit, route)
	return true

func _animate_move(unit: PlaceholderUnit, route: PackedVector3Array) -> void:
	await unit.play_move(route)
	feedback = "%s moved." % unit.display_name()
	_finish_animation()

func aim_selected_action(action: Action) -> bool:
	if not can_use_action(selected_unit) or action == Action.NONE:
		return false
	targeting = Action.NONE if targeting == action else action
	if targeting != Action.NONE:
		var ally := targets_ally(selected_unit, action)
		feedback = "Click a cyan-ringed ally (including self)." if ally else "Click a red-ringed enemy."
		if available_targets(selected_unit, action).is_empty():
			feedback = "No valid targets within %d hexes. Cancel to move." % ATTACK_RANGE
	else:
		feedback = "Targeting cancelled. Choose a move or action."
	_refresh()
	return true

func action_description(unit: PlaceholderUnit, action: Action) -> String:
	var range_note := " Range: %d hexes." % ATTACK_RANGE
	if action == Action.BASIC:
		return "Deal %d damage to one enemy." % ATTACK_DAMAGE + range_note
	match unit.special_kind():
		PlaceholderUnit.Special.KNOCKBACK:
			return "Deal 1 damage and push the enemy one hex if clear." + range_note
		PlaceholderUnit.Special.MARK:
			return "Mark an enemy for +%d damage on the next allied basic attack this turn." % MARK_BONUS + range_note
		PlaceholderUnit.Special.WARD:
			return "Shield an ally from 1 damage until your next turn." + range_note
		PlaceholderUnit.Special.SPLASH:
			return "Deal 1 damage to an enemy and adjacent enemies." + range_note
	return ""

func end_turn() -> void:
	if battle_over or animating:
		return
	# Discard clicks queued before the handoff so they cannot act for the new team.
	_pending_clicks.clear()
	active_team = PlaceholderUnit.other_team(active_team)
	turn_number += 1
	for unit in units:
		unit.marked = false
		if unit.team == active_team:
			unit.reset_actions()
			unit.warded = false
	select_unit(null)
	feedback = "%s's turn. Select a unit." % active_team_name()
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if battle_over or animating:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pending_clicks.append(event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		_pending_clicks.clear()
		select_unit(null)
		get_viewport().set_input_as_handled()

func _physics_process(_delta: float) -> void:
	_fit_team_badges()
	# A lethal attack may clear the queue during this loop.
	while not _pending_clicks.is_empty() and not battle_over and not animating:
		var screen_position: Vector2 = _pending_clicks.pop_front()
		var camera := get_viewport().get_camera_3d()
		if camera == null:
			continue
		var origin := camera.project_ray_origin(screen_position)
		var end := origin + camera.project_ray_normal(screen_position) * camera.far
		var query := PhysicsRayQueryParameters3D.create(origin, end, PICK_MASK)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var collider := hit.get("collider") as Node
		if targeting != Action.NONE:
			if collider is PlaceholderUnit:
				try_action(selected_unit, collider, targeting)
			else:
				feedback = "Click a highlighted unit, or press Escape to clear targeting."
				state_changed.emit()
		elif collider is PlaceholderUnit:
			select_unit(collider)
		elif collider != null and HexGrid.has_cell(collider.get_parent()) and can_act(selected_unit):
			try_move(selected_unit, HexGrid.cell_of(collider.get_parent()))
		else:
			select_unit(null)
	_pending_clicks.clear()

func _fit_team_badges() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or is_equal_approx(camera.size, _badge_view_height):
		return
	_badge_view_height = camera.size
	for unit in units:
		unit.fit_badge(_badge_view_height)

func select_unit(unit: PlaceholderUnit) -> void:
	if battle_over or animating:
		return
	targeting = Action.NONE
	if is_instance_valid(unit) and (not unit in units or unit.health <= 0):
		unit = null
	if selected_unit == unit:
		_refresh()
		return
	if is_instance_valid(selected_unit):
		selected_unit.set_selected(false)
	selected_unit = unit
	if is_instance_valid(selected_unit):
		selected_unit.set_selected(true)
	feedback = "Select a %s unit." % active_team_name()
	if unit != null:
		if not can_act(unit):
			feedback = "This unit is waiting for its team's turn."
		elif unit.has_moved and unit.action_used:
			feedback = "All actions used. Select another unit or end turn."
		elif unit.has_moved:
			feedback = "Move used. Choose a basic attack or a special."
		elif available_moves(unit).is_empty():
			feedback = "No reachable empty hexes to move to."
		else:
			feedback = "Click a highlighted hex to move up to %d steps." % MOVE_RANGE
	_refresh()

func _refresh() -> void:
	var moves := available_moves(selected_unit)
	var target_cells: Array[Vector2i] = []
	if targeting != Action.NONE:
		for target in available_targets(selected_unit, targeting):
			target_cells.append(unit_tiles[target])
	var highlight_material := _highlight_move_material
	if targeting != Action.NONE:
		highlight_material = _highlight_ally_material if targets_ally(selected_unit, targeting) else _highlight_target_material
	for cell: Vector2i in _highlights:
		var marker := _highlights[cell]
		marker.visible = cell in target_cells if targeting != Action.NONE else cell in moves
		marker.material_override = highlight_material
	state_changed.emit()
