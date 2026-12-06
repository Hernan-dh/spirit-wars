extends Node3D
## Local impact bursts and reversible swaying of nearby decorative instances.

const Effects = preload("res://scripts/combat_effects.gd")
const RADIUS := 3.0
var _plants: Array[MultiMeshInstance3D] = []
var _sways: Dictionary = {}
var _owned: Dictionary = {}

func prepare(scene: Node) -> void:
	name = "EnvironmentImpacts"
	for node in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if node.multimesh != null:
			_plants.append(node)

func play_impact(point: Vector3, color: Color, strength: float) -> void:
	var burst := Node3D.new()
	burst.name = "MagicalImpact"
	add_child(burst)
	burst.global_position = point
	Effects.play_impact_ring(burst, point, color, .12, .17, 32, 6, .08, 0.0, .38, Vector3.ONE * (7.0 + strength))
	var light := OmniLight3D.new()
	burst.add_child(light)
	light.position.y = .65
	light.light_color = color
	light.light_energy = 1.4 * strength
	light.omni_range = 3.8
	light.shadow_enabled = false
	var fade := burst.create_tween()
	fade.tween_property(light, "light_energy", 0.0, .32)
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = .035
	spark_mesh.height = .11
	spark_mesh.radial_segments = 6
	spark_mesh.rings = 3
	var spark_material := Effects.unshaded_material(color.lightened(.35))
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = .11
	dust_mesh.height = .10
	dust_mesh.radial_segments = 8
	dust_mesh.rings = 4
	for i in 12:
		var angle := TAU * i / 12.0
		var outward := Vector3(cos(angle), 0, sin(angle))
		var spark := MeshInstance3D.new()
		spark.mesh = spark_mesh if i%2 == 0 else dust_mesh
		var material := spark_material if i%2 == 0 else Effects.transparent_unshaded_material(Color(.57,.55,.46,.35))
		spark.material_override = material
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		burst.add_child(spark)
		spark.position = outward * .14 + Vector3.UP * .12
		var scatter := spark.create_tween()
		scatter.tween_property(spark, "position", outward * (1.0 + strength*.25) + Vector3.UP * (.30 + (i%3)*.16), .35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		scatter.parallel().tween_property(spark, "scale", Vector3.ZERO, .5)
	var cleanup := burst.create_tween()
	cleanup.tween_interval(.7)
	cleanup.tween_callback(burst.queue_free)
	_sway_plants(point, strength)

func _sway_plants(point: Vector3, strength: float) -> void:
	for plant in _plants:
		if not is_instance_valid(plant):
			continue
		var bounds: AABB = plant.global_transform * plant.multimesh.get_aabb()
		if not bounds.grow(RADIUS).has_point(point):
			continue
		if _sways.has(plant):
			_sways[plant]["tween"].kill()
			_restore(plant, _sways[plant]["transforms"])
			_sways.erase(plant)
		var transforms: Dictionary = {}
		for i in plant.multimesh.instance_count:
			var original := plant.multimesh.get_instance_transform(i)
			var position := plant.to_global(original.origin)
			if Vector2(position.x-point.x, position.z-point.z).length() <= RADIUS:
				transforms[i] = original
		if transforms.is_empty():
			continue
		if not _owned.has(plant):
			plant.multimesh = plant.multimesh.duplicate()
			_owned[plant] = true
		var direction := (plant.global_position - point).normalized()
		var axis := plant.global_basis.inverse() * Vector3(direction.z, 0, -direction.x)
		if axis.length_squared() < .01:
			axis = Vector3.RIGHT
		axis = axis.normalized()
		var sway := create_tween()
		_sways[plant] = {"tween": sway, "transforms": transforms}
		sway.tween_method(func(t: float) -> void:
			if not is_instance_valid(plant):
				return
			for i in transforms:
				var original: Transform3D = transforms[i]
				var bent := original
				bent.basis = Basis(axis, sin(t * TAU) * exp(-t*3.0) * .08 * strength) * original.basis
				plant.multimesh.set_instance_transform(i, bent)
		, 0.0, 1.0, .55)
		sway.tween_callback(func() -> void:
			if is_instance_valid(plant):
				_restore(plant, transforms)
			_sways.erase(plant)
		)

func _restore(plant: MultiMeshInstance3D, transforms: Dictionary) -> void:
	for i in transforms:
		plant.multimesh.set_instance_transform(i, transforms[i])
