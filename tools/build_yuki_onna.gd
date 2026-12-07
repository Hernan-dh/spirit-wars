extends "res://tools/organic_unit_builder.gd"
## Bake Yuki-onna's layered kimono, swept hair, and snow ornaments.
func _initialize() -> void:
	begin_visual("YukiOnnaVisual")
	var silk := material("869bd9", .03)
	var pale := material("d8e6ff", .08)
	var dark := material("24314f")
	var skin := material("eef5ff")
	var gold := material("d6b263", .08, .4)
	var ice := material("b1edff", .65)
	var body := node(visual, "Kimono")
	var skirt := CylinderMesh.new()
	skirt.bottom_radius = .52
	skirt.top_radius = .22
	skirt.height = 1.10
	skirt.radial_segments = 24
	skirt.rings = 1
	mesh(body, "FlowingSkirt", skirt, silk, Vector3(0,.70,0))
	oval(body, "Bodice", Vector3(0,1.48,0), Vector3(.26,.33,.20), silk)
	for side in [-1,1]:
		var lapel := oval(body,"WhiteLapel%d"%side,Vector3(side*.09,1.5,-.18),Vector3(.03,.26,.025),pale)
		lapel.rotation.z = side*-.44
		var sleeve := node(body,"Sleeve%d"%side,Vector3(side*.34,1.40,0))
		sleeve.rotation.z = side*.40
		oval(sleeve,"Silk",Vector3(0,-.17,0),Vector3(.20,.35,.18),silk)
		oval(sleeve,"Cuff",Vector3(0,-.37,-.07),Vector3(.18,.06,.15),pale)
		oval(sleeve,"Hand",Vector3(0,-.39,-.17),Vector3(.065,.09,.065),skin)
		for i in 3:
			snowflake(sleeve,Vector3(0,-.10-i*.09,-.18),.065,ice)
	oval(body,"Obi",Vector3(0,1.23,-.01),Vector3(.28,.085,.22),gold)
	oval(body,"ObiFlower",Vector3(0,1.23,-.22),Vector3(.065,.065,.035),ice)
	oval(body,"Hair",Vector3(0,1.90,.07),Vector3(.22,.25,.19),dark)
	oval(body,"Face",Vector3(0,1.88,-.08),Vector3(.16,.20,.135),skin)
	for side in [-1,1]:
		oval(body,"Eye%d"%side,Vector3(side*.055,1.90,-.206),Vector3(.027,.012,.014),dark)
		sweep(body,"LongHair%d"%side,[Vector3(side*.17,1.98,.10),Vector3(side*.24,1.65,.16),Vector3(side*.28,1.26,.21),Vector3(side*.40,.90,.22)],[.09,.10,.08,.02],[.08,.07,.05,.01],dark)
		snowflake(body,Vector3(side*.21,2.03,-.08),.11,ice)
	for i in 7:
		snowflake(body,Vector3(sin(i*1.7)*.28,.32+i*.10,-.40+i*.018),.07,pale)
	own_tree(visual)
	save_visual("res://scenes/units/yuki_onna_visual.tscn")

func snowflake(parent: Node3D, pos: Vector3, radius: float, mat: Material) -> void:
	var flake := node(parent,"Snowflake",pos)
	for i in 3:
		var bar := BoxMesh.new()
		bar.size = Vector3(radius*2,.014,.012)
		mesh(flake,"Arm%d"%i,bar,mat).rotation.z = i*PI/3
