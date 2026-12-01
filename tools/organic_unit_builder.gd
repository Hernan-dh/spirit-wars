extends "res://tools/unit_visual_builder.gd"
## Shared geometry for the Guardian and Naga authoring tools.

const StaticGeometry = preload("res://tools/static_geometry.gd")

func cull_disabled(source: StandardMaterial3D) -> StandardMaterial3D:
	var result := source.duplicate() as StandardMaterial3D
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	return result

func oval(parent: Node3D, label: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 18
	sphere.rings = 9
	var n := mesh(parent, label, sphere, mat)
	n.position = pos
	n.scale = size
	return n

func torus(parent: Node3D, label: String, pos: Vector3, radius: float, thickness: float, mat: Material) -> MeshInstance3D:
	var mesh_resource := TorusMesh.new()
	mesh_resource.inner_radius = radius - thickness * .5
	mesh_resource.outer_radius = radius + thickness * .5
	mesh_resource.rings = 32
	mesh_resource.ring_segments = 6
	var n := mesh(parent, label, mesh_resource, mat)
	n.position = pos
	return n

func smooth_path(points: Array[Vector3], steps := 4) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for i in range(points.size() - 1):
		for j in steps:
			result.append(points[i].cubic_interpolate(points[i + 1], points[maxi(0, i - 1)], points[mini(points.size() - 1, i + 2)], float(j) / steps))
	result.append(points[-1])
	return result

func sweep(parent: Node3D, label: String, path: Array[Vector3], widths: Array[float], depths: Array[float], mat: Material, sides := 8) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for i in path.size():
		var tangent := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := Vector3.RIGHT.slide(tangent).normalized()
		if side.length_squared() < .01:
			side = Vector3.UP.slide(tangent).normalized()
		var up := tangent.cross(side).normalized()
		var ring := PackedVector3Array()
		for j in sides:
			var angle := TAU * j / sides
			ring.append(path[i] + side * cos(angle) * widths[i] + up * sin(angle) * depths[i])
		rings.append(ring)
	for i in range(path.size() - 1):
		for j in sides:
			var k := (j + 1) % sides
			for corner in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, k), Vector2i(i, j), Vector2i(i + 1, k), Vector2i(i, k)]:
				st.add_vertex(rings[corner.x][corner.y])
	for end in [0, path.size() - 1]:
		for j in sides:
			st.add_vertex(path[end])
			st.add_vertex(rings[end][j] if end == 0 else rings[end][(j + 1) % sides])
			st.add_vertex(rings[end][(j + 1) % sides] if end == 0 else rings[end][j])
	st.generate_normals()
	return mesh(parent, label, st.commit(), mat)

func strand(parent: Node3D, label: String, points: Array[Vector3], radius: float, mat: Material) -> MeshInstance3D:
	var path := smooth_path(points, 3)
	var widths: Array[float] = []
	for i in path.size():
		widths.append(maxf(.002, radius * (1.0 - .55 * float(i) / (path.size() - 1))))
	return sweep(parent, label, path, widths, widths, mat)

func tuft(parent: Node3D, label: String, points: Array[Vector3], width: float, mat: Material) -> void:
	var path := smooth_path(points, 4)
	var widths: Array[float] = []
	var depths: Array[float] = []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		widths.append(maxf(.002, width * (1.0 - t) * (.55 + sin(t * PI))))
		depths.append(widths[-1] * .48)
	sweep(parent, label, path, widths, depths, mat, 7)

func petal(parent: Node3D, label: String, length: float, width: float, rise: float, mat: Material) -> MeshInstance3D:
	const ROWS := 8
	const COLS := 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var half := width * pow(sin(t * PI), .58) * (1.0 - .18 * t) + .002
		var y := rise * (t * .72 + sin(t * PI) * .10)
		var z := length * t
		var ring := PackedVector3Array()
		for column in COLS:
			var u := float(column) / (COLS - 1) * 2.0 - 1.0
			var cup := (1.0 - absf(u)) * sin(t * PI) * .024
			ring.append(Vector3(u * half, y + cup, z))
		rings.append(ring)
	for row in range(ROWS - 1):
		for column in range(COLS - 1):
			var a := rings[row][column]
			var b := rings[row][column + 1]
			var c := rings[row + 1][column]
			var d := rings[row + 1][column + 1]
			for point in [a, c, b, b, c, d]:
				st.add_vertex(point)
	st.generate_normals()
	return mesh(parent, label, st.commit(), mat)

func merge_children(parent: Node3D) -> void:
	var entries: Array = []
	StaticGeometry.collect_meshes(parent, Transform3D.IDENTITY, entries)
	StaticGeometry.merge_meshes(parent, entries, false)
	StaticGeometry.prune_empty(parent)

func own_tree(parent: Node) -> void:
	for child in parent.get_children():
		child.owner = visual
		own_tree(child)

