extends RefCounted
## Cloud guardians and sanctuary ground cover.
const AuthoringContext = preload("res://tools/battlefield/authoring_context.gd")
const GroundZones = preload("res://tools/battlefield/ground_zones.gd")
const LevelPlan = preload("res://tools/battlefield/level_plan.gd")
const Landscape = preload("res://tools/battlefield/landscape.gd")

static func guardian(ctx: AuthoringContext, parent: Node, title: String, pos: Vector3, yaw: float) -> void:
	var plan := LevelPlan.load_default()
	if plan == null:
		return
	var data: Dictionary = plan.prop_templates["guardian"]
	var n := ctx.node(parent,title,pos)
	n.rotation.y = yaw
	n.scale = Vector3.ONE*float(data["scale"])
	ctx.box(n,"WeatheredPlinth",data["plinth_position"],data["plinth_size"],"StoneDark")
	ctx.box(n,"CarvedPlinthLip",data["plinth_lip_position"],data["plinth_lip_size"],"StoneLight")
	ctx.rock(n,"Haunches",data["haunches_position"],data["haunches_size"],"Stone")
	ctx.rock(n,"UprightChest",data["chest_position"],data["chest_size"],"StoneLight")
	for side in [-1,1]:
		var foreleg_start: Vector3 = data["foreleg_start"]
		foreleg_start.x *= side
		var foreleg_end: Vector3 = data["foreleg_end"]
		foreleg_end.x *= side
		ctx.rod(n,"Foreleg%d"%side,foreleg_start,foreleg_end,float(data["foreleg_radius"]),"StoneLight",float(data["foreleg_top"]))
		var paw_position: Vector3 = data["paw_position"]
		paw_position.x *= side
		ctx.rock(n,"Paw%d"%side,paw_position,data["paw_size"],"StoneLight")
		var toe_count := int(data["toe_count"])
		for toe in range(toe_count):
			var toe_x: float = side*float(data["paw_position"].x)+(toe-(toe_count-1)*.5)*float(data["toe_spacing"])
			ctx.rock(n,"Toe%d_%d"%[side,toe],Vector3(toe_x,float(data["toe_y"]),float(data["toe_z"])),data["toe_size"],"Stone")
	ctx.rock(n,"GuardianHead",data["head_position"],data["head_size"],"StoneLight")
	ctx.rock(n,"Muzzle",data["muzzle_position"],data["muzzle_size"],"StoneLight")
	ctx.rock(n,"Nose",data["nose_position"],data["nose_size"],"StoneDark")
	ctx.box(n,"MouthCarving",data["mouth_position"],data["mouth_size"],"StoneDark")
	for side in [-1,1]:
		var ear_position: Vector3 = data["ear_position"]
		ear_position.x *= side
		ctx.rock(n,"Ear%d"%side,ear_position,data["ear_size"],"Stone")
		var eye_socket: Vector3 = data["eye_socket_position"]
		eye_socket.x *= side
		ctx.rock(n,"EyeSocket%d"%side,eye_socket,data["eye_socket_size"],"StoneDark")
		var spirit_eye: Vector3 = data["spirit_eye_position"]
		spirit_eye.x *= side
		ctx.rock(n,"SpiritEye%d"%side,spirit_eye,data["spirit_eye_size"],"SpiritDim")
		var brow: Array = []
		for point in data["brow_points"]:
			var p: Vector3 = point
			p.x *= side
			brow.append(p)
		ctx.line(n,"Brow%d"%side,brow,float(data["brow_radius"]),"StoneLight")
		var whisker: Array = []
		for point in data["whisker_points"]:
			var p: Vector3 = point
			p.x *= side
			whisker.append(p)
		ctx.line(n,"Whisker%d"%side,whisker,float(data["whisker_radius"]),"Gold")
		var fang_position: Vector3 = data["fang_position"]
		fang_position.x *= side
		ctx.cylinder(n,"Fang%d"%side,fang_position,.0,float(data["fang_top"]),float(data["fang_height"]),"Gold")
	# Repeated spiral locks give the guardian a carved cloud mane.
	var mane_count := int(data["mane_count"])
	for i in range(mane_count):
		var a := i*TAU/float(mane_count)
		var center := Vector3(cos(a)*float(data["mane_center_radius"]),float(data["mane_y"])+sin(a)*float(data["mane_y_radius"]),float(data["mane_z"]))
		var curl: Array = []
		var curl_count := int(data["mane_curl_count"])
		for j in range(curl_count):
			var t := j/float(curl_count-1)
			var radius := float(data["mane_curl_radius"])-float(data["mane_curl_taper"])*t
			curl.append(center+Vector3(cos(t*TAU*1.3)*radius,sin(t*TAU*1.3)*radius,float(data["mane_curl_z"])*t))
		ctx.line(n,"CloudMane%02d"%i,curl,float(data["mane_line_radius"]),"Stone")
	ctx.line(n,"CurledTail",data["tail_points"],float(data["tail_radius"]),"Stone")
	for side in [-1,1]:
		for j in range(int(data["relief_count"])):
			var relief_x := (j-float(data["relief_x_center"]))*float(data["relief_x_step"])
			var seal := ctx.box(n,"PlinthRelief%d_%d"%[side,j],Vector3(relief_x,float(data["relief_y"]),side*float(data["relief_z"])),data["relief_size"],"Jade")
			seal.rotation.z = PI/4

