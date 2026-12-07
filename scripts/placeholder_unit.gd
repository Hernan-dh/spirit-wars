@tool
class_name PlaceholderUnit
extends StaticBody3D
## Shared tactical pawn. Team identity stays visible while selected.
const SpiritPalette = preload("res://scripts/spirit_palette.gd")
const CombatEffects = preload("res://scripts/combat_effects.gd")

const HitReaction = preload("res://scripts/hit_reaction.gd")
const SummoningEffect = preload("res://scripts/summoning_effect.gd")
const DefeatEffect = preload("res://scripts/defeat_effect.gd")
const StatusManifestations = preload("res://scripts/status_manifestations.gd")

signal attack_released(special: bool)
signal attack_impacted(special: bool)
signal attack_completed(special: bool)

const BASIC_IMPACT_HEIGHT := 1.0

enum Team { JADE, EMBER }
enum Special { KNOCKBACK, MARK, WARD, SPLASH, BIND, CHAIN, CINDER, FROST }

const TEAM_NAMES := ["Jade", "Ember"]
const TEAM_COLORS := SpiritPalette.TEAM_COLORS
const TEAM_SIGILS := ["◆", "▲"]
const BADGE_PIXEL_RATIO := .00070
const MOVE_STEP_TIME := .23
const WINDUP_TIME := .15
const RELEASE_TIME := .10

var _team_material: StandardMaterial3D
var _team_material_team := -1

static func name_for(value: int) -> String:
	if value < 0 or value >= TEAM_NAMES.size():
		return "Unknown"
	return String(TEAM_NAMES[value])

static func color_for(value: int) -> Color:
	if value < 0 or value >= TEAM_COLORS.size():
		return Color.WHITE
	return TEAM_COLORS[value]

static func other_team(value: Team) -> Team:
	return Team.EMBER if value == Team.JADE else Team.JADE

@export var team: Team = Team.JADE:
	set(value):
		team = value
		if is_node_ready():
			_update_identity()
@export_range(1, 99) var unit_number := 1:
	set(value):
		unit_number = value
		if is_node_ready():
			_update_identity()

@export var basic_attack_icon: Texture2D
@export var special_ability_icon: Texture2D

@export_range(1, 99) var max_health := 3
@export_range(1, 20) var movement_range := 3
@export_range(1, 9) var special_cooldown_turns := 1

var special_cooldown_remaining := 0

var _status_manifestations: Node3D

var _hit_reaction: Node3D
var summoning := false

var selected := false
var has_moved := false
var action_used := false
var health := 0
var frozen := false:
	set(value):
		frozen = value
		_update_health()
var miasma := false:
	set(value):
		miasma = value
		_update_health()
var warded := false:
	set(value):
		warded = value
		_update_health()
var bound := false:
	set(value):
		bound = value
		_update_health()
var marked := false:
	set(value):
		marked = value
		_update_health()

# The board moves the pawn along valid cells; each character poses its own rig.
var motion_root: Node3D
var move_phase := 0.0
var move_weight := 0.0
var attack_pose := 0.0
var casting_special := false

func _ready() -> void:
	health = max_health
	special_cooldown_remaining = 0
	if not Engine.is_editor_hint():
		_status_manifestations = StatusManifestations.new()
		add_child(_status_manifestations)
	_update_identity()
	set_selected(false)
	if not Engine.is_editor_hint():
		summoning = true
		$Badge.hide()
		# Derived units finish creating their rigs before their materials are captured.
		_prepare_hit_reaction.call_deferred()
		_summon.call_deferred()

func _prepare_hit_reaction() -> void:
	var visual := motion_root if motion_root != null else get_node("Body") as Node3D
	_hit_reaction = HitReaction.new()
	_hit_reaction.prepare(visual)

func react_to_impact(origin: Vector3, color: Color, strength: float) -> void:
	if _hit_reaction != null:
		_hit_reaction.play_hit(global_position - origin, color, strength)

func _summon() -> void:
	var effect := SummoningEffect.new()
	await effect.play(self, team_color(), (unit_number - 1) * SummoningEffect.STAGGER)
	summoning = false
	if health > 0:
		$Badge.show()

func team_name() -> String:
	return name_for(team)

func team_color() -> Color:
	return color_for(team)

func display_name() -> String:
	return "%s %02d" % [team_name(), unit_number]

func ability_name() -> String:
	return "Spirit Pulse"

func basic_attack_name() -> String:
	return "Spirit Bolt"

func basic_attack_color() -> Color:
	return team_color()

func special_kind() -> Special:
	return Special.KNOCKBACK

