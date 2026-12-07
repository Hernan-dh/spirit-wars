extends Node3D
## Visual lifetime follows combat flags, including consumption and turn expiry.

const CombatEffects = preload("res://scripts/combat_effects.gd")
const Palette = preload("res://scripts/spirit_palette.gd")
const WARD_SHADER = preload("res://materials/lotus_ward.gdshader")

var _ward: Node3D
var _mark: Node3D
var _bind: Node3D
var _frozen: Node3D
var _miasma: Node3D
var _time := 0.0

func _init() -> void:
	name = "StatusManifestations"
	set_process(false)

func sync(warded: bool, marked: bool, bound: bool, miasma: bool, frozen := false) -> void:
	if warded and _ward == null:
		_ward = _build_ward()
	if marked and _mark == null:
		_mark = _build_mark()
	if bound and _bind == null:
		_bind = _build_bind()
	if miasma and _miasma == null:
		_miasma = _build_miasma()
	if _miasma != null:
		_miasma.visible = miasma
	if frozen and _frozen == null:
		_frozen = _group("Frozen")
		for i in 3:
			_ring(_frozen,"IceBand%d"%i,.63,.2+i*.27,Color("b1edff"))
	if _frozen != null:
		_frozen.visible = frozen
	if _ward != null:
		_ward.visible = warded
	if _mark != null:
		_mark.visible = marked
	if _bind != null:
		_bind.visible = bound
	set_process(warded or marked or bound or miasma)

func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_miasma) and _miasma.visible:
		_miasma.rotation.y = _time * .7
	if is_instance_valid(_ward) and _ward.visible:
		var pulse := 1.0 + sin(_time * 2.0) * .025
		_ward.scale = Vector3.ONE * pulse
	if is_instance_valid(_mark) and _mark.visible:
		_mark.rotation.y = _time * .8
		_mark.position.y = 2.7 + sin(_time * 2.3) * .06
	if is_instance_valid(_bind) and _bind.visible:
		_bind.rotation.y = -_time * .45

func _group(title: String) -> Node3D:
	var group := Node3D.new()
	group.name = title
	add_child(group)
	return group

func _mesh(parent: Node3D, title: String, geometry: Mesh, material: Material, position := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = title
	instance.mesh = geometry
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	instance.position = position
	return instance

func _ring(parent: Node3D, title: String, radius: float, height: float, color: Color) -> MeshInstance3D:
	var geometry := CombatEffects.ring_mesh(radius - .018, radius + .018, 40, 6)
	return _mesh(parent, title, geometry, CombatEffects.unshaded_material(color), Vector3.UP * height)

func _build_ward() -> Node3D:
	var group := _group("LotusWard")
	var geometry := SphereMesh.new()
	geometry.radius = .90
	geometry.height = 1.80
	geometry.radial_segments = 32
	geometry.rings = 16
	var material := ShaderMaterial.new()
	material.shader = WARD_SHADER
	material.set_shader_parameter("ward_color", Palette.LOTUS_WARD)
	material.set_shader_parameter("intensity", .85)
	var shield := _mesh(group, "ProtectiveShell", geometry, material, Vector3.UP * 1.25)
	shield.scale.y = 1.45
	_ring(group, "LotusCircle", .74, .11, Palette.LOTUS_WARD)
	return group

func _build_mark() -> Node3D:
	var group := _group("MirageMark")
	group.position.y = 2.7
	var color := Palette.KITSUNE_IMPACT
	_ring(group, "FoxfireHalo", .28, 0.0, color)
	var crossed := _ring(group, "SacredSigil", .20, .015, color)
	crossed.rotation.x = PI * .5
	var geometry := SphereMesh.new()
	geometry.radius = .055
	geometry.height = .20
	geometry.radial_segments = 8
	geometry.rings = 4
	for i in 3:
		var angle := TAU * i / 3.0
		_mesh(group, "Foxfire%d" % i, geometry, CombatEffects.unshaded_material(color), Vector3(cos(angle)*.44, .02, sin(angle)*.44))
	return group

func _build_bind() -> Node3D:
	var group := _group("BindingSeal")
	var color := Color("ffbd59")
	_ring(group, "SealedGround", .79, .10, color)
	for i in 3:
		var angle := TAU * i / 3.0
		var chain := _ring(group, "BindingBand%d" % i, .66, .40 + i * .12, color)
		chain.rotation.x = .20 * sin(angle)
		chain.rotation.z = .20 * cos(angle)
		var charm := Node3D.new()
		group.add_child(charm)
		charm.position = Vector3(cos(angle)*.77, .82, sin(angle)*.77)
		charm.rotation.y = -angle
		var paper := BoxMesh.new()
		paper.size = Vector3(.16, .30, .012)
		_mesh(charm, "Talisman", paper, CombatEffects.unshaded_material(color))
		var stroke := BoxMesh.new()
		stroke.size = Vector3(.016, .23, .016)
		var ink := CombatEffects.unshaded_material(Color("b82f32"))
		_mesh(charm, "SealSpine", stroke, ink)
		for j in 3:
			var crossbar := BoxMesh.new()
			crossbar.size = Vector3(.11, .012, .016)
			_mesh(charm, "SealStroke%d" % j, crossbar, ink, Vector3(0, (j-1)*.065, 0))
	return group

func _build_miasma() -> Node3D:
	var group := _group("MiasmaCoating")
	_ring(group, "VenomVortex", .69, .20, Palette.MIASMA)
	var geometry := SphereMesh.new()
	geometry.radius = .075
	geometry.height = .18
	geometry.radial_segments = 8
	geometry.rings = 4
	var material := CombatEffects.transparent_unshaded_material(Color(.46, .9, .22, .65))
	for i in 8:
		var angle := TAU * i / 8.0
		_mesh(group, "MiasmaMote%d" % i, geometry, material, Vector3(cos(angle)*.64, .38 + (i%3)*.20, sin(angle)*.64))
	return group
