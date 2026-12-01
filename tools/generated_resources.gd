extends RefCounted

const MESH_DIR := "res://generated/meshes"
const MATERIAL_DIR := "res://generated/materials"

const RESOURCE_KIND_MESH := "mesh"
const RESOURCE_KIND_MATERIAL := "material"

static var _resource_paths: Dictionary = {}
static var _used_paths: Dictionary = {}
static var _content_paths: Dictionary = {}

static func reset() -> void:
	_resource_paths.clear()
	_used_paths.clear()
	_content_paths.clear()
	refresh_resource_paths()

const LEGACY_PATH_PREFIX := "res://scenes/generated/"

static func refresh_resource_paths() -> void:
	# Assets were moved out of scenes/generated once. Only resave files that
	# still contain the legacy path so unrelated builds stay isolated.
	_refresh_directory(MESH_DIR)
	_refresh_directory(MATERIAL_DIR)

static func _refresh_directory(directory: String) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			var extension := entry.get_extension().to_lower()
			if extension == "res" or extension == "tres":
				var path := directory.path_join(entry)
				if not _contains_legacy_path(path):
					entry = dir.get_next()
					continue
				var resource := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
				if resource != null:
					resource.resource_path = path
					var error := ResourceSaver.save(resource, path, ResourceSaver.FLAG_CHANGE_PATH)
					assert(error == OK, "Could not refresh resource path for " + path)
		entry = dir.get_next()
	dir.list_dir_end()

static func _contains_legacy_path(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var data := file.get_buffer(file.get_length())
	return data.hex_encode().contains(LEGACY_PATH_PREFIX.to_utf8_buffer().hex_encode())

static func externalize(root: Node, scene_path: String) -> void:
	_ensure_dir(MESH_DIR)
	_ensure_dir(MATERIAL_DIR)
	var scene_base := scene_path.get_file().get_basename().to_snake_case()
	_visit(root, root, scene_base)

static func _ensure_dir(path: String) -> void:
	var error := DirAccess.make_dir_recursive_absolute(path)
	assert(error == OK or error == ERR_ALREADY_EXISTS, "Could not create " + path)

static func _visit(node: Node, root: Node, scene_base: String) -> void:
	if node != root and not node.scene_file_path.is_empty():
		return
	var node_path := _node_path(node, root)
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		instance.material_override = _externalize_material(instance.material_override, scene_base + "_" + node_path + "_material")
		instance.material_overlay = _externalize_material(instance.material_overlay, scene_base + "_" + node_path + "_overlay")
		instance.mesh = _externalize_mesh(instance.mesh, scene_base + "_" + node_path)
	elif node is MultiMeshInstance3D:
		var batch := node as MultiMeshInstance3D
		batch.material_override = _externalize_material(batch.material_override, scene_base + "_" + node_path + "_material")
		batch.material_overlay = _externalize_material(batch.material_overlay, scene_base + "_" + node_path + "_overlay")
		if batch.multimesh != null:
			batch.multimesh.mesh = _externalize_mesh(batch.multimesh.mesh, scene_base + "_" + node_path)
	for child in node.get_children():
		_visit(child, root, scene_base)

static func _node_path(node: Node, root: Node) -> String:
	if node == root:
		return "root"
	var parts: Array[String] = []
	var current := node
	while current != null and current != root:
		parts.push_front(current.name)
		current = current.get_parent()
	return "/".join(parts).to_snake_case()

static func _externalize_mesh(mesh: Mesh, fallback_name: String) -> Mesh:
	return _externalize_resource(mesh, RESOURCE_KIND_MESH, MESH_DIR, ".res", fallback_name) as Mesh

static func _externalize_material(material: Material, fallback_name: String) -> Material:
	return _externalize_resource(material, RESOURCE_KIND_MATERIAL, MATERIAL_DIR, ".tres", fallback_name) as Material

static func _externalize_resource(resource: Resource, kind: String, directory: String, extension: String, fallback_name: String) -> Resource:
	if resource == null:
		return null
	if _resource_paths.has(resource):
		return _resource_paths[resource]
	var content_key := kind + ":" + _resource_signature(resource, kind)
	if not resource.resource_path.is_empty():
		_resource_paths[resource] = resource
		_used_paths[resource.resource_path] = resource
		_content_paths[content_key] = resource.resource_path
		return resource
	if _content_paths.has(content_key):
		var shared: Resource = _used_paths[_content_paths[content_key]]
		_resource_paths[resource] = shared
		return shared
	var base := _resource_base(resource.resource_name, fallback_name)
	var path := _unique_path(directory, base, extension, resource)
	resource.resource_path = path
	var flags := ResourceSaver.FLAG_CHANGE_PATH | (ResourceSaver.FLAG_COMPRESS if kind == RESOURCE_KIND_MESH else 0)
	var error := ResourceSaver.save(resource, path, flags)
	assert(error == OK, "Could not save %s %s" % [kind, path])
	_resource_paths[resource] = resource
	_used_paths[path] = resource
	_content_paths[content_key] = path
	return resource

static func _resource_signature(resource: Resource, kind: String) -> String:
	if kind == RESOURCE_KIND_MESH:
		return _mesh_signature(resource as Mesh)
	return _material_signature(resource as Material)

static func _resource_base(resource_name: String, fallback_name: String) -> String:
	var candidate := fallback_name if resource_name.begins_with("Combined_") else resource_name
	var base := candidate.to_snake_case() if not candidate.is_empty() else fallback_name.to_snake_case()
	base = base.validate_filename()
	if base.is_empty():
		base = "resource"
	return base

static func _unique_path(directory: String, base: String, extension: String, resource: Resource) -> String:
	var candidate := directory.path_join(base + extension)
	var suffix := 2
	while _used_paths.has(candidate) and _used_paths[candidate] != resource:
		candidate = directory.path_join("%s_%d%s" % [base, suffix, extension])
		suffix += 1
	return candidate

static func _mesh_signature(mesh: Mesh) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(mesh.get_class()))
	var surfaces := mesh.get_surface_count()
	ctx.update(var_to_bytes(surfaces))
	for surface in surfaces:
		if mesh is ArrayMesh:
			var array_mesh := mesh as ArrayMesh
			ctx.update(var_to_bytes(array_mesh.surface_get_primitive_type(surface)))
			ctx.update(var_to_bytes(array_mesh.surface_get_name(surface)))
			ctx.update(var_to_bytes(array_mesh.surface_get_blend_shape_arrays(surface)))
		ctx.update(var_to_bytes(mesh.surface_get_arrays(surface)))
		var material := mesh.surface_get_material(surface)
		ctx.update(var_to_bytes(_material_signature(material) if material != null else "none"))
	return ctx.finish().hex_encode()

