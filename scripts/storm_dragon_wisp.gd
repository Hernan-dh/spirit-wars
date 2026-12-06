@tool
class_name StormDragonWisp
extends PlaceholderUnit
## Floating dragon with a lightning breath and a branching storm strike.

const STORM_COLOR := Color("b7b1ff")
const LIGHTNING_TIME := .30
var _time := 0.0
var _body: Node3D
var _head: Node3D

func _ready() -> void:
	super._ready()
	motion_root = $StormDragonVisual
	_body = $StormDragonVisual/DragonBody
	_head = _body.get_node("DragonHead")
	motion_root.rotation.y = PI if team == Team.EMBER else 0.0

func display_name() -> String:
	return "%s Storm Dragon %02d" % [team_name(), unit_number]

func basic_attack_color() -> Color:
	return STORM_COLOR

func basic_attack_name() -> String:
	return "Spark Breath"

func ability_name() -> String:
	return "Chain Lightning"

func special_kind() -> Special:
	return Special.CHAIN

func basic_cast_origin() -> Vector3:
	return _head.to_global(Vector3(0, -.06, -.38))

func _process(delta: float) -> void:
	_time += delta
	_body.position.y = sin(_time * 2.1) * .07 + move_weight * .14
	_body.rotation.z = sin(_time * 1.4) * .045 + sin(move_phase) * move_weight * .14
	_body.rotation.x = -.12 * move_weight + attack_pose * .22
	_head.rotation.x = attack_pose * -.20

func _play_basic_effect(target_position: Vector3) -> Tween:
	return play_lightning(get_parent(), basic_cast_origin(), target_position + Vector3.UP)

func play_special_effect(target_position: Vector3) -> Tween:
	var arrival := play_lightning(get_parent(), basic_cast_origin(), target_position + Vector3.UP, true)
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(), target_position, STORM_COLOR, .35, .40, 24, 6, .10, 0.0, LIGHTNING_TIME)
	)
	return arrival

static func play_lightning(parent: Node, start: Vector3, end: Vector3, charged := false) -> Tween:
	var bolt := Node3D.new()
	bolt.name = "StormLightning"
	parent.add_child(bolt)
	var material := CombatEffects.unshaded_material(STORM_COLOR)
	var previous := start
	const SEGMENTS := 9
	var arrival := bolt.create_tween()
	for i in range(1, SEGMENTS + 1):
		var t := float(i) / SEGMENTS
		var point := start.lerp(end, t)
		if i < SEGMENTS:
			point += Vector3(sin(i * 2.7), cos(i * 3.1), sin(i * 1.8)) * (.14 if charged else .08)
		var segment := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = .025 if charged else .014
		mesh.bottom_radius = mesh.top_radius
		mesh.height = previous.distance_to(point)
		mesh.radial_segments = 5
		mesh.rings = 1
		segment.mesh = mesh
		segment.material_override = material
		segment.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bolt.add_child(segment)
		segment.hide()
		arrival.tween_interval(LIGHTNING_TIME / SEGMENTS)
		arrival.tween_callback(segment.show)
		segment.global_position = (previous + point) * .5
		var direction := (point - previous).normalized()
		if not direction.is_zero_approx():
			var axis := Vector3.RIGHT if absf(direction.dot(Vector3.FORWARD)) > .99 else Vector3.FORWARD
			var right := direction.cross(axis).normalized()
			segment.global_basis = Basis(right, direction, right.cross(direction))
		previous = point
	var flash := bolt.create_tween()
	flash.tween_interval(LIGHTNING_TIME + .12)
	flash.tween_callback(bolt.queue_free)
	return arrival