func play_move(route: PackedVector3Array) -> void:
	var travel := create_tween()
	var origin := global_position
	for destination in route:
		travel.tween_callback(_face.bind(destination - origin))
		travel.tween_method(_move_step.bind(origin, destination), 0.0, 1.0, MOVE_STEP_TIME)
		origin = destination
	await travel.finished
	move_weight = 0.0
	move_phase = 0.0

func _move_step(progress: float, origin: Vector3, destination: Vector3) -> void:
	global_position = origin.lerp(destination, progress)
	move_phase = progress * TAU
	move_weight = sin(progress * PI)

func play_attack(target_position: Vector3, special: bool, on_impact: Callable = Callable()) -> void:
	_face(target_position - global_position)
	casting_special = special
	var strike := create_tween()
	strike.tween_property(self, "attack_pose", -1.0, WINDUP_TIME).set_trans(Tween.TRANS_SINE)
	strike.tween_property(self, "attack_pose", 1.0, RELEASE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await strike.finished
	var arrival := play_special_effect(target_position) if special else _play_basic_effect(target_position)
	attack_released.emit(special)
	await arrival.finished
	attack_impacted.emit(special)
	if on_impact.is_valid():
		await on_impact.call()
	var recover := create_tween()
	recover.tween_property(self, "attack_pose", 0.0, HitReaction.DURATION).set_trans(Tween.TRANS_SINE)
	await recover.finished
	casting_special = false
	attack_completed.emit(special)

func _face(direction: Vector3) -> void:
	if motion_root != null and Vector2(direction.x, direction.z).length_squared() > .001:
		motion_root.rotation.y = atan2(-direction.x, -direction.z)

func _update_identity() -> void:
	var material := _material_for_team(team)
	$Body.material_override = material
	$Badge.modulate = team_color()
	_update_health()

func fit_badge(view_height: float) -> void:
	$Badge.pixel_size = view_height * BADGE_PIXEL_RATIO

func _update_health() -> void:
	if not is_node_ready():
		return
	var status := ""
	if warded:
		status += " W"
	if marked:
		status += " M"
	if bound:
		status += " B"
	if miasma:
		status += " V"
	if frozen:
		status += " F"
	$Badge.text = "%s %d%s" % [TEAM_SIGILS[team], health, status]
	if _status_manifestations != null:
		_status_manifestations.sync(warded and health > 0, marked and health > 0, bound and health > 0, miasma and health > 0, frozen and health > 0)

func _material_for_team(value: Team) -> StandardMaterial3D:
	if _team_material == null or _team_material_team != value:
		_team_material = StandardMaterial3D.new()
		_team_material.resource_name = "%sTeamMaterial" % name_for(value)
		_team_material.albedo_color = color_for(value)
		_team_material.roughness = 0.55
		_team_material.emission_enabled = true
		_team_material.emission = color_for(value)
		_team_material.emission_energy_multiplier = 0.25
		_team_material_team = value
	return _team_material

func take_damage(amount: int) -> int:
	if warded and amount > 0:
		warded = false
		amount -= 1
	var previous_health := health
	health = maxi(0, health - maxi(0, amount))
	_update_health()
	if health == 0 and previous_health > 0:
		collision_layer = 0
		set_selected(false)
		$Badge.hide()
		DefeatEffect.play(self, team_color())
		hide()
	return previous_health - health

func set_selected(value: bool) -> void:
	selected = value
	$SelectionRing.visible = value
	$SelectionMarker.visible = value

func begin_turn() -> void:
	special_cooldown_remaining = maxi(0, special_cooldown_remaining - 1)
	reset_actions()

func reset_actions() -> void:
	has_moved = false
	action_used = false

# Effect hooks return the projectile arrival tween that drives combat impact.
func _play_basic_effect(target_position: Vector3) -> Tween:
	var start := basic_cast_origin()
	var end := target_position + Vector3.UP * BASIC_IMPACT_HEIGHT
	var color := basic_attack_color()
	const FLIGHT_TIME := .20
	var arrival := CombatEffects.play_projectile(get_parent(), start, end, color, .10, .26, FLIGHT_TIME, .08, 0.0, "BasicAttackBolt")
	arrival.tween_callback(func() -> void:
		CombatEffects.play_impact_ring(get_parent(), target_position, color, .22, .27,
			CombatEffects.IMPACT_RINGS, CombatEffects.IMPACT_RING_SEGMENTS, .08, 0.0, .25, Vector3(2, 1, 2), "BasicAttackHit")
	)
	return arrival

func basic_cast_origin() -> Vector3:
	return global_position + Vector3.UP * BASIC_IMPACT_HEIGHT

func play_special_effect(target_position: Vector3) -> Tween:
	return _play_basic_effect(target_position)