static func _material_signature(material: Material) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(material.get_class()))
	for property in material.get_property_list():
		if not (property.usage & PROPERTY_USAGE_STORAGE):
			continue
		if property.name in ["resource_path", "resource_name", "resource_scene_unique_id", "script"]:
			continue
		_update_signature_value(ctx, property.name, material.get(property.name))
	return ctx.finish().hex_encode()

static func _update_signature_value(ctx: HashingContext, property_name: String, value: Variant) -> void:
	ctx.update(property_name.to_utf8_buffer())
	if value == null:
		ctx.update(var_to_bytes("null"))
	elif value is Resource:
		var resource := value as Resource
		ctx.update(var_to_bytes(resource.resource_path if not resource.resource_path.is_empty() else resource.get_class()))
	elif value is Object:
		ctx.update(var_to_bytes((value as Object).get_class()))
	else:
		ctx.update(var_to_bytes(value))

static func cleanup_scene(scene_path: String) -> void:
	var scene_base := scene_path.get_file().get_basename().to_snake_case()
	# A shorter scene base can prefix a different scene's resources (for example
	# the "lotus" prop and the "lotus_guardian_visual" unit). Leave those alone.
	var foreign_bases := _foreign_scene_bases(scene_base)
	_cleanup_directory(MESH_DIR, scene_base, foreign_bases)
	_cleanup_directory(MATERIAL_DIR, scene_base, foreign_bases)

static var _scene_bases: Array[String] = []

static func _foreign_scene_bases(own_base: String) -> Array[String]:
	if _scene_bases.is_empty():
		_collect_scene_bases("res://scenes")
	var result: Array[String] = []
	for base in _scene_bases:
		if base.length() > own_base.length() and base != own_base:
			result.append(base)
	return result

static func _collect_scene_bases(directory: String) -> void:
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		var path := directory.path_join(entry)
		if dir.current_is_dir():
			_collect_scene_bases(path)
		elif entry.get_extension() == "tscn":
			_scene_bases.append(entry.get_basename().to_snake_case())
		entry = dir.get_next()
	dir.list_dir_end()

static func _cleanup_directory(directory: String, scene_base: String, foreign_bases: Array[String]) -> void:
	var stale: Array[String] = []
	var dir := DirAccess.open(directory)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			var stem := entry.get_basename()
			var path := directory.path_join(entry)
			if (stem == scene_base or stem.begins_with(scene_base + "_")) and not _used_paths.has(path) and not _belongs_to_foreign_scene(stem, foreign_bases):
				stale.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()
	for stale_entry in stale:
		var error := dir.remove(stale_entry)
		assert(error == OK, "Could not remove stale generated resource " + directory.path_join(stale_entry))

static func _belongs_to_foreign_scene(stem: String, foreign_bases: Array[String]) -> bool:
	for base in foreign_bases:
		if stem == base or stem.begins_with(base + "_"):
			return true
	return false
