extends MeshInstance3D
## A ground ribbon and arrow showing the exact route used by movement.

const WIDTH := .065
const HEIGHT := .09
var _points := PackedVector3Array()

func _init() -> void:
	name = "MovementPathPreview"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ffe3a0")
	material_override = material
	hide()

func show_route(points: PackedVector3Array) -> void:
	if points == _points:
		visible = points.size() > 1
		return
	_points = points
	visible = points.size() > 1
	if not visible:
		return
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(points.size() - 1):
		var start := points[i] + Vector3.UP * HEIGHT
		var end := points[i + 1] + Vector3.UP * HEIGHT
		var direction := (end - start).normalized()
		var side := direction.cross(Vector3.UP).normalized() * WIDTH
		for vertex in [start - side, start + side, end + side, start - side, end + side, end - side]:
			surface.add_vertex(vertex)
		# Arrowheads make the direction clear along bends as well as at the end.
		var tip := start.lerp(end, .75)
		for vertex in [tip + direction * .16, tip - direction * .12 - side * 3.0, tip - direction * .12 + side * 3.0]:
			surface.add_vertex(vertex)
	surface.generate_normals()
	mesh = surface.commit()

func clear() -> void:
	show_route(PackedVector3Array())
