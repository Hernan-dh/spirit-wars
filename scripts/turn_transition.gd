extends CanvasLayer
## A short, viewport-sized handoff announcement for the incoming team.

const FADE_IN := .16
const HOLD := .44
const FADE_OUT := .24
var _overlay: Control
var _wash: ColorRect
var _band: ColorRect
var _title: Label
var _detail: Label
var _sigil: Label

func _ready() -> void:
	name = "TurnHandoff"
	layer = 20
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_overlay)
	_wash = ColorRect.new()
	_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_wash)
	_band = ColorRect.new()
	_band.anchor_right = 1.0
	_band.anchor_top = .5
	_band.anchor_bottom = .5
	_band.offset_top = -100
	_band.offset_bottom = 100
	_band.color = Color(.018, .035, .055, .94)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_band)
	for y in [-100, 98]:
		var rule := ColorRect.new()
		rule.anchor_top = .5
		rule.anchor_bottom = .5
		rule.anchor_right = 1.0
		rule.offset_top = y
		rule.offset_bottom = y + 2
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.add_child(rule)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(center)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(rows)
	_sigil = _label(rows, 30)
	_title = _label(rows, 40)
	_detail = _label(rows, 16)
	_overlay.hide()

func _label(rows: VBoxContainer, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(label)
	return label

func play(team: int, turn: int) -> void:
	var color := PlaceholderUnit.color_for(team)
	_wash.color = Color(color, .14)
	_sigil.text = PlaceholderUnit.TEAM_SIGILS[team]
	_sigil.modulate = color
	_title.text = "%s'S TURN" % PlaceholderUnit.name_for(team).to_upper()
	_title.modulate = color
	_detail.text = "Turn %d" % turn
	_detail.modulate = Color("d6e1e2")
	for child in _overlay.get_children():
		if child is ColorRect and child != _wash and child != _band:
			child.color = Color(color, .8)
	_overlay.modulate.a = 0.0
	_overlay.show()
	var arrival := create_tween()
	arrival.tween_property(_overlay, "modulate:a", 1.0, FADE_IN).set_trans(Tween.TRANS_SINE)
	arrival.tween_interval(HOLD)
	arrival.tween_property(_overlay, "modulate:a", 0.0, FADE_OUT).set_trans(Tween.TRANS_SINE)
	await arrival.finished
	_overlay.hide()
