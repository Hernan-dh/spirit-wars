extends RefCounted
## Stateless deployment and movement calculations for the encounter grid.
const HexGrid = preload("res://scripts/hex_grid.gd")

static func deployment_cells(tiles: Dictionary, occupied: Array, center: Vector3, slot: int, side: float, tuning: SkirmishTuning) -> Array[Vector2i]:
	var offset_x := (float(slot % 2) - .5) * tuning.formation_spacing
	var rank := floori(slot * .5)
	var offset_z := tuning.front_rank_offset + float(1 - rank) * tuning.back_rank_gap
	var desired := center + Vector3(offset_x * side, 0, offset_z * side)
	var cells: Array[Vector2i] = []
	for cell in tiles:
		if (HexGrid.tile_position(tiles[cell]).z - center.z) * side > 0.0 and cell not in occupied:
			cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return HexGrid.tile_position(tiles[a]).distance_squared_to(desired) < HexGrid.tile_position(tiles[b]).distance_squared_to(desired)
	)
	return cells

static func move_routes(tiles: Dictionary, occupied: Array, origin: Vector2i, move_range: int) -> Dictionary[Vector2i, Vector2i]:
	var previous: Dictionary[Vector2i, Vector2i] = {origin: origin}
	var frontier: Array[Vector2i] = [origin]
	var distances: Dictionary[Vector2i, int] = {origin: 0}
	var index := 0
	while index < frontier.size():
		var current := frontier[index]
		index += 1
		if distances[current] >= move_range:
			continue
		for offset: Vector2i in HexGrid.AXIAL_NEIGHBORS:
			var cell := current + offset
			if not tiles.has(cell) or cell in occupied or distances.has(cell):
				continue
			distances[cell] = distances[current] + 1
			frontier.append(cell)
			previous[cell] = current
	return previous

static func route_cells(previous: Dictionary[Vector2i, Vector2i], origin: Vector2i, destination: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if destination == origin or not previous.has(destination):
		return result
	var step := destination
	while step != origin:
		result.append(step)
		step = previous[step]
	result.reverse()
	return result
