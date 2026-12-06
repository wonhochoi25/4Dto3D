extends "res://hybrid/imported/scripts/game/slice_view.gd"

const Span = preload("res://hybrid/missing_span/world.gd")
const Grid = preload("res://hybrid/wall_grid.gdshader")
const TEAL := Color("#6ff1ca")
const BRASS := Color("#ffbb63")
const WINDOW := Color(0.33, 0.68, 0.77, 0.14)
var conductor := SolidRenderer.new()
var copper := ShaderMaterial.new()
var instrument := Node3D.new()
var dial := Node3D.new()
var trace := Node3D.new()
var pip := Node3D.new()
var pip_lens: MeshInstance3D
var markings := Node3D.new()
var last_room: Array = []
var last_dial: Array = []
var last_conductor: Array = []
var band_renderers: Array[SolidRenderer] = []
var orbit_angle := -0.85
var orbit_height := 0.48
var orbit_size := 11.0

func _ready() -> void:
	super()
	add_child(conductor)
	copper.shader = preload("res://hybrid/missing_span/conductor.gdshader")
	conductor.surface.material_override = copper
	add_child(instrument)
	add_child(markings)
	instrument.add_child(dial)
	instrument.add_child(trace)
	add_child(pip)
	# A floating survey level with two copper sight hoops and a signal lamp.
	piece(pip,Vector3.ZERO,Vector3(0.18,0.062,0.09),Color("#244254"))
	for x in [-0.065,0.065]:
		var hoop := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.042
		ring.outer_radius = 0.057
		hoop.mesh = ring
		hoop.material_override = material(BRASS)
		hoop.rotation.z = PI/2
		hoop.position.x = x
		pip.add_child(hoop)
	pip_lens = piece(pip,Vector3(0,0.038,0),Vector3(0.06,0.022,0.05),TEAL)

func follow_player(seconds: float, inspecting: bool, speaking: bool) -> void:
	var offset := Vector3(0.57,-0.26,-1.05)
	var destination := player.position + Vector3(0.35,0.32,0) if inspecting else camera.to_global(offset)
	if pip.position.distance_to(destination)>2.0:
		pip.position = destination
	else:
		pip.position = pip.position.lerp(destination,1.0-exp(-seconds*7.0))
	pip.rotation.y += seconds*0.8
	pip_lens.scale.y = 2.2 if speaking else 1.0

func inspection_focus(model: Span) -> Vector3:
	if model.player.distance_to(model.contact_origin()) < 4.5:
		return view_point(model.contact_origin(),model)
	return view_point(model.player,model)

func present(model: Span, inspecting: bool, look: Vector2) -> void:
	var axes: Dictionary = World.MODES[model.mode]
	var fixed: float = model.player[axes.hidden]
	# Include the continuous transition amount so the focused room geometry and
	# conductor slice update at the same cadence as the rotating basis.
	var transition_sample := visual_transition_amount if visual_transition_active else -1.0
	var key := [model.mode, fixed, model.powered, inspecting, model.rim_blocked, visual_transition_active, transition_sample]
	if key != last_room:
		draw_room(model, fixed, inspecting)
		last_room = key
	var eye := view_point(model.player, model)
	camera.near = 0.025
	player.position = eye
	player.visible = inspecting
	player_label.visible = false
	if inspecting:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = orbit_size
		var focus := inspection_focus(model)
		camera.position = focus + Vector3(cos(orbit_height)*sin(orbit_angle),sin(orbit_height),cos(orbit_height)*cos(orbit_angle))*16
		camera.look_at(focus)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 76
		camera.position = eye
		camera.rotation = Vector3(look.y,look.x,0)
	var pose_key := [model.box.position,model.box.scale,model.angle,model.mode,fixed,visual_transition_active,transition_sample]
	if last_conductor != pose_key:
		last_conductor = pose_key
		var slice_data: Dictionary = model.slice_material_with_basis(visual_basis(model).rows,visual_basis(model).normal) if visual_transition_active else model.slice_material()
		var points: PackedVector3Array = slice_data.points
		conductor.visible = points.size() >= 4
		if conductor.visible:
			copper.set_shader_parameter("center", view_point(model.box.position,model))
			copper.set_shader_parameter("size_factor",model.box.scale)
			conductor.render({"visible":true,"show_edges":true,"color":BRASS}, points, slice_data.coordinates)
		draw_bands(model,fixed)
	var dock := view_point(model.contact_origin(),model)
	instrument.position = dock
	instrument.visible = model.mode == 0 or absf(fixed - model.contact_origin().x) <= 1.65
	# Instrument readout is an explanatory display mounted above the cradle.
	dial.position = Vector3(-1.25,0.56,-1.18)
	dial.scale = Vector3.ONE*0.67
	var sightline := camera.position - dial.global_position
	if sightline.length_squared() > 0.0001:
		dial.look_at(camera.position, Vector3.RIGHT if absf(sightline.normalized().y)>0.99 else Vector3.UP)
	var dial_key := [model.docked,model.angle,model.box.scale,model.lamps.duplicate(),model.mode,fixed,model.powered]
	if last_dial != dial_key:
		last_dial = dial_key
		draw_instrument(model, fixed)

