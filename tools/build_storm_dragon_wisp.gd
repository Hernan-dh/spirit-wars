extends "res://tools/organic_unit_builder.gd"
## Bake an airborne serpentine storm spirit from the unit concept.

func _initialize() -> void:
	begin_visual("StormDragonVisual")
	var blue := material("526fc4", .22, .22)
	var belly := material("b6c6fb", .30)
	var violet := material("8964cf", .34)
	var glow := material("9cdfff", 1.5)
	var dark := material("172545")
	var body := node(visual, "DragonBody")
	var controls: Array[Vector3] = [Vector3(-.12,.32,.13), Vector3(-.42,.57,.08), Vector3(.36,.92,.03), Vector3(.30,1.18,0), Vector3(-.30,1.50,0), Vector3(-.31,1.85,0), Vector3(.12,2.10,-.05)]
	var path := smooth_path(controls, 7)
	var widths: Array[float] = []
	var depths: Array[float] = []
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		widths.append(.018 + .14 * sin(t * PI * .78))
		depths.append(widths[-1] * .82)
	sweep(body, "SerpentineScales", path, widths, depths, blue, 12)
	var underside: Array[Vector3] = []
	for point in path:
		underside.append(point + Vector3(0, -.01, -.105))
	var small_widths: Array[float] = []
	for width in widths:
		small_widths.append(width * .50)
	sweep(body, "LuminousBelly", underside, small_widths, small_widths, belly, 8)
	for i in range(5, path.size() - 2, 4):
		var p := path[i]
		tuft(body, "DorsalFlame%d" % i, [p, p + Vector3(-.13,.14,.11), p + Vector3(-.28,.25,.18)], .07, violet)
		strand(body, "ElectricVein%d" % i, [p + Vector3(.01,0,-.13), p + Vector3(-.07,.04,-.14), p + Vector3(.04,.09,-.11)], .012, glow)
	var head := node(body, "DragonHead", Vector3(.12,2.10,-.05))
	oval(head, "Skull", Vector3.ZERO, Vector3(.21,.17,.22), blue)
	oval(head, "Muzzle", Vector3(0,-.04,-.23), Vector3(.14,.095,.20), belly)
	oval(head, "OpenMouth", Vector3(0,-.10,-.24), Vector3(.116,.043,.17), dark)
	oval(head, "LowerJaw", Vector3(0,-.146,-.22), Vector3(.11,.033,.16), blue)
	for side in [-1,1]:
		oval(head, "Eye%d" % side, Vector3(side*.157,.035,-.142), Vector3(.043,.026,.033), glow)
		var brow := oval(head, "Brow%d" % side, Vector3(side*.154,.072,-.125), Vector3(.071,.022,.055), violet)
		brow.rotation.z = side * -.4
		tuft(head, "Horn%d" % side, [Vector3(side*.13,.11,.02),Vector3(side*.23,.29,.09),Vector3(side*.18,.42,.17)], .075, belly)
		for i in 4:
			var start := Vector3(side*.16,.03 + i*.025,.03 + i*.045)
			tuft(head, "Mane%d_%d" % [side,i], [start, start+Vector3(side*.20,.11,.10), start+Vector3(side*.38,.17,.28)], .10, violet if i%2 else glow)
		strand(head, "Whisker%d" % side, [Vector3(side*.10,-.035,-.30),Vector3(side*.30,-.03,-.38),Vector3(side*.41,.10,-.24)], .014, glow)
	for i in 5:
		var angle := i * TAU / 5
		oval(visual,"StormMote%d"%i, Vector3(cos(angle)*.48,.25+sin(angle)*.09,sin(angle)*.48),Vector3(.045,.035,.045),glow)
	merge_children(head)
	own_tree(visual)
	save_visual("res://scenes/units/storm_dragon_visual.tscn")
