extends Node3D
## Recoil affects the visual root while each character animates its inner rig.

const FLASH_SHADER = preload("res://materials/impact_flash.gdshader")
const DURATION := .28
var _visual: Node3D
var _origin: Vector3
var _rest_tilt := 0.0
var _overlays: Dictionary[MeshInstance3D, Material] = {}
var _flash: ShaderMaterial
var _tween: Tween

func prepare(visual: Node3D) -> void:
	name = "HitReaction"
	visual.get_parent().add_child(self)
	_visual = visual
	_origin = visual.position
	_rest_tilt = visual.rotation.z

func play_hit(direction: Vector3, color: Color, strength: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _flash == null:
		_flash = ShaderMaterial.new()
		_flash.shader = FLASH_SHADER
		var meshes := _visual.find_children("*", "MeshInstance3D", true, false)
		if _visual is MeshInstance3D:
			meshes.append(_visual)
		for node in meshes:
			var instance := node as MeshInstance3D
			_overlays[instance] = instance.material_overlay
	for instance in _overlays:
		if is_instance_valid(instance):
			instance.material_overlay = _flash
	_flash.set_shader_parameter("impact_color", color)
	_flash.set_shader_parameter("intensity", .85)
	var local_direction: Vector3 = _visual.get_parent().global_basis.inverse() * direction
	var recoil := Vector3(local_direction.x, 0, local_direction.z).normalized() * .16 * strength
	_visual.position = _origin + recoil
	_visual.rotation.z = _rest_tilt - recoil.x * .35
	_tween = create_tween()
	_tween.tween_property(_visual, "position", _origin, DURATION).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_visual, "rotation:z", _rest_tilt, DURATION)
	_tween.parallel().tween_method(func(value: float) -> void: _flash.set_shader_parameter("intensity", value), .85, 0.0, DURATION)
	_tween.tween_callback(_restore_overlays)

func _restore_overlays() -> void:
	for instance in _overlays:
		if is_instance_valid(instance):
			instance.material_overlay = _overlays[instance]
