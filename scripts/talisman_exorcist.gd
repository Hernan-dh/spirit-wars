@tool
class_name TalismanExorcist
extends PlaceholderUnit
## A seal caster with animated silk and floating paper charms.

const SEAL_LIGHT := Color("ffc263")
const SEAL_INK := Color("a5221a")
const CAST_TIME := .28
const CHARM_COUNT := 3

var _time := 0.0
var _body: Node3D
var _sleeves: Array[Node3D] = []
var _ribbons: Array[Node3D] = []
var _charms: Array[Node3D] = []
var _seal_template: Node3D

func _ready() -> void:
	super._ready()
	motion_root = $ExorcistVisual
	_body = $ExorcistVisual/BodyRig
	for side in [-1, 1]:
		_sleeves.append(_body.get_node("Sleeve%d" % side))
		_ribbons.append(_body.get_node("Ribbon%d" % side))
	_seal_template = _build_seal()
	motion_root.add_child(_seal_template)
	_charms.append(_seal_template)
	for i in range(1, CHARM_COUNT):
		var charm := _seal_template.duplicate() as Node3D
		motion_root.add_child(charm)
		_charms.append(charm)
	motion_root.rotation.y = PI if team == Team.EMBER else 0.0

func display_name() -> String:
	return "%s Exorcist %02d" % [team_name(), unit_number]

func basic_attack_color() -> Color:
	return SEAL_LIGHT

func basic_attack_name() -> String:
	return "Talisman Bolt"

func ability_name() -> String:
	return "Binding Seal"

func special_kind() -> Special:
	return Special.BIND

func basic_cast_origin() -> Vector3:
	return _body.to_global(Vector3(.46, 1.35, -.27))

func _process(delta: float) -> void:
	_time += delta
	_body.position.y = .035 * sin(move_phase * 2.0) * move_weight
	_body.rotation.x = -.12 * move_weight + .10 * attack_pose
	for i in _sleeves.size():
		var side := float(i * 2 - 1)
		_sleeves[i].rotation.x = sin(move_phase) * move_weight * side * .38 - attack_pose * (.9 if i == 1 or casting_special else .25)
		_ribbons[i].rotation.z = sin(_time * 2.4 + i) * .16
		_ribbons[i].rotation.x = move_weight * .25
	for i in _charms.size():
		var angle := _time * 1.1 + TAU * i / CHARM_COUNT
		var radius := .78 + absf(attack_pose) * .15
		_charms[i].position = Vector3(cos(angle) * radius, 1.36 + sin(angle * 2.0) * .32, sin(angle) * radius)
		_charms[i].rotation = Vector3(.10, -angle, sin(angle) * .30)

func _play_basic_effect(target_position: Vector3) -> Tween:
	var arrival := _launch_seal(target_position + Vector3.UP * BASIC_IMPACT_HEIGHT)
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(), target_position, SEAL_LIGHT, .20, .25, 24, 6, .08, 0.0)
	)
	return arrival

func play_special_effect(target_position: Vector3) -> Tween:
	var arrival: Tween
	for i in CHARM_COUNT:
		var angle := TAU * i / CHARM_COUNT
		var offset := Vector3(cos(angle), 0, sin(angle)) * .58
		arrival = _launch_seal(target_position + offset + Vector3.UP * .48, true)
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(), target_position, SEAL_LIGHT, .23, .27, 32, 6, .04, 0.0, .46, Vector3(2.6, 1, 2.6), "BindingCircleInner")
		CombatEffects.play_impact_ring(get_parent(), target_position, SEAL_LIGHT, .58, .62, 6, 6, .05, 0.0, .46, Vector3(1.4, 1, 1.4), "BindingCircleOuter")
	)
	return arrival

func _launch_seal(destination: Vector3, linger := false) -> Tween:
	var charm := _seal_template.duplicate() as Node3D
	get_parent().add_child(charm)
	charm.global_position = basic_cast_origin()
	var flight := charm.create_tween()
	flight.tween_property(charm, "global_position", destination, CAST_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if linger:
		flight.tween_callback(func() -> void:
			var fade := charm.create_tween()
			fade.tween_interval(.12)
			fade.tween_property(charm, "scale", Vector3.ZERO, .22)
			fade.tween_callback(charm.queue_free)
		)
	else:
		flight.tween_callback(charm.queue_free)
	return flight

func _build_seal() -> Node3D:
	var seal := Node3D.new()
	var paper := CombatEffects.unshaded_material(SEAL_LIGHT)
	var ink := CombatEffects.unshaded_material(SEAL_INK)
	_seal_bar(seal, Vector3.ZERO, Vector3(.17, .32, .012), paper)
	for side in [-1, 1]:
		_seal_bar(seal, Vector3(side * .069, 0, 0), Vector3(.008, .28, .014), ink)
		_seal_bar(seal, Vector3(0, side * .14, 0), Vector3(.14, .008, .014), ink)
	# Stylized seal marks on both faces so the charm reads while orbiting.
	_seal_bar(seal, Vector3.ZERO, Vector3(.012, .21, .016), ink)
	for i in 3:
		var stroke := _seal_bar(seal, Vector3(0, .065 * (i - 1), 0), Vector3(.087 - .012 * i, .011, .016), ink)
		stroke.rotation.z = .26 * (i - 1)
	return seal

func _seal_bar(parent: Node3D, position: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	instance.mesh = shape
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.position = position
	return instance