func clear_items(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func piece(parent: Node3D, center: Vector3, extent: Vector3, tint: Color, gridded := false) -> MeshInstance3D:
	var mesh_node := make_box(extent, tint, false)
	mesh_node.position = center
	if gridded:
		var mat := ShaderMaterial.new()
		mat.shader = Grid
		mat.set_shader_parameter("wall_color", tint)
		mesh_node.material_override = mat
	elif tint.a < 1:
		var mat: StandardMaterial3D = mesh_node.material_override
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	parent.add_child(mesh_node)
	return mesh_node

func box_slice(low: Vector4, high: Vector4, model: Span, fixed: float, tint: Color, grid := false) -> void:
	if visual_reveal_active:
		if low.x >= visual_reveal_boundary - 0.001:
			return
		high.x = minf(high.x,visual_reveal_boundary)
		if high.x <= low.x + 0.001:
			return
	if visual_transition_active:
		var basis: Dictionary = visual_basis(model)
		var vertices: Array[Vector4] = []
		for i in range(16):
			var corner := Vector4.ZERO
			for axis in range(4):
				corner[axis] = high[axis] if (i & (1 << axis)) else low[axis]
			vertices.append(corner)
		var edges: Array[Vector2i] = []
		for i in range(16):
			for axis in range(4):
				var neighbor := i ^ (1 << axis)
				if i < neighbor: edges.append(Vector2i(i,neighbor))
		var points := World.Slice4D.intersect(vertices,edges,basis.normal,basis.normal.dot(model.player),basis.rows)
		if points.size() < 4: return
		var solid := SolidRenderer.new()
		geometry.add_child(solid)
		solid.render({"visible":true,"color":tint,"show_edges":grid},points)
		return
	var axis: int = World.MODES[model.mode].hidden
	if fixed < low[axis] or fixed > high[axis]: return
	piece(geometry, view_point((low+high)*0.5,model), view_point(high-low,model), tint, grid)

func draw_room(model: Span, fixed: float, inspect: bool) -> void:
	clear_items(geometry)
	for wall in model.walls:
		var kind: String = wall.kind
		var tint := Color("#273d50")
		match kind:
			"glass": tint = WINDOW
			"gate": tint = Color("#283745")
			"jaw": tint = Color("#668a91")
			"recess": tint = Color("#587387")
			"shell":
				if inspect: continue
		box_slice(wall.low,wall.high,model,fixed,tint,kind=="shell")
	# Low brass inlays turn from X into W at the delivery band.
	for i in range(14):
		var x := -7.0 + i * 0.5
		box_slice(Vector4(x,-1.96,-0.48,-0.15), Vector4(x+0.25,-1.92,-0.38,3.2),model,fixed,BRASS)
	for i in range(8):
		var w := -0.4 + i*0.5
		box_slice(Vector4(-7,-1.94,-0.25,w),Vector4(-0.24,-1.90,0.18,w+0.13),model,fixed,BRASS if i>=6 else TEAL)
	var rim := Color.CORAL if model.rim_blocked else TEAL
	for side in [-1,1]:
		var c: float = side*0.69
		box_slice(Vector4(-0.22,c-0.04,-0.73,2.1),Vector4(0.22,c+0.04,0.73,3.9),model,fixed,rim)
		box_slice(Vector4(-0.22,-0.65,c-0.04,2.1),Vector4(0.22,0.65,c+0.04,3.9),model,fixed,rim)
		box_slice(Vector4(-1.68,c-0.03,1.63,-2),Vector4(-0.22,c+0.03,1.65,5),model,fixed,TEAL)
		box_slice(Vector4(-0.95+c-0.03,-0.66,1.63,-2),Vector4(-0.95+c+0.03,0.66,1.65,5),model,fixed,TEAL)
	# The height gauge, service band and exit carry their labels in the room.
	if model.mode == 0:
		fit_observatory(model,inspect)
		var in_opening := fixed > 2.1 and fixed < 3.9
		sign_at("ACCESS WINDOW" if in_opening else "ACCESS WINDOW  /  OTHER W SLICE",Vector3(-0.25,0.99,0),TEAL if in_opening else BRASS)
		sign_at("OBSERVATORY",Vector3(7.65,1.35,0),BRASS)
		if fixed >= -2 and fixed <= 5:
			sign_at("WINDOW SIZE GAUGE",Vector3(-1.2,1.25,1.65),TEAL)
	elif fixed < -0.2:
		sign_at("ACCESS WINDOW  /  W ALIGNMENT",Vector3(3,-1.45,0),BRASS)
		# Brackets trace the actual W interval occupied by the opening.
		for edge in [2.1,3.9]:
			piece(geometry,Vector3(edge,-1.89,0),Vector3(0.045,0.04,1.3),BRASS)

func fit_observatory(model: Span, inspect: bool) -> void:
	# Recessed ribs and strip lights frame each bay along its length.
	for x in [-7.5,-4.8,-2.2,0.45,3.0,5.8,7.65,9.7]:
		for side in [-1,1]:
			piece(geometry,Vector3(x,0,3.94*side),Vector3(0.11,3.98,0.08),Color("#436373"))
			piece(geometry,Vector3(x,1.88,3.88*side),Vector3(0.13,0.07,0.12),TEAL)
		if not inspect:
			piece(geometry,Vector3(x,1.95,0),Vector3(0.1,0.08,7.85),Color("#466374"))
	# The brass iris and engraved star chart identify the destination from spawn.
	var x := 9.94 if model.powered else 7.76
	var middle := Vector3(x,0,-1.65)
	for radius in [0.78,1.10,1.19]:
		for i in range(32):
			var a := TAU*i/32
			var b := TAU*(i+1)/32
			stroke(geometry,middle+Vector3(0,sin(a),cos(a))*radius,middle+Vector3(0,sin(b),cos(b))*radius,0.019,BRASS)
	for i in range(42):
		var theta := i*2.39996
		var r := sqrt((i+0.5)/42.0)*1.06
		piece(geometry,middle+Vector3(-0.025,r*sin(theta),r*cos(theta)),Vector3.ONE*(0.022+0.012*(i%3)),TEAL)
	sign_at("OBSERVATORY   /   "+("ONLINE" if model.powered else "CIRCUIT OPEN"),middle+Vector3(-0.07,-1.42,0),BRASS)

func sign_at(caption: String, at: Vector3, tint: Color) -> void:
	var sign_label := make_label(caption,at,tint,17)
	sign_label.pixel_size = 0.006
	geometry.add_child(sign_label)

func draw_bands(model: Span, fixed: float) -> void:
	if band_renderers.is_empty():
		for _i in range(3):
			var stripe := SolidRenderer.new()
			markings.add_child(stripe)
			band_renderers.append(stripe)
	if not conductor.visible:
		for stripe in band_renderers: stripe.visible = false
		return
	var basis: Dictionary = visual_basis(model)
	var normal: Vector4 = basis.normal
	for band in range(3):
		var vertices: Array[Vector4] = []
		for v in model.shape.vertices:
			var point: Vector4 = v * 1.004
			if band==2:
				point.x = 0.72 + v.x*0.025
			else:
				point.y = (2*band-1)*0.72 + v.y*0.035
			vertices.append(point)
		var cut := World.Slice4D.intersect(model.pose.transform_vertices(vertices),model.shape.edges,normal,normal.dot(model.player),basis.rows)
		if cut.size() >= 4:
			band_renderers[band].render({"visible":true,"color":Color("#674224"),"show_edges":false},cut)
		else:
			band_renderers[band].visible = false

func stroke(parent: Node3D, a: Vector3, b: Vector3, width: float, tint: Color) -> void:
	var delta := b-a
	if delta.length_squared() < 0.000001: return
	var line := piece(parent,(a+b)*0.5,Vector3(width,width,delta.length()),tint)
	line.look_at(parent.to_global(b),Vector3.RIGHT if absf(delta.normalized().y)>0.98 else Vector3.UP)

func draw_instrument(model: Span, fixed: float) -> void:
	clear_items(dial)
	clear_items(trace)
	piece(dial,Vector3(0,0,0.05),Vector3(1.85,0.88,0.07),Color("#112938"))
	# The wheel's brass index follows the same XW angle as the conductor.
	var hub := Vector3(-0.59,-0.02,-0.045)
	for i in range(24):
		var a := TAU*i/24
		var b := TAU*(i+1)/24
		stroke(dial,hub+Vector3(cos(a),sin(a),0)*0.19,hub+Vector3(cos(b),sin(b),0)*0.19,0.022,BRASS)
	for i in range(3):
		var a := deg_to_rad(model.angle)+TAU*i/3
		stroke(dial,hub,hub+Vector3(cos(a),sin(a),0)*0.18,0.026,BRASS)
	var count := int(model.lamps[0])+int(model.lamps[1])
	var caption := "DOCK CONDUCTOR" if not model.docked else "X–W    CONTACTS  %d / 2" % count
	var label := make_label(caption,Vector3(0,0.32,-0.02),TEAL,18)
	label.pixel_size = 0.0045
	dial.add_child(label)
	# Horizontal is W and vertical is X on this physical schematic.
	var k := 0.22
	var center := Vector3(0,-0.07,-0.035)
	if model.docked:
		var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		for i in range(4):
			var a: Vector2 = corners[i].rotated(-deg_to_rad(model.angle))*model.box.scale*k
			var b: Vector2 = corners[(i+1)%4].rotated(-deg_to_rad(model.angle))*model.box.scale*k
			stroke(dial,center+Vector3(a.x,a.y,0),center+Vector3(b.x,b.y,0),0.018,BRASS if i!=0 else Color.WHITE)
	for i in range(2):
		var w := model.contact_w(i)
		var color := TEAL if model.lamps[i] else Color("#e78978")
		piece(dial,center+Vector3(w*k,0,-0.02),Vector3.ONE*0.065,color)
		var probe := Span.CRADLE + Vector4(0,0,0,w)
		if absf(probe[World.MODES[model.mode].hidden]-fixed)<0.14:
			var p := World.to_view(probe-Span.CRADLE,model.mode)
			piece(trace,p,Vector3.ONE*0.18,color)
			stroke(trace,p,p+Vector3(0,-1.08,0),0.045,color)
	if model.mode==0:
		stroke(trace,Vector3(0,-1.22,0),Vector3(3.4,-1.22,0),0.055,TEAL if model.powered else BRASS)
