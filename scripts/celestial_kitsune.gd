@tool
class_name CelestialKitsune
extends PlaceholderUnit
## Nine-tailed sacred fox. Combat uses the shared pawn's authoritative turn rules.
const FACING_OFFSET := .45
const ECHO_MESH := preload("res://generated/meshes/kitsune_mirage_echo.res")

const ECHO_COUNT := 3
const ECHO_SCALE := .38
const ECHO_START_HEIGHT := .25
const ECHO_SPREAD := .45
const ECHO_ARC := .38
const ECHO_STAGGER := .065
const ECHO_FLIGHT_TIME := .48
const ECHO_SHRINK := .12
const ECHO_SIDE_WAVE := .35
const IMPACT_INNER_RADIUS := .30
const IMPACT_OUTER_RADIUS := .36
const IMPACT_RINGS := 32
const IMPACT_RING_SEGMENTS := 6
const IMPACT_HEIGHT := .16
const IMPACT_DURATION := .35
const IMPACT_SCALE := Vector3(3, 1, 3)

var _time := 0.0
var _flare := 0.0
var _visual: Node3D
var _body: Node3D
var _legs: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _tail_rig: Node3D
var _motes: Node3D
var _spirit_light: OmniLight3D
var _echo_material: StandardMaterial3D

func display_name() -> String:
	return "%s Kitsune %02d" % [team_name(), unit_number]

func ability_name() -> String:
	return "Mirage Rush"

func basic_attack_name() -> String:
	return "Foxfire"

func basic_attack_color() -> Color:
	return SpiritPalette.KITSUNE_ECHO_PRIMARY

func basic_cast_origin() -> Vector3:
	return _body.to_global(Vector3(0, 1.58, -.91))

func special_kind() -> Special:
	return Special.MARK

func _ready() -> void:
	super._ready()
	_time = unit_number * 1.3 + float(team) * 2.1
	_visual = $KitsuneVisual as Node3D
	motion_root = _visual
	_body = _visual.get_node("FoxBody") as Node3D
	for leg_name in ["ForeLeftLeg", "RearRightLeg", "ForeRightLeg", "RearLeftLeg"]:
		_legs.append(_body.get_node(leg_name) as Node3D)
	_motes = _visual.get_node("Motes") as Node3D
	_spirit_light = _visual.get_node("SpiritLight") as OmniLight3D
	_tail_rig = _visual.get_node("Tails") as Node3D
	for child in _tail_rig.get_children():
		if child is Node3D:
			_tails.append(child)
	_visual.rotation.y = -FACING_OFFSET if team == Team.JADE else PI - FACING_OFFSET

func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, delta * 2.0)
	var stride := sin(move_phase) * move_weight
	var leap := sin(move_phase * .5) * move_weight
	_body.position.y = leap * .22 + attack_pose * .13
	_body.position.z = -attack_pose * (.34 if casting_special else .26)
	_body.rotation.x = stride * .11 + attack_pose * .15
	_body.scale = Vector3(1.0, 1.0 + sin(_time * 1.8) * .012 + attack_pose * .08, 1.0)
	for i in _legs.size():
		var diagonal := 1.0 if i < 2 else -1.0
		var front := i % 2 == 0
		_legs[i].rotation.x = stride * diagonal * .55 + attack_pose * (.34 if front else -.17)
	for i in _tails.size():
		var tail := _tails[i]
		tail.rotation.z = sin(_time * 1.5 + i * .65) * .045 + stride * .09
		tail.rotation.y = sin(_time * 1.2 + i * .8) * .055 + attack_pose * (.13 if casting_special else .04) * (i - 4)
		tail.rotation.x = leap * .18 - attack_pose * .16
	_tail_rig.position = _body.position
	_motes.rotation.y = sin(_time * .5) * .16
	_spirit_light.light_energy = .35 + sin(_time * 2.4) * .06 + _flare

func play_special_effect(target_position: Vector3) -> Tween:
	_flare = .7
	var direction := (target_position - global_position).normalized()
	var side := direction.cross(Vector3.UP)
	var heading := atan2(-direction.x, -direction.z)
	_visual.rotation.y = heading
	# Three cheap fox silhouettes share one mesh and material per attack.
	# Encounter-owned effects survive a lethal hit and disappear after their tweens.
	_ensure_echo_assets()
	var arrival: Tween
	for echo_index in ECHO_COUNT:
		var echo := MeshInstance3D.new()
		echo.name = "MirageFox%d" % (echo_index + 1)
		echo.mesh = ECHO_MESH
		echo.material_override = _echo_material
		echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(echo)
		echo.scale = Vector3.ONE * ECHO_SCALE
		echo.rotation.y = heading
		var start := global_position + Vector3.UP * ECHO_START_HEIGHT + side * (echo_index - 1) * ECHO_SPREAD
		var end := target_position + Vector3.UP * ECHO_START_HEIGHT
		echo.global_position = start
		var flight := echo.create_tween()
		flight.tween_interval(echo_index * ECHO_STAGGER)
		flight.tween_method(func(t: float) -> void:
			if not is_instance_valid(echo):
				return
			echo.global_position = start.lerp(end, t) + Vector3.UP * sin(t * PI) * ECHO_ARC + side * sin(t * PI) * (echo_index - 1) * ECHO_SIDE_WAVE
			echo.scale = Vector3.ONE * (ECHO_SCALE - t * ECHO_SHRINK)
		, 0.0, 1.0, ECHO_FLIGHT_TIME)
		flight.tween_callback(echo.queue_free)
		arrival = flight
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(
			get_parent(),
			target_position,
			SpiritPalette.KITSUNE_IMPACT,
			IMPACT_INNER_RADIUS,
			IMPACT_OUTER_RADIUS,
			IMPACT_RINGS,
			IMPACT_RING_SEGMENTS,
			IMPACT_HEIGHT,
			0.0,
			IMPACT_DURATION,
			IMPACT_SCALE,
			"MirageImpact"
		)
	)
	return arrival


func _ensure_echo_assets() -> void:
	if _echo_material != null:
		return
	_echo_material = CombatEffects.transparent_unshaded_material(
		Color(SpiritPalette.KITSUNE_ECHO_PRIMARY, .48),
		"MirageEchoMaterial"
	)