static func make_sanctuary_details(ctx: AuthoringContext, root: Node3D) -> void:
	var plan := LevelPlan.load_default()
	if plan == null:
		return
	var data: Dictionary = plan.sanctuary_details
	var details := ctx.node(root,"SanctuaryDetails")
	for spec: Dictionary in data["guardians"]:
		var position: Vector3 = spec["position"]
		guardian(ctx,details,String(spec["title"]),position,float(spec["yaw"]))
	# Low vegetation crosses the logical field boundary, without covering destinations.
	var grass_faces: Array = []
	var petal_faces: Array = []
	var boundary := PackedVector2Array()
	for point in plan.island_rim:
		boundary.append(point*plan.landscape_scale*float(data["boundary_scale"]))
	var grass_x: Vector2 = data["grass_x_range"]
	var grass_z: Vector2 = data["grass_z_range"]
	var west_garden: Dictionary = data["grass_west_garden"]
	var wetland_clear: Dictionary = data["wetland_clear"]
	var grass_height: Vector2 = data["blade_height_range"]
	for i in range(int(data["grass_samples"])):
		var p := Vector3(ctx.rng.randf_range(grass_x.x,grass_x.y),float(data["grass_y"]),ctx.rng.randf_range(grass_z.x,grass_z.y))
		if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),boundary):
			continue
		if p.x > float(west_garden["x_min"]) and p.x < float(west_garden["x_max"]) and p.z > float(west_garden["z_min"]) and p.z < float(west_garden["z_max"]):
			continue
		if p.x > float(wetland_clear["x_min"]) and p.z < float(wetland_clear["z_max"]):
			continue # Wetland water remains clear.
		if GroundZones.path_distance_reference(Vector2(p.x,p.z)) < GroundZones.VEGETATION_CLEARANCE:
			continue
		if sin(p.x*float(data["grass_frequency_x"]))+cos(p.z*float(data["grass_frequency_z"]))<float(data["grass_density_threshold"]):
			continue
		for blade in range(int(data["blades"])):
			var a := ctx.rng.randf()*TAU
			var side := Vector3(cos(a),0,sin(a))*float(data["blade_side"])
			var tip := p+Vector3(sin(a)*float(data["blade_radius"]),ctx.rng.randf_range(grass_height.x,grass_height.y),cos(a)*float(data["blade_radius"]))
			ctx.tri(grass_faces,p-side,p+side,tip)
			ctx.tri(grass_faces,p+side,p-side,tip)
		if i%int(data["petal_interval"])==0:
			var q: Vector3 = p+data["petal_offset"]
			var half_width := float(data["petal_half_width"])
			var half_depth := float(data["petal_half_depth"])
			ctx.tri(petal_faces,q+Vector3(-half_width,0,0),q+Vector3(0,0,half_depth),q+Vector3(half_width,0,0))
			ctx.tri(petal_faces,q+Vector3(-half_width,0,0),q+Vector3(half_width,0,0),q+Vector3(0,0,-half_depth))
	ctx.surface(details,"MeadowGrassAndCreviceShoots",grass_faces,"Grass")
	ctx.surface(details,"WindblownPetals",petal_faces,"BlossomDark")
	# Rubble and ferns feather the terrain into the garden rather than framing a board.
	var rubble_x: Vector2 = data["rubble_x_range"]
	var rubble_z: Vector2 = data["rubble_z_range"]
	var rubble_size_x: Vector2 = data["rubble_size_x_range"]
	var rubble_size_z: Vector2 = data["rubble_size_z_range"]
	for i in range(int(data["rubble_count"])):
		var side := -1 if i%2 else 1
		var p := Vector3(side*ctx.rng.randf_range(rubble_x.x,rubble_x.y),float(data["rubble_y"]),ctx.rng.randf_range(rubble_z.x,rubble_z.y))
		var slab := ctx.rock(details,"BuriedStone%02d"%i,p,Vector3(ctx.rng.randf_range(rubble_size_x.x,rubble_size_x.y),float(data["rubble_size_y"]),ctx.rng.randf_range(rubble_size_z.x,rubble_size_z.y)),"Stone")
		slab.rotation.z = ctx.rng.randf_range(-float(data["rubble_tilt"]),float(data["rubble_tilt"]))
		if i%int(data["rubble_fern_interval"])==0:
			Landscape.fern(ctx,details,"EdgeFern%02d"%i,p+data["rubble_fern_offset"],float(data["rubble_fern_scale"]))
	# Fallen carved stones beside the approach echo the concept's reclaimed ruins.
	for side in [-1,1]:
		for i in range(int(data["approach_rubble_count"])):
			var p := Vector3(side*(float(data["approach_rubble_x_start"])+i*float(data["approach_rubble_x_step"])),float(data["approach_rubble_y"]),float(data["approach_rubble_z"])+sin(i)*float(data["approach_rubble_z_wave"]))
			var block := ctx.box(details,"ApproachRubble%d_%d"%[side,i],p,data["approach_rubble_size"],"Stone")
			block.rotation.y = i*float(data["approach_rubble_yaw_step"])
			Landscape.fern(ctx,details,"ApproachFern%d_%d"%[side,i],p+data["approach_fern_offset"],float(data["approach_fern_scale"]))

