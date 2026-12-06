@tool
class_name LanternSpirit
extends PlaceholderUnit
## Lantern soul with a floating paper body and independent silk / wisp motion.
const WISP_BASE_HEIGHTS := [1.10, .76]

const PULSE_START := Vector3(0, 1.35, 0)
const PULSE_END := Vector3(0, 1.1, 0)
const PULSE_RADIUS := 0.18
const PULSE_HEIGHT := 0.48
const PULSE_FLIGHT_TIME := 0.22
const PULSE_ARC := 0.45
const PULSE_SPIN := TAU
const IMPACT_INNER_RADIUS := 0.38
const IMPACT_OUTER_RADIUS := 0.47
const IMPACT_HEIGHT := 0.2
const IMPACT_DURATION := 0.4
const IMPACT_SCALE := Vector3(2.8, 1.0, 2.8)

var _time := 0.0
var _flare := 0.0
var _body: Node3D
var _tassel: Node3D
var _wisps: Array[Node3D] = []
var _streamers: Array[Node3D] = []
var _inner_light: OmniLight3D

func display_name() -> String:
	return "%s Lantern %02d" % [team_name(), unit_number]

func basic_attack_name() -> String:
	return "Ember Bolt"

func basic_attack_color() -> Color:
	return SpiritPalette.LANTERN_FLAME

func basic_cast_origin() -> Vector3:
	return _body.to_global(PULSE_START)

func _ready() -> void:
	super._ready()
	_time = unit_number * 1.7 + float(team) * 2.4
	var visual := $LanternVisual as Node3D
	motion_root = visual
	_body = visual.get_node("FloatingBody") as Node3D
	_tassel = _body.get_node("Tassel") as Node3D
	_inner_light = _body.get_node("InnerLight") as OmniLight3D
	for i in WISP_BASE_HEIGHTS.size():
		_wisps.append(visual.get_node("Wisp%d" % i) as Node3D)
		_streamers.append(_body.get_node("Streamer%d" % i) as Node3D)

func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, delta * 3.0)
	var charge := absf(attack_pose)
	_body.position.y = sin(_time * 1.8) * .065 + move_weight * .18 + attack_pose * .15
	_body.position.z = -attack_pose * (.34 if casting_special else .22)
	_body.rotation.x = -.23 * move_weight + .24 * attack_pose
	_body.rotation.z = sin(_time * 1.2) * .045 + sin(move_phase) * move_weight * .10
	_body.rotation.y = sin(_time * .65) * .09
	_tassel.rotation.z = sin(_time * 2.2) * .09
	_tassel.rotation.x = move_weight * .44 - attack_pose * .26
	for i in _wisps.size():
		var wisp := _wisps[i]
		wisp.position.y = WISP_BASE_HEIGHTS[i] + sin(_time * 2.8 + i * PI) * .10
		wisp.rotation.y = _time * .5
		_streamers[i].rotation.z = sin(_time * 1.9 + i) * .08
		_streamers[i].rotation.x = move_weight * .34 - attack_pose * .25
	_inner_light.light_energy = .65 + sin(_time * 7.0) * .055 + _flare + charge * .75

func play_special_effect(target_position: Vector3) -> Tween:
	_flare = 1.5
	# Effects live on the encounter so a lethal hit cannot delete their tweens.
	var arrival := CombatEffects.play_projectile(
		get_parent(),
		basic_cast_origin(),
		target_position + PULSE_END,
		SpiritPalette.LANTERN_FLAME,
		PULSE_RADIUS,
		PULSE_HEIGHT,
		PULSE_FLIGHT_TIME,
		PULSE_ARC,
		PULSE_SPIN,
		"LanternFirebolt"
	)
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(
			get_parent(),
			target_position,
			SpiritPalette.LANTERN_IMPACT,
			IMPACT_INNER_RADIUS,
			IMPACT_OUTER_RADIUS,
			CombatEffects.IMPACT_RINGS,
			CombatEffects.IMPACT_RING_SEGMENTS,
			IMPACT_HEIGHT,
			0.0,
			IMPACT_DURATION,
			IMPACT_SCALE,
			"LanternImpact"
		)
	)
	return arrival
