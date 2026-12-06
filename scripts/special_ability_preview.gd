extends Node3D
## Pooled overlays for the hovered special's footprint and affected units.

var _hexes: Array[MeshInstance3D] = []
var _units: Array[MeshInstance3D] = []
var _hex_mesh: CylinderMesh
var _unit_mesh: TorusMesh
var _hex_material: StandardMaterial3D
var _unit_material: StandardMaterial3D

func _init() -> void:
	name = "SpecialAbilityPreview"
	_hex_mesh = CylinderMesh.new()
	_hex_mesh.top_radius = .80
	_hex_mesh.bottom_radius = .80
	_hex_mesh.height = .025
	_hex_mesh.radial_segments = 6
	_hex_material = StandardMaterial3D.new()
	_hex_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hex_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hex_material.albedo_color = Color(1.0, .67, .18, .38)
	_unit_mesh = TorusMesh.new()
	_unit_mesh.inner_radius = .20
	_unit_mesh.outer_radius = .27
	_unit_mesh.rings = 24
	_unit_mesh.ring_segments = 6
	_unit_material = StandardMaterial3D.new()
	_unit_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_unit_material.no_depth_test = true
	_unit_material.albedo_color = Color("ffcc66")

func show_effect(cells: PackedVector3Array, units: PackedVector3Array) -> void:
	_update_markers(_hexes, cells, _hex_mesh, _hex_material, .08)
	_update_markers(_units, units, _unit_mesh, _unit_material, 2.7)

func clear() -> void:
	for marker in _hexes:
		marker.hide()
	for marker in _units:
		marker.hide()

func _update_markers(markers: Array[MeshInstance3D], positions: PackedVector3Array, geometry: Mesh, mat: Material, height: float) -> void:
	while markers.size() < positions.size():
		var marker := MeshInstance3D.new()
		marker.mesh = geometry
		marker.material_override = mat
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
		markers.append(marker)
	for i in markers.size():
		markers[i].visible = i < positions.size()
		if i < positions.size():
			markers[i].global_position = positions[i] + Vector3.UP * height
