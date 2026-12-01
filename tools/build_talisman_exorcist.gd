extends "res://tools/organic_unit_builder.gd"
## Bake the Exorcist's editable character geometry.

func _initialize() -> void:
	begin_visual("ExorcistVisual")
	var ivory := material("eee1d5")
	var shade := material("b7a8b7")
	var ink := material("252139")
	var silk := material("ab2529")
	var gold := material("e5a34d", .12, .5)
	var skin := material("ca9074")
	var body := node(visual, "BodyRig")
	# Layer the dark underskirt and two open ivory robe panels.
	bell(body, "Underskirt", Vector3(0, .61, 0), .45, .21, .95, ink, Vector3(1, 1, .72))
	for side in [-1, 1]:
		var panel := node(body, "RobePanel%d" % side, Vector3(side * .22, .67, -.11))
		panel.rotation.z = side * .16
		oval(panel, "IvorySilk", Vector3.ZERO, Vector3(.22, .53, .23), ivory)
		oval(panel, "RedHem", Vector3(0, -.37, -.115), Vector3(.19, .064, .12), silk)
		oval(panel, "Boot", Vector3(0, -.55, -.02), Vector3(.14, .095, .23), ink)
		for i in 3:
			var trim := oval(panel, "EmbroideredSeal%d" % i, Vector3(side * (i - 1) * .065, -.26 + i * .05, -.211), Vector3(.052, .018, .012), silk)
			trim.rotation.z = side * (i - 1) * .7
	oval(body, "Jacket", Vector3(0, 1.43, 0), Vector3(.32, .39, .23), ivory)
	for side in [-1, 1]:
		var lapel := oval(body, "Lapel%d" % side, Vector3(side * .097, 1.46, -.213), Vector3(.032, .23, .018), silk)
		lapel.rotation.z = side * -.48
		var sleeve := node(body, "Sleeve%d" % side, Vector3(side * .34, 1.42, 0))
		sleeve.rotation.z = side * .48
		bell(sleeve, "Silk", Vector3(0, -.19, 0), .22, .14, .46, ivory, Vector3(1, 1, .84))
		bell(sleeve, "Lining", Vector3(0, -.40, 0), .224, .215, .055, shade, Vector3(1, 1, .84))
		oval(sleeve, "Hand", Vector3(0, -.40, -.11), Vector3(.085, .10, .079), skin)
	oval(body, "Sash", Vector3(0, 1.16, 0), Vector3(.33, .105, .26), ink)
	oval(body, "GoldKnot", Vector3(0, 1.15, -.251), Vector3(.085, .065, .036), gold)
	oval(body, "Hair", Vector3(0, 1.83, .045), Vector3(.194, .26, .169), ink)
	oval(body, "Face", Vector3(0, 1.82, -.079), Vector3(.154, .19, .137), skin)
	for side in [-1, 1]:
		oval(body, "Eye%d" % side, Vector3(side * .052, 1.831, -.203), Vector3(.029, .012, .015), ink)
		var lock_node := oval(body, "HairLock%d" % side, Vector3(side * .132, 1.75, -.042), Vector3(.060, .233, .093), ink)
		lock_node.rotation.z = side * .13
	var hat := node(body, "Hat", Vector3(0, 2.08, 0))
	hat.rotation.x = -.085
	bell(hat, "GoldBrim", Vector3.ZERO, .536, .49, .034, gold)
	bell(hat, "ConicalCrown", Vector3(0, .092, 0), .524, .083, .19, ink)
	oval(hat, "Finial", Vector3(0, .197, 0), Vector3(.07, .035, .07), gold)
	for side in [-1, 1]:
		var ribbon := node(body, "Ribbon%d" % side, Vector3(side * .20, 1.19, .16))
		sweep(ribbon, "TrailingSilk", [Vector3.ZERO, Vector3(side * .32, -.09, .19), Vector3(side * .51, -.33, .31), Vector3(side * .61, -.42, .23)], [.10, .105, .076, .012], [.016, .014, .010, .005], silk, 6)
	merge_children(hat)
	for child: Node3D in body.get_children().filter(func(child): return child is Node3D and (String(child.name).begins_with("RobePanel") or String(child.name).begins_with("Sleeve"))):
		merge_children(child)
	own_tree(visual)
	save_visual("res://scenes/units/exorcist_visual.tscn")

func bell(parent: Node3D, title: String, pos: Vector3, bottom: float, top: float, height: float, mat: Material, stretch := Vector3.ONE) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.bottom_radius = bottom
	cylinder.top_radius = top
	cylinder.height = height
	cylinder.radial_segments = 24
	cylinder.rings = 1
	mesh(parent, title, cylinder, mat, pos).scale = stretch
