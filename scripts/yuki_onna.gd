@tool
class_name YukiOnna
extends PlaceholderUnit
const ICE := Color("b1edff")
var _time := 0.0
var _kimono: Node3D

func _ready() -> void:
	super._ready()
	motion_root = $YukiOnnaVisual
	_kimono = $YukiOnnaVisual/Kimono

func display_name() -> String:
	return "%s Yuki-onna %02d" % [team_name(),unit_number]

func basic_attack_name() -> String:
	return "Snowflake Dart"

func ability_name() -> String:
	return "Frost Path"

func special_kind() -> Special:
	return Special.FROST

func basic_attack_color() -> Color:
	return ICE

func _process(delta: float) -> void:
	_time += delta
	_kimono.position.y = sin(_time*1.7)*.025 + move_weight*.08
	for side in [-1,1]:
		_kimono.get_node("Sleeve%d"%side).rotation.x = -attack_pose*.7 + sin(_time*1.3)*.025
	_kimono.rotation.x = attack_pose*.07

func _play_basic_effect(target_position: Vector3) -> Tween:
	var flake := Node3D.new()
	flake.name = "SnowflakeDart"
	get_parent().add_child(flake)
	flake.global_position = basic_cast_origin()
	var material := CombatEffects.unshaded_material(ICE)
	for i in 3:
		var arm := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(.32,.025,.025)
		arm.mesh = shape
		arm.material_override = material
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flake.add_child(arm)
		arm.rotation.z = i*PI/3
	var arrival := flake.create_tween()
	arrival.tween_property(flake,"global_position",target_position+Vector3.UP,.25)
	arrival.parallel().tween_property(flake,"rotation:z",TAU,.25)
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(),target_position,ICE,.18,.23,6,6,.08,0.0,.3,Vector3(2,1,2),"SnowflakeImpact")
	)
	arrival.tween_callback(flake.queue_free)
	return arrival

func play_special_effect(target_position: Vector3) -> Tween:
	var arrival := CombatEffects.play_projectile(get_parent(),basic_cast_origin(),target_position+Vector3.UP*.3,ICE,.16,.22,.48,.30,TAU,"FrostSeed")
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(),target_position,ICE,.3,.36,6,6,.07,0.0,.6,Vector3(3,1,3),"FrostImpact")
	)
	return arrival
