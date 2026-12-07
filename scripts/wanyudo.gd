@tool
class_name Wanyudo
extends PlaceholderUnit
var _wheel: Node3D
var _time := 0.0
func _ready() -> void:
	super._ready()
	motion_root = $WanyudoVisual
	_wheel = $WanyudoVisual/Wheel
func display_name() -> String:
	return "%s Wanyudo %02d" % [team_name(),unit_number]
func basic_attack_name() -> String:
	return "Cinder Bolt"
func ability_name() -> String:
	return "Cinder Trail"
func special_kind() -> Special:
	return Special.CINDER
func basic_attack_color() -> Color:
	return SpiritPalette.LANTERN_FLAME
func _process(delta: float) -> void:
	_time += delta
	_wheel.rotation.z -= delta*(.4+move_weight*8.0)
	motion_root.position.y = sin(_time*3)*.025
func play_special_effect(target_position: Vector3) -> Tween:
	var wheel := MeshInstance3D.new()
	wheel.mesh = CombatEffects.ring_mesh(.40,.49,32,6)
	wheel.material_override = CombatEffects.unshaded_material(SpiritPalette.LANTERN_FLAME)
	get_parent().add_child(wheel)
	wheel.global_position = global_position+Vector3.UP*.5
	wheel.rotation.x = PI*.5
	var start := global_position
	var arrival := wheel.create_tween()
	arrival.tween_method(func(t: float) -> void:
		wheel.global_position = start.lerp(target_position,t)+Vector3.UP*.5
		wheel.rotation.z = t*TAU*2
	,0.0,1.0,.5)
	for i in 6:
		CombatEffects.play_impact_ring(get_parent(),start.lerp(target_position,float(i)/5),SpiritPalette.LANTERN_FLAME,.25,.32,24,6,.08,float(i)*.1,.65,Vector3(2,1,2),"CinderTrail")
	arrival.tween_callback(wheel.queue_free)
	return arrival
