extends Node3D
## Temporarily reveal the live model while preserving its authored materials.

const DISSOLVE_SHADER = preload("res://materials/spirit_dissolve.gdshader")
const CombatEffects = preload("res://scripts/combat_effects.gd")
const DURATION := 1.0
const STAGGER := .10

var _saved: Array[Dictionary] = []
var _materials: Array[ShaderMaterial] = []

func play(unit: Node3D, color: Color, delay: float) -> void:
	name = "SummoningSpirit"
	unit.add_child(self)
	_capture(unit, color)
	_set_progress(1.0)
	var circle := MeshInstance3D.new()
	circle.mesh = CombatEffects.ring_mesh(.72, .76, 48, 6)
	var circle_material := CombatEffects.transparent_unshaded_material(color)
	circle.material_override = circle_material
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(circle)
	circle.position.y = .09
	circle.scale = Vector3.ZERO
	var motes := _motes(color)
	var arrival := create_tween()
	if delay > 0.0:
		arrival.tween_interval(delay)
	arrival.tween_property(circle, "scale", Vector3.ONE, .20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	arrival.tween_method(_set_progress, 1.0, 0.0, DURATION)
	arrival.parallel().tween_property(motes, "rotation:y", TAU * .6, DURATION)
	arrival.parallel().tween_property(motes, "scale", Vector3(.15, 1.4, .15), DURATION)
	arrival.parallel().tween_property(circle_material, "albedo_color:a", 0.0, DURATION)
	await arrival.finished
	_restore()
	queue_free()

func _capture(node: Node, color: Color) -> void:
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh != null:
		var instance := node as MeshInstance3D
		var overrides: Array[Material] = []
		var replacements: Array[Material] = []
		for surface in instance.mesh.get_surface_count():
			overrides.append(instance.get_surface_override_material(surface))
			var original := instance.get_active_material(surface)
			var base_color := color.lightened(.35)
			if original is BaseMaterial3D:
				base_color = original.albedo_color
			var material := ShaderMaterial.new()
			material.shader = DISSOLVE_SHADER
			material.set_shader_parameter("body_color", base_color)
			material.set_shader_parameter("spirit_color", color)
			replacements.append(material)
			_materials.append(material)
		_saved.append({"instance": instance, "override": instance.material_override, "surfaces": overrides})
		instance.material_override = null
		for surface in replacements.size():
			instance.set_surface_override_material(surface, replacements[surface])
	for child in node.get_children():
		if child != self:
			_capture(child, color)

func _set_progress(progress: float) -> void:
	for material in _materials:
		material.set_shader_parameter("progress", progress)

func _restore() -> void:
	for record in _saved:
		var instance: MeshInstance3D = record["instance"]
		if not is_instance_valid(instance):
			continue
		instance.material_override = record["override"]
		var surfaces: Array = record["surfaces"]
		for surface in surfaces.size():
			instance.set_surface_override_material(surface, surfaces[surface])

func _motes(color: Color) -> Node3D:
	var group := Node3D.new()
	add_child(group)
	var geometry := SphereMesh.new()
	geometry.radius = .035
	geometry.height = .12
	geometry.radial_segments = 6
	geometry.rings = 3
	var material := CombatEffects.unshaded_material(color.lightened(.3))
	for i in 16:
		var angle := TAU * i / 16.0
		var mote := MeshInstance3D.new()
		mote.mesh = geometry
		mote.material_override = material
		mote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(mote)
		mote.position = Vector3(cos(angle)*.8, .12 + float(i%5)*.34, sin(angle)*.8)
	return group
