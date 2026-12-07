extends "res://tools/organic_unit_builder.gd"
func _initialize() -> void:
	begin_visual("WanyudoVisual")
	var wood := material("74391d")
	var iron := material("393341",0,.6)
	var gold := material("bc8850",0,.5)
	var red := material("a82c21")
	var fire := material("ff9b28",1.2)
	var eye := material("ffe47c",1.0)
	var wheel := node(visual,"Wheel",Vector3(0,1.05,0))
	for spec in [[1.0,.16,iron],[.80,.06,gold],[1.10,.06,fire]]:
		var ring := torus(wheel,"Rim",Vector3.ZERO,spec[0],spec[1],spec[2])
		ring.rotation.x = PI*.5
	for i in 8:
		var a := TAU*i/8
		var spoke := BoxMesh.new()
		spoke.size = Vector3(.14,1.65,.17)
		mesh(wheel,"Spoke%d"%i,spoke,wood).rotation.z = a
		oval(wheel,"Rivet%d"%i,Vector3(cos(a)*.99,sin(a)*.99,-.10),Vector3(.065,.065,.045),gold)
		tuft(wheel,"Flame%d"%i,[Vector3(cos(a),sin(a),0)*1.08,Vector3(cos(a+.16),sin(a+.16),0)*1.30,Vector3(cos(a+.28),sin(a+.28),0)*1.48],.12,fire)
	var face := node(visual,"Face",Vector3(0,1.05,-.20))
	oval(face,"Mask",Vector3.ZERO,Vector3(.39,.45,.19),red)
	for side in [-1,1]:
		oval(face,"Eye%d"%side,Vector3(side*.16,.10,-.17),Vector3(.10,.055,.045),eye)
		var brow := oval(face,"Brow%d"%side,Vector3(side*.16,.19,-.16),Vector3(.16,.06,.06),red)
		brow.rotation.z = side*.35
		tuft(face,"Fang%d"%side,[Vector3(side*.22,-.12,-.16),Vector3(side*.22,-.27,-.22),Vector3(side*.14,-.22,-.24)],.07,eye)
	oval(face,"Nose",Vector3(0,-.02,-.23),Vector3(.10,.11,.10),gold)
	oval(face,"Mouth",Vector3(0,-.22,-.17),Vector3(.15,.07,.055),iron)
	merge_children(face)
	own_tree(visual)
	save_visual("res://scenes/units/wanyudo_visual.tscn")
