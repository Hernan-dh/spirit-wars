extends Node3D
## Frozen terrain belongs to the caster's team until its next turn.
var cells: Dictionary[Vector2i,int] = {}
var _markers: Dictionary[Vector2i,Node3D] = {}

func freeze(footprint: Array[Vector2i], team: int, position_for: Callable) -> void:
	for cell in footprint:
		cells[cell] = team
		if _markers.has(cell):
			continue
		var marker := MeshInstance3D.new()
		var ice := CylinderMesh.new()
		ice.top_radius = .85
		ice.bottom_radius = .85
		ice.height = .035
		ice.radial_segments = 6
		marker.mesh = ice
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(.55,.85,1,.48)
		marker.material_override = material
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
		marker.global_position = position_for.call(cell)+Vector3.UP*.06
		for i in 3:
			var crystal := MeshInstance3D.new()
			var shape := PrismMesh.new()
			shape.size = Vector3(.12,.35+i*.10,.12)
			crystal.mesh = shape
			crystal.material_override = material
			crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			marker.add_child(crystal)
			crystal.position = Vector3((i-1)*.32,.15,.35)
		_markers[cell] = marker

func expire(team: int) -> void:
	for cell in cells.keys():
		if cells[cell] == team:
			_markers[cell].queue_free()
			_markers.erase(cell)
			cells.erase(cell)
