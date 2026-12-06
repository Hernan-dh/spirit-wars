extends Node3D
## A pose snapshot lets the pawn leave combat while its spirit disperses.

const DISSOLVE_SHADER = preload("res://materials/spirit_dissolve.gdshader")
const DURATION := 1.15
const MOTE_COUNT := 32

var _materials: Array[ShaderMaterial] = []
var _sources: Array[MeshInstance3D] = []

static func play(unit: Node3D, color: Color) -> void:
	var effect = load("res://scripts/defeat_effect.gd").new()
	effect.name = "DefeatedSpirit"
	unit.get_parent().add_child(effect)
	effect._capture(unit, color)
	effect._release_motes(color)
	var dissolve: Tween = effect.create_tween()
	dissolve.tween_method(effect._set_progress, 0.0, 1.0, DURATION)
	dissolve.tween_callback(effect.queue_free)

func _capture(node: Node, color: Color) -> void:
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh != null:
		var source := node as MeshInstance3D
		_sources.append(source)
		var ghost := MeshInstance3D.new()
		ghost.mesh = source.mesh
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ghost)
		ghost.global_transform = source.global_transform
		for surface in source.mesh.get_surface_count():
			var original := source.get_active_material(surface)
			var base_color := color.lightened(.35)
			if original is BaseMaterial3D:
				base_color = original.albedo_color
			var material := ShaderMaterial.new()
			material.shader = DISSOLVE_SHADER
			material.set_shader_parameter("body_color", base_color)
			material.set_shader_parameter("spirit_color", color)
			_materials.append(material)
			ghost.set_surface_override_material(surface, material)
	for child in node.get_children():
		_capture(child, color)

func _set_progress(progress: float) -> void:
	for material in _materials:
		material.set_shader_parameter("progress", progress)

func _release_motes(color: Color) -> void:
	if _sources.is_empty():
		return
	var geometry := SphereMesh.new()
	geometry.radius = .045
	geometry.height = .13
	geometry.radial_segments = 6
	geometry.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color.lightened(.35)
	for i in MOTE_COUNT:
		var source := _sources[i % _sources.size()]
		var bounds := source.mesh.get_aabb()
		var sample := Vector3(randf(), randf(), randf())
		var mote := MeshInstance3D.new()
		mote.mesh = geometry
		mote.material_override = material
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mote)
		mote.global_position = source.to_global(bounds.position + bounds.size * sample)
		mote.scale = Vector3.ZERO
		var drift := create_tween()
		drift.tween_interval(randf_range(.03, .30))
		drift.tween_property(mote, "scale", Vector3.ONE, .12)
		drift.tween_property(mote, "position", mote.position + Vector3(randf_range(-.55,.55), randf_range(.7,1.6), randf_range(-.55,.55)), .65).set_trans(Tween.TRANS_SINE)
		drift.parallel().tween_property(mote, "scale", Vector3.ZERO, .65)
	_sources.clear()
