extends "res://hybrid/missing_span/view.gd"

const Field = preload("res://levels/survey_school/field.gd")
const RoomTheme = preload("res://levels/survey_school/room_theme.gdshader")
const RoomThemeGhost = preload("res://levels/survey_school/room_theme_ghost.gdshader")
const AXIS_PALETTE := [Color("#ff948b"),Color("#8ee5a8"),Color("#88bcff"),Color("#d3a5ff")]
const MIST_SEED := 74143
const MIST_MOTES := 620
const MIST_STARS := 120
const TRANSITION_MOTES := 32
const TRANSITION_STARS := 48
const PROP_DETAIL_RADIUS_SQUARED := 81.0
var overgrowth := preload("res://levels/survey_school/overgrowth.gd").new()
var collision_field: Field
var axes := Node3D.new()
var axes_mode := -1
var cues: Array = []
var mist: MultiMeshInstance3D
var mist_mesh: MultiMesh
var mist_points: Array[Vector3] = []
var mist_phases: Array[float] = []
var mist_sizes: Array[float] = []
var mist_world_points: Array[Vector4] = []
var mist_rows: Array[Vector4] = []
var mist_is_transition := false
var transition_geometry := Node3D.new()
var transition_renderers: Array[SolidRenderer] = []
var room_theme := ShaderMaterial.new()
var room_theme_ghost := ShaderMaterial.new()
var vine_paths: Array[Dictionary] = []
var vine_stems := MultiMeshInstance3D.new()
var vine_leaves := MultiMeshInstance3D.new()
var moss_clumps := MultiMeshInstance3D.new()
var ship_fasteners := MultiMeshInstance3D.new()
var fastener_specs: Array[Dictionary] = []
var fastener_material := StandardMaterial3D.new()
var stem_material := StandardMaterial3D.new()
var leaf_material := StandardMaterial3D.new()
var moss_material := StandardMaterial3D.new()
var moss_specs: Array[Dictionary] = []
var modern_prop_specs: Array[Dictionary] = []
var abandoned_prop_specs: Array[Dictionary] = []
var last_vine_key: Array = []
var mist_clock := 0.0

func _ready() -> void:
	super()
	room_theme.shader = RoomTheme
	room_theme_ghost.shader = RoomThemeGhost
	add_child(axes)
	add_child(transition_geometry)
	for _i in range(2):
		var renderer := SolidRenderer.new()
		transition_geometry.add_child(renderer)
		renderer.surface.material_override = room_theme
		transition_renderers.append(renderer)
	transition_geometry.visible = false
	build_vines()
	build_moss()
	build_modern_props()
	build_shared_ship_layout()
	build_fasteners()
	add_child(overgrowth)
	# Lower ambient fill lets local equipment and foliage retain shape.
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.ambient_light_energy = 0.28
	var work_light := OmniLight3D.new()
	work_light.light_color = Color("#ffe6be")
	work_light.light_energy = 1.1
	work_light.omni_range = 9.0
	work_light.shadow_enabled = true
	camera.add_child(work_light)
	work_light.position = Vector3(0.25,0.35,0.1)
	set_process(true)

func _process(delta: float) -> void:
	if mist == null or mist_mesh == null:
		return
	mist_clock += delta
	for i in range(mist_points.size()):
		var phase := mist_phases[i]
		var drift := Vector3(sin(mist_clock * 0.31 + phase), sin(mist_clock * 0.47 + phase * 1.7), cos(mist_clock * 0.29 + phase)) * 0.045
		var point := mist_points[i] + drift
		if visual_transition_active and i < mist_world_points.size() and mist_rows.size() == 3:
			var p := mist_world_points[i]
			point = Vector3(mist_rows[0].dot(p),mist_rows[1].dot(p),mist_rows[2].dot(p)) + drift
		var transform := Transform3D(Basis().scaled(Vector3.ONE * mist_sizes[i]), point)
		mist_mesh.set_instance_transform(i, transform)

func inspection_focus(model: Span) -> Vector3:
	return view_point(model.player,model)

func present(model: Span, inspecting: bool, look: Vector2) -> void:
	var field := model as Field
	if collision_field != field:
		collision_field = field
		for specs in [modern_prop_specs,abandoned_prop_specs]:
			for prop in specs:
				var center: Vector4 = prop.center
				var half: Vector4 = prop.half
				field.add_wall(center-half,center+half,"furniture")
	visual_reveal_active = inspecting or visual_transition_active
	visual_reveal_boundary = reveal_boundary(field)
	var updated_cues := [field.fits(),field.progress]
	if cues != updated_cues:
		cues = updated_cues
		last_room.clear()
	room_theme.set_shader_parameter("blend_amount",visual_transition_amount if visual_transition_active else float(field.mode))
	room_theme_ghost.set_shader_parameter("blend_amount",visual_transition_amount if visual_transition_active else float(field.mode))
	super(model,inspecting,look)
	update_vines(field,inspecting)
	update_fasteners(field,inspecting)
	overgrowth.present(visual_basis(field),field.player,visual_transition_amount if visual_transition_active else float(field.mode),inspecting,visual_reveal_boundary if visual_reveal_active else Field.ROOM_HIGH.x)
	if visual_transition_active:
		mist_rows = visual_basis(model).rows
	axes.position = player.position
	axes.visible = inspecting
	if inspecting and axes_mode != model.mode: draw_axes(model.mode)
	instrument.visible = model.player.distance_to(Field.WHEEL)<5.0 and (model.mode==0 or absf(model.player.x-Field.WHEEL.x)<0.95)
	dial.position = Vector3(0,0.55,-1.17)
	dial.scale = Vector3.ONE*0.71
	if instrument.visible and dial.global_position.distance_to(camera.position)>0.05:
		dial.look_at(camera.position)

func draw_axes(mode_index: int) -> void:
	axes_mode = mode_index
	clear_items(axes)
	for i in range(3):
		var axis: int = World.MODES[mode_index].axes[i]
		var tint: Color = AXIS_PALETTE[axis]
		var direction := Vector3.ZERO
		direction[i] = 1
		var tip := direction*1.35
		stroke(axes,Vector3.ZERO,tip,0.043,tint)
		var barb := Vector3.ZERO
		barb[(i+1)%3] = 0.11
		for side in [-1,1]:
			stroke(axes,tip,tip-direction*0.25+barb*side,0.042,tint)
		var label := make_label(World.AXIS_NAMES[axis],tip+direction*0.23,tint,32)
		label.no_depth_test = true
		axes.add_child(label)

func draw_room(model: Span, fixed: float, inspecting: bool) -> void:
	var field := model as Field
	var boundary := reveal_boundary(field)
	if visual_transition_active:
		geometry.visible = true
		transition_geometry.visible = true
		if not mist_is_transition:
			if mist != null: mist.visible = false
			mist = null
			mist_mesh = null
		update_transition_room(field,boundary,inspecting)
		return
	geometry.visible = true
	transition_geometry.visible = true
	if mist != null:
		if mist_is_transition:
			mist.queue_free()
		else:
			mist.visible = false
	mist = null
	mist_mesh = null
	mist_points.clear()
	mist_phases.clear()
	mist_sizes.clear()
	mist_world_points.clear()
	mist_is_transition = false
	clear_items(geometry)
	# Room solids live in the reusable slice renderers below. Keeping them out
	# of `geometry` prevents an old endpoint wall from lingering under the blend.
	update_transition_room(field,boundary,inspecting)
	draw_future_fog(field,boundary,inspecting)

	var path_tint := Color("#8d9565") if field.mode == 0 else TEAL
	var band := field.doorway_band()
	for i in range(15):
		var w := -0.1+0.25*i
		box_slice(Vector4(-6.9,-1.77,-0.17,w),Vector4(-0.33,-1.72,0.17,w+0.16),field,fixed,path_tint.darkened(0.28))
	if field.mode == 0:
		# Weathered stepping plates retain the route without a luminous carpet.
		for step_index in range(17):
			var step_x := -6.85 + step_index*0.38
			var edge := 0.32 + 0.05*sin(step_index*2.4)
			box_slice(Vector4(step_x,-1.77,-edge,band.x),Vector4(step_x+0.29,-1.735,edge,band.y),field,fixed,path_tint.darkened(0.08*(step_index%3)))
	else:
		box_slice(Vector4(-6.9,-1.77,-0.85,band.x),Vector4(-0.33,-1.71,0.85,band.y),field,fixed,TEAL)
	frame(field,Field.DOOR_LOW,Field.DOOR_HIGH,TEAL,fixed)
	frame(field,Field.SLOT_LOW,Field.SLOT_HIGH,Color("#ff806c") if field.rim_blocked else TEAL,fixed)

	if field.mode == 0:
		if field.progress==Field.Beat.MOVE:
			var light := view_point(Field.ENTRY_LIGHT,field)
			piece(geometry,light+Vector3.DOWN*1.74,Vector3(0.9,0.08,0.9),path_tint)
			stroke(geometry,light+Vector3.DOWN*1.7,light+Vector3.DOWN*0.95,0.09,BRASS)
			piece(geometry,light+Vector3.DOWN*0.91,Vector3.ONE*0.18,TEAL)
			sign_at("PIP’S MARKER",light+Vector3.DOWN*0.52,TEAL)
		if fixed >= band.x and fixed <= band.y and x_is_revealed(field,Field.BOARD.x):
			var board := view_point(Field.BOARD,field)
			var tint := TEAL if field.fits() else BRASS
			piece(geometry,board,Vector3(0.07,1.65,1.65),Color("#213e50"))
			for side in [-1,1]:
				var edge: float = side*Field.FIT_SIZE
				piece(geometry,board+Vector3(-0.05,edge,0),Vector3(0.03,0.04,2*Field.FIT_SIZE),tint)
				piece(geometry,board+Vector3(-0.05,0,edge),Vector3(0.03,2*Field.FIT_SIZE,0.04),tint)
			sign_at("SIZING BOARD",board+Vector3(-0.1,0.91,0),tint)
			sign_at("DELIVERY SLOT",Vector3(Field.SLOT_LOW.x-0.1,0.96,0),TEAL)
			if x_is_revealed(field,Field.LANDING.x):
				var landing := view_point(Field.LANDING,field)
				piece(geometry,landing+Vector3.DOWN*1.76,Vector3(0.9,0.06,1.1),path_tint)
				for i in range(5):
					piece(geometry,Vector3(Field.SLOT_HIGH.x+0.24+i*0.38,-1.77,0),Vector3(0.19,0.04,0.16),TEAL.darkened(0.24))
				sign_at("SWITCH HERE  ·  2",landing+Vector3(0,-0.79,0.6),TEAL)
	elif absf(fixed-Field.WHEEL.x)<=0.6 and x_is_revealed(field,Field.WHEEL.x):
		var cradle := view_point(Field.WHEEL,field)
		piece(geometry,cradle+Vector3.DOWN*1.75,Vector3(1.3,0.08,1.35),TEAL.darkened(0.4))
		add_wire_box(cradle,Vector3(1.25,1.24,1.25),TEAL)
		sign_at("RECEIVER",cradle+Vector3(0,-0.97,0),TEAL)
		if x_is_revealed(field,Field.SHUTTER_W):
			var exit_color := TEAL if field.powered else BRASS
			sign_at("EXIT",Vector3(Field.SHUTTER_W-0.09,0.91,1.60),exit_color)
			for y in [-1.74,1.74]:
				piece(geometry,Vector3(Field.SHUTTER_W-0.035,y,0),Vector3(0.11,0.075,5.6),exit_color)
			for z in [-2.7,2.7]:
				piece(geometry,Vector3(Field.SHUTTER_W-0.035,0,z),Vector3(0.11,3.5,0.075),exit_color)
		for i in range(7):
			var x := 3.05+i*0.28
			if x_is_revealed(field,x):
				piece(geometry,Vector3(x,-1.77,0),Vector3(0.19,0.05,0.25),TEAL.darkened(0.25))

func update_transition_room(field: Field, boundary: float, inspecting: bool) -> void:
	var amount := visual_transition_amount
	var sample_delta := 0.075
	var central := amount if visual_transition_active else float(field.mode)
	var envelope := smoothstep(0.0,sample_delta,amount)*smoothstep(0.0,sample_delta,1.0-amount)
	var needed := 0
	for wall in field.walls:
		if wall.kind == "furniture": continue
		if inspecting and wall.kind == "shell" and wall.high.y>Field.ROOM_LOW.y:
			continue
		needed += 3 if visual_transition_active and wall.kind in ["divider","slot"] else 1
	var active_modern_props: Array[Dictionary] = []
	var active_abandoned_props: Array[Dictionary] = []
	var draw_modern_props := not inspecting
	if draw_modern_props:
		for prop in modern_prop_specs:
			if prop_in_detail_range(prop,field,boundary): active_modern_props.append(prop)
		needed += active_modern_props.size()
	var draw_abandoned_props := not inspecting
	if draw_abandoned_props:
		for prop in abandoned_prop_specs:
			if prop_in_detail_range(prop,field,boundary): active_abandoned_props.append(prop)
		needed += active_abandoned_props.size()
	while transition_renderers.size() < needed:
		var renderer := SolidRenderer.new()
		transition_geometry.add_child(renderer)
		renderer.surface.material_override = room_theme
		transition_renderers.append(renderer)
	var wall_index := 0
	for wall in field.walls:
		if wall.kind == "furniture": continue
		if inspecting and wall.kind == "shell" and wall.high.y>Field.ROOM_LOW.y:
			continue
		var tint := Color("#324a60")
		match wall.kind:
			"shell": tint = Color("#263849")
			"divider": tint = Color("#426e82")
			"slot": tint = Color("#4b505e")
			"jaw": tint = Color("#598f87")
			"gate": tint = Color("#67523e")
		var specs: Array[Dictionary] = [{"amount":central,"opacity":1.0}]
		if visual_transition_active and wall.kind in ["divider","slot"]:
			specs = [
				{"amount":clampf(amount-sample_delta,0.0,1.0),"opacity":0.15*envelope},
				{"amount":clampf(amount+sample_delta,0.0,1.0),"opacity":0.15*envelope},
				{"amount":amount,"opacity":1.0}
			]
		for spec in specs:
			var renderer := transition_renderers[wall_index]
			wall_index += 1
			if spec.opacity < 0.001:
				renderer.visible = false
				continue
			var basis: Dictionary = visual_basis(field) if not visual_transition_active else World.interpolated_basis(visual_transition_from,visual_transition_to,spec.amount)
			var low: Vector4 = wall.low
			var high: Vector4 = wall.high
			if visual_reveal_active:
				if low.x >= boundary - 0.001:
					renderer.visible = false
					continue
				high.x = minf(high.x,boundary)
			var vertices: Array[Vector4] = []
			for i in range(16):
				var corner := Vector4.ZERO
				for axis in range(4): corner[axis] = high[axis] if (i & (1 << axis)) else low[axis]
				vertices.append(corner)
			var edges: Array[Vector2i] = []
			for i in range(16):
				for axis in range(4):
					var neighbor := i ^ (1 << axis)
					if i < neighbor: edges.append(Vector2i(i,neighbor))
			var slice_data: Dictionary = World.Slice4D.intersect_with_material(vertices,edges,basis.normal,basis.normal.dot(field.player),basis.rows)
			var points: PackedVector3Array = slice_data.points
			if points.size() < 4:
				renderer.visible = false
				continue
			renderer.render({"visible":true,"color":tint,"show_edges":false,"opacity":spec.opacity},points,slice_data.coordinates)
			renderer.surface.material_override = room_theme_ghost if spec.opacity < 0.999 else room_theme
			renderer.surface.set_instance_shader_parameter("prop_surface",0.0)
			renderer.surface.set_instance_shader_parameter("detail_tint",Color.WHITE)
			if spec.opacity < 0.999:
				renderer.surface.set_instance_shader_parameter("layer_opacity",spec.opacity)
	var prop_groups: Array[Dictionary] = []
	if draw_abandoned_props:
		prop_groups.append({"specs":active_abandoned_props,"scale":1.0})
	if draw_modern_props:
		prop_groups.append({"specs":active_modern_props,"scale":1.0})
	for group in prop_groups:
		for prop in group.specs:
			var renderer := transition_renderers[wall_index]
			wall_index += 1
			var center: Vector4 = prop.center
			var half: Vector4 = prop.half*float(group.scale)
			var low := center-half
			var high := center+half
			if visual_reveal_active:
				if low.x >= boundary-0.001:
					renderer.visible = false
					continue
				high.x = minf(high.x,boundary)
			var vertices: Array[Vector4] = []
			for corner_index in range(16):
				var corner := Vector4.ZERO
				for axis in range(4): corner[axis] = high[axis] if (corner_index & (1 << axis)) else low[axis]
				vertices.append(corner)
			var edges: Array[Vector2i] = []
			for corner_index in range(16):
				for axis in range(4):
					var neighbor := corner_index ^ (1 << axis)
					if corner_index < neighbor: edges.append(Vector2i(corner_index,neighbor))
			var prop_basis: Dictionary = visual_basis(field)
			var slice_data: Dictionary = World.Slice4D.intersect_with_material(vertices,edges,prop_basis.normal,prop_basis.normal.dot(field.player),prop_basis.rows)
			var points: PackedVector3Array = slice_data.points
			if points.size()<4:
				renderer.visible = false
				continue
			renderer.render({"visible":true,"color":Color.WHITE,"show_edges":false},points,slice_data.coordinates)
			renderer.surface.material_override = room_theme
			renderer.surface.set_instance_shader_parameter("prop_surface",1.0)
			renderer.surface.set_instance_shader_parameter("prop_detail",float(prop.get("detail",0.0)))
			renderer.surface.set_instance_shader_parameter("detail_origin",prop.center)
			renderer.surface.set_instance_shader_parameter("detail_tint",prop.tint)
	if wall_index < transition_renderers.size():
		for i in range(wall_index,transition_renderers.size()): transition_renderers[i].visible = false
	if mist == null and (inspecting or visual_transition_active) and boundary < Field.ROOM_HIGH.x - 0.001:
		build_mist(field,boundary)

func prop_in_detail_range(prop: Dictionary, field: Field, boundary: float) -> bool:
	var center: Vector4 = prop.center
	var half: Vector4 = prop.half
	var basis: Dictionary = visual_basis(field)
	var normal: Vector4 = basis.normal
	if absf(normal.dot(center-field.player)) > normal.abs().dot(half)+0.001:
		return false
	if center.distance_squared_to(field.player) > PROP_DETAIL_RADIUS_SQUARED:
		return false
	if visual_reveal_active and center.x-half.x >= boundary:
		return false
	return true

func x_is_revealed(field: Field, x: float) -> bool:
	return not visual_reveal_active or x <= visual_reveal_boundary + 0.001

func reveal_boundary(field: Field) -> float:
	# The mist is placed at the next stage boundary. It is visual-only.
	if field.progress < Field.Beat.RESIZE:
		return Field.DOOR_HIGH.x
	if field.progress < Field.Beat.CARRY:
		return Field.SLOT_HIGH.x
	if not field.carried_transfer:
		return Field.SLOT_HIGH.x
	return Field.ROOM_HIGH.x

func draw_future_fog(field: Field, boundary: float, inspecting: bool) -> void:
	# Geometry beyond the frontier is clipped in 4D by box_slice. This field only
	# adds an animated visual cue inside the undiscovered part of the current
	# three-dimensional slice; it is not a projected 4D bounding-box occluder.
	if not inspecting and not visual_transition_active:
		return
	if boundary >= Field.ROOM_HIGH.x - 0.001:
		return
	build_mist(field, boundary)

func build_mist(field: Field, boundary: float) -> void:
	if visual_transition_active:
		build_transition_mist(field,boundary)
		return
	var bounds := projected_room_bounds(field)
	var basis: Dictionary = visual_basis(field)
	var eye: Vector3 = view_point(field.player,field)
	var rng := RandomNumberGenerator.new()
	# A fixed seed keeps the pattern stable as the slice turns.
	rng.seed = MIST_SEED
	var points: Array[Vector3] = []
	var phases: Array[float] = []
	var sizes: Array[float] = []
	var attempts := 0
	var mote_count := TRANSITION_MOTES if visual_transition_active else MIST_MOTES
	var star_count := TRANSITION_STARS if visual_transition_active else MIST_STARS
	var max_count := mote_count + star_count
	while points.size() < max_count and attempts < max_count * 36:
		attempts += 1
		var candidate := Vector3(
			rng.randf_range(bounds.position.x, bounds.position.x + bounds.size.x),
			rng.randf_range(bounds.position.y, bounds.position.y + bounds.size.y),
			rng.randf_range(bounds.position.z, bounds.position.z + bounds.size.z))
		var offset := candidate - eye
		var world_point: Vector4 = field.player + basis.rows[0] * offset.x + basis.rows[1] * offset.y + basis.rows[2] * offset.z
		if not in_room(world_point):
			continue
		# Keep even the largest motes on the unrevealed side while they drift.
		if world_point.x <= boundary + 0.55:
			continue
		points.append(candidate)
		phases.append(rng.randf_range(0.0,TAU))
		sizes.append(rng.randf_range(0.055,0.17) if points.size() <= mote_count else rng.randf_range(0.025,0.055))
	if points.is_empty():
		return
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.no_depth_test = false
	sphere.material = material
	mist_mesh = MultiMesh.new()
	mist_mesh.transform_format = MultiMesh.TRANSFORM_3D
	mist_mesh.use_colors = true
	mist_mesh.mesh = sphere
	mist_mesh.instance_count = points.size()
	mist_points = points
	mist_phases = phases
	mist_sizes = sizes
	mist_clock = 0.0
	for i in range(points.size()):
		var transform := Transform3D(Basis().scaled(Vector3.ONE * sizes[i]), points[i])
		mist_mesh.set_instance_transform(i,transform)
		if i < mote_count:
			mist_mesh.set_instance_color(i,Color(0.006,0.012,0.022,0.42))
		else:
			var strength := 0.28 if i % 5 != 0 else 0.68
			mist_mesh.set_instance_color(i,Color(0.30,0.56,0.72,strength))
	if mist != null:
		mist.queue_free()
	mist = MultiMeshInstance3D.new()
	mist.multimesh = mist_mesh
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	geometry.add_child(mist)

func build_transition_mist(field: Field, boundary: float) -> void:
	# Generate the original slice-aware fog sample once, then cache its 4D
	# positions so it follows the changing basis without being rebuilt.
	var rng := RandomNumberGenerator.new()
	rng.seed = MIST_SEED
	var mote_count := TRANSITION_MOTES
	var star_count := TRANSITION_STARS
	var total := mote_count + star_count
	var bounds := projected_room_bounds(field)
	var basis: Dictionary = visual_basis(field)
	var eye: Vector3 = view_point(field.player,field)
	mist_points.clear()
	mist_world_points.clear()
	mist_phases.clear()
	mist_sizes.clear()
	var attempts := 0
	while mist_points.size() < total and attempts < total*60:
		attempts += 1
		var candidate := Vector3(rng.randf_range(bounds.position.x,bounds.position.x+bounds.size.x),rng.randf_range(bounds.position.y,bounds.position.y+bounds.size.y),rng.randf_range(bounds.position.z,bounds.position.z+bounds.size.z))
		var offset := candidate-eye
		var world_point: Vector4 = field.player+basis.rows[0]*offset.x+basis.rows[1]*offset.y+basis.rows[2]*offset.z
		if not in_room(world_point) or world_point.x <= boundary+0.55:
			continue
		mist_points.append(candidate)
		mist_world_points.append(world_point)
		mist_phases.append(rng.randf_range(0.0,TAU))
		mist_sizes.append(rng.randf_range(0.055,0.17) if mist_points.size() <= mote_count else rng.randf_range(0.025,0.055))
	if mist_points.is_empty():
		return
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	sphere.material = material
	mist_mesh = MultiMesh.new()
	mist_mesh.transform_format = MultiMesh.TRANSFORM_3D
	mist_mesh.use_colors = true
	mist_mesh.mesh = sphere
	mist_mesh.instance_count = mist_points.size()
	mist = MultiMeshInstance3D.new()
	mist.multimesh = mist_mesh
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	transition_geometry.add_child(mist)
	mist_is_transition = true
	mist_clock = 0.0
	for i in range(mist_points.size()):
		var color := Color(0.006,0.012,0.022,0.42) if i < mote_count else Color(0.30,0.56,0.72,0.68 if i%5==0 else 0.28)
		mist_mesh.set_instance_color(i,color)
		mist_mesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*mist_sizes[i]),mist_points[i]))

func projected_room_bounds(field: Field) -> AABB:
	var low := Vector3(INF,INF,INF)
	var high := Vector3(-INF,-INF,-INF)
	for i in range(16):
		var corner := Vector4.ZERO
		for axis in range(4):
			corner[axis] = Field.ROOM_HIGH[axis] if (i & (1 << axis)) else Field.ROOM_LOW[axis]
		var projected := view_point(corner,field)
		low = low.min(projected)
		high = high.max(projected)
	return AABB(low,high-low)

func in_room(point: Vector4) -> bool:
	for axis in range(4):
		if point[axis] < Field.ROOM_LOW[axis] or point[axis] > Field.ROOM_HIGH[axis]:
			return false
	return true

func frame(field: Field, low: Vector4, high: Vector4, tint: Color, fixed: float) -> void:
	for y in [low.y,high.y]:
		box_slice(Vector4(low.x-0.035,y-0.025,low.z,low.w),Vector4(high.x+0.035,y+0.025,high.z,high.w),field,fixed,tint)
	for z in [low.z,high.z]:
		box_slice(Vector4(low.x-0.035,low.y,z-0.025,low.w),Vector4(high.x+0.035,high.y,z+0.025,high.w),field,fixed,tint)

func draw_instrument(model: Span, fixed: float) -> void:
	clear_items(dial)
	clear_items(trace)
	piece(dial,Vector3(0,0,0.06),Vector3(1.70,0.91,0.08),Color("#142c37"))
	var caption := "X–W  %d°" % roundi(model.angle) if model.docked else "RECEIVER"
	var label := make_label(caption,Vector3(0,0.30,0),TEAL,19)
	label.no_depth_test = true
	label.pixel_size = 0.005
	dial.add_child(label)
	var factor := 0.61
	var center := Vector3(-0.12,-0.09,0)
	if model.docked:
		var corners := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
		for i in range(4):
			var a: Vector2 = corners[i].rotated(-deg_to_rad(model.angle))*model.box.scale*factor
			var b: Vector2 = corners[(i+1)%4].rotated(-deg_to_rad(model.angle))*model.box.scale*factor
			stroke(dial,center+Vector3(a.x,a.y,0),center+Vector3(b.x,b.y,0),0.019,BRASS)
		var corner: Vector2 = corners[2].rotated(-deg_to_rad(model.angle))*model.box.scale*factor
		piece(dial,center+Vector3(corner.x,corner.y,-0.014),Vector3.ONE*0.065,BRASS.lightened(0.35))
	var lamp := TEAL if model.lamps[0] else Color("#f19369")
	var probe := model.contact_origin()+Vector4(0,0,0,model.contact_w(0))
	piece(dial,center+Vector3(model.contact_w(0)*factor,0,-0.018),Vector3.ONE*0.068,lamp)
	if absf(probe[World.MODES[model.mode].hidden]-fixed)<0.14:
		var p := view_point(probe-model.contact_origin(),model)
		piece(trace,p,Vector3.ONE*0.12,lamp)
		stroke(trace,p,p-Vector3.UP*0.63,0.034,lamp)

func build_vines() -> void:
	# Each centerline is a 4D curve. MultiMesh batches the sliced low-poly stems
	# and leaves so dense overgrowth stays relatively inexpensive to draw.
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 1.0
	stem_mesh.bottom_radius = 1.0
	stem_mesh.height = 1.0
	stem_mesh.cap_top = false
	stem_mesh.cap_bottom = false
	stem_mesh.radial_segments = 5
	stem_material.albedo_color = Color.WHITE
	stem_material.vertex_color_use_as_albedo = true
	stem_material.roughness = 0.92
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radius = 1.0
	leaf_mesh.height = 2.0
	leaf_mesh.radial_segments = 5
	leaf_mesh.rings = 3
	leaf_material.albedo_color = Color.WHITE
	leaf_material.vertex_color_use_as_albedo = true
	leaf_material.roughness = 0.96
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.use_colors = true
	stems.mesh = stem_mesh
	stems.instance_count = 5000
	stems.visible_instance_count = 0
	vine_stems.multimesh = stems
	vine_stems.material_override = stem_material
	var leaves := MultiMesh.new()
	leaves.transform_format = MultiMesh.TRANSFORM_3D
	leaves.use_colors = true
	leaves.mesh = leaf_mesh
	leaves.instance_count = 800
	leaves.visible_instance_count = 0
	vine_leaves.multimesh = leaves
	vine_leaves.material_override = leaf_material
	add_child(vine_stems)
	add_child(vine_leaves)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6142026
	for wall_axis in [0,2]:
		for side in [-1,1]:
			for i in range(18):
				var a := Vector4(rng.randf_range(-6.4,8.2),-1.62,0.0,rng.randf_range(-0.08,0.08))
				if wall_axis == 0:
					a.x = -6.94 if side < 0 else 8.94
					a.z = rng.randf_range(-2.35,2.35)
				else:
					a.z = -2.84 if side < 0 else 2.84
				var d := a + Vector4(rng.randf_range(-0.7,0.7),3.2,0.0,rng.randf_range(-0.1,0.1))
				if wall_axis == 0:
					d.x = a.x
					d.z = clampf(a.z+rng.randf_range(-0.8,0.8),-2.45,2.45)
				else:
					d.z = a.z
					d.x = clampf(a.x+rng.randf_range(-1.2,1.2),-6.4,8.2)
				var b := a + Vector4(rng.randf_range(-0.5,0.5),1.0,0.0,rng.randf_range(-0.05,0.05))
				var c := d + Vector4(rng.randf_range(-0.5,0.5),-1.0,0.0,rng.randf_range(-0.05,0.05))
				if wall_axis == 0:
					b.x = a.x
					c.x = a.x
					b.z = clampf(a.z+rng.randf_range(-0.45,0.45),-2.45,2.45)
					c.z = clampf(d.z+rng.randf_range(-0.45,0.45),-2.45,2.45)
				else:
					b.z = a.z
					c.z = a.z
					b.x = clampf(a.x+rng.randf_range(-0.65,0.65),-6.4,8.2)
					c.x = clampf(d.x+rng.randf_range(-0.65,0.65),-6.4,8.2)
				vine_paths.append({"points":vine_curve(a,b,c,d,36),"radius":0.12,"leaf_stride":6,"color":Color("#527343")})
				if i % 2 == 0:
					var branch_a := vine_curve_point(a,b,c,d,rng.randf_range(0.3,0.62))
					var branch_d := branch_a + Vector4(rng.randf_range(-0.8,0.8),rng.randf_range(0.45,0.85),0.0,rng.randf_range(-0.04,0.04))
					if wall_axis == 0:
						branch_d.x = branch_a.x
						branch_d.z = clampf(branch_a.z+rng.randf_range(-0.55,0.55),-2.45,2.45)
					else:
						branch_d.z = branch_a.z
						branch_d.x = clampf(branch_a.x+rng.randf_range(-0.8,0.8),-6.4,8.2)
					var branch_b := (branch_a+branch_d)*0.5+Vector4(0,0.12,0,0)
					vine_paths.append({"points":vine_curve(branch_a,branch_b,branch_b,branch_d,16),"radius":0.085,"leaf_stride":5,"color":Color("#527343")})
	# Creeping vines spread across the ceiling plane.
	for i in range(24):
		var a := Vector4(rng.randf_range(-6.4,8.2),1.70,rng.randf_range(-2.55,2.55),rng.randf_range(-0.08,0.08))
		var d := a+Vector4(rng.randf_range(1.0,2.4),0.0,rng.randf_range(-0.9,0.9),rng.randf_range(-0.08,0.08))
		d.x = clampf(d.x,-6.4,8.2)
		d.z = clampf(d.z,-2.55,2.55)
		var b := a+Vector4(0.7,0.0,rng.randf_range(-0.4,0.4),0.0)
		var c := d-Vector4(0.7,0.0,rng.randf_range(-0.4,0.4),0.0)
		vine_paths.append({"points":vine_curve(a,b,c,d,28),"radius":0.10,"leaf_stride":5,"color":Color("#587947")})
	# Hanging roots descend from wall and ceiling seams.
	for i in range(18):
		var side := -1 if i%2==0 else 1
		var a := Vector4(rng.randf_range(-6.2,8.0),1.64,side*rng.randf_range(2.55,2.78),rng.randf_range(-0.08,0.08))
		var d := a+Vector4(rng.randf_range(-0.55,0.55),-rng.randf_range(1.0,2.5),0.0,rng.randf_range(-0.1,0.1))
		var b := a+Vector4(rng.randf_range(-0.35,0.35),-0.65,0.0,0.0)
		var c := d+Vector4(rng.randf_range(-0.25,0.25),0.55,0.0,0.0)
		vine_paths.append({"points":vine_curve(a,b,c,d,24),"radius":0.085,"leaf_stride":0,"color":Color("#65533a")})
	# A few old cable bundles sag along the upper corners.
	for side in [-1,1]:
		for i in range(6):
			var x := -5.6+i*2.25
			var a := Vector4(x,1.48,side*2.68,0.0)
			var d := Vector4(x+1.6,1.48,side*2.68,0.0)
			var b := Vector4(x+0.5,1.16,side*2.55,0.04)
			var c := Vector4(x+1.1,1.16,side*2.55,-0.04)
			vine_paths.append({"points":vine_curve(a,b,c,d,22),"radius":0.055,"leaf_stride":0,"color":Color("#35484a")})

func vine_curve(a: Vector4,b: Vector4,c: Vector4,d: Vector4,count: int) -> Array[Vector4]:
	var points: Array[Vector4] = []
	for i in range(count+1): points.append(vine_curve_point(a,b,c,d,float(i)/float(count)))
	return points

func vine_curve_point(a: Vector4,b: Vector4,c: Vector4,d: Vector4,t: float) -> Vector4:
	var u := 1.0-t
	return a*(u*u*u)+b*(3.0*u*u*t)+c*(3.0*u*t*t)+d*(t*t*t)


func build_moss() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 5
	mesh.rings = 3
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = 100
	multimesh.visible_instance_count = 0
	moss_clumps.multimesh = multimesh
	moss_material.albedo_color = Color.WHITE
	moss_material.vertex_color_use_as_albedo = true
	moss_material.roughness = 1.0
	moss_clumps.material_override = moss_material
	add_child(moss_clumps)
	var rng := RandomNumberGenerator.new()
	rng.seed = 286403
	for axis in [0,2]:
		for side in [-1,1]:
			for _i in range(12):
				var p := Vector4(rng.randf_range(-6.3,8.1),rng.randf_range(-1.4,1.3),0.0,rng.randf_range(-0.1,0.1))
				if axis == 0:
					p.x = -6.91 if side<0 else 8.91
					p.z = rng.randf_range(-2.5,2.5)
				else:
					p.z = side*2.78
				moss_specs.append({"center":p,"radius":rng.randf_range(0.13,0.23),"color":Color("#536c3b").lerp(Color("#728548"),rng.randf())})
	# Lichen also gathers on the ceiling seams.
	for _i in range(16):
		var p := Vector4(rng.randf_range(-6.3,8.1),1.70,rng.randf_range(-2.5,2.5),rng.randf_range(-0.1,0.1))
		moss_specs.append({"center":p,"radius":rng.randf_range(0.14,0.22),"color":Color("#536c3b").lerp(Color("#728548"),rng.randf())})

func build_modern_props() -> void:
	# Screens and route maps are spaced through the tutorial corridor.
	for x in [-5.5,-2.8,0.0,2.8,5.6,7.75]:
		for side in [-1,1]:
			modern_prop_specs.append({"center":Vector4(x,0.62,side*2.72,0.0),"half":Vector4(0.38,0.46,0.22,0.48),"tint":Color("#78c5d0"),"detail":2.0})
	for x in [-4.4,0.4,5.2,7.75]:
		for side in [-1,1]:
			modern_prop_specs.append({"center":Vector4(x,-0.35,side*2.72,0.0),"half":Vector4(0.68,0.40,0.20,0.52),"tint":Color("#a5d0c7"),"detail":1.0})
	# Freestanding control cabinets in the later bays, with recessed screens
	# and a foot plinth so they occupy visible floor space like ship equipment.
	for i in range(4):
		var x: float = [-3.7,1.65,6.6,8.05][i]
		var z := -0.95 if i%2==0 else 0.95
		modern_prop_specs.append({"center":Vector4(x,-0.98,z,0.0),"half":Vector4(0.58,0.67,0.52,0.72),"tint":Color("#526a78")})
		modern_prop_specs.append({"center":Vector4(x,-0.26,z,0.0),"half":Vector4(0.49,0.25,0.46,0.63),"tint":Color("#75bfc3"),"detail":2.0})
		modern_prop_specs.append({"center":Vector4(x,-1.64,z,0.0),"half":Vector4(0.72,0.12,0.66,0.82),"tint":Color("#344d5d")})
		# Four chunky fasteners frame each screen face.
		for bx in [-1,1]:
			for by in [-1,1]:
				modern_prop_specs.append({"center":Vector4(x+bx*0.40,-0.26+by*0.17,z-0.47,0.0),"half":Vector4(0.045,0.045,0.04,0.08),"tint":Color("#d0ad67")})
	# Broken maintenance consoles, loose display plates, and scattered floor housings
	# give the abandoned era readable silhouettes beyond the surface material.
	for i in range(7):
		var x := -5.7+i*2.40
		var side := -1 if i%2==0 else 1
		var y := -0.05+(0.16 if i%3==0 else 0.0)
		var z := side*2.60
		var rust_tint := Color("#806447").lerp(Color("#58645a"),float(i%3)*0.18)
		abandoned_prop_specs.append({"center":Vector4(x,y,z,0.0),"half":Vector4(0.56,0.34,0.18,0.58),"tint":rust_tint})
		# A fractured screen surround and a separated lower control strip.
		abandoned_prop_specs.append({"center":Vector4(x,y+0.38,z,0.0),"half":Vector4(0.61,0.045,0.21,0.62),"tint":Color("#b08b55")})
		abandoned_prop_specs.append({"center":Vector4(x,y-0.30,z-side*0.08,0.0),"half":Vector4(0.38,0.07,0.24,0.43),"tint":Color("#514d43")})
	# Old floor equipment lies in irregular clusters through the passage.
	for i in range(6):
		var x: float = [-4.9,-2.1,0.7,3.5,6.3,8.25][i]
		var z := -1.15 if i%2==0 else 1.20
		abandoned_prop_specs.append({"center":Vector4(x,-1.48,z,0.04*(i%2)),"half":Vector4(0.42,0.16,0.39,0.50),"tint":Color("#625744")})
		if i%2==0:
			abandoned_prop_specs.append({"center":Vector4(x+0.28,-1.22,z+0.20,0.0),"half":Vector4(0.22,0.12,0.24,0.30),"tint":Color("#85704c")})
	# Open cargo crates built from separate boards. Gaps and uneven tones keep
	# these from reading as smooth shader-colored cubes.
	for crate_index in range(2):
		var x := -2.8+crate_index*7.0
		var z := 1.05 if crate_index==0 else -1.10
		for row in range(5):
			var board_y := -1.65+row*0.15
			var board_color := Color("#76563a").lerp(Color("#ad8050"),float((row+crate_index)%3)*0.20)
			abandoned_prop_specs.append({"center":Vector4(x,board_y,z,0.0),"half":Vector4(0.62,0.055,0.42,0.48),"tint":board_color})
		for end_x in [-1,1]:
			abandoned_prop_specs.append({"center":Vector4(x+end_x*0.55,-1.26,z,0.0),"half":Vector4(0.075,0.42,0.075,0.50),"tint":Color("#594632")})
		for side_z in [-1,1]:
			abandoned_prop_specs.append({"center":Vector4(x,-1.26,z+side_z*0.37,0.0),"half":Vector4(0.55,0.06,0.065,0.46),"tint":Color("#896943")})

	# Paired console desks, machinery towers and overhead service rails in every bay.
	for x in [-5.2,-2.5,1.3,3.0,5.5,7.9]:
		for side in [-1,1]:
			var z: float = side*2.05
			modern_prop_specs.append({"center":Vector4(x,-0.70,z,3.2),"half":Vector4(0.68,0.09,0.52,4.2),"tint":Color("#829da4")})
			for leg in [-1,1]:
				modern_prop_specs.append({"center":Vector4(x+leg*0.51,-1.24,z,3.2),"half":Vector4(0.10,0.48,0.34,4.2),"tint":Color("#435964")})
			modern_prop_specs.append({"center":Vector4(x,-0.39,z+side*0.23,3.2),"half":Vector4(0.53,0.25,0.12,4.2),"tint":Color("#66c4c9"),"detail":2.0})
		modern_prop_specs.append({"center":Vector4(x,1.54,0,3.2),"half":Vector4(0.10,0.12,2.70,4.2),"tint":Color("#526572")})
	for specs in [modern_prop_specs,abandoned_prop_specs]:
		for prop in specs:
			var center: Vector4 = prop.center
			var half: Vector4 = prop.half
			center.w = 0.0 if center.x < 0.0 else (3.0 if center.x < 4.15 else 5.1)
			half.w = minf(half.w,0.70)
			# Reserve the center lane, sizing board, receiver and landing in both views.
			if absf(center.z) < 1.7 and center.y < 1.2:
				center.z = -2.15 if center.z < 0.0 else 2.15
				half.z = minf(half.z,0.40)
			if center.x > 0.0 and center.x < 4.2 and center.z < 0.0:
				center.z = 2.15
				half.z = minf(half.z,0.40)
			prop.center = center
			prop.half = half

func build_shared_ship_layout() -> void:
	# One furnishing plan for both eras. Each unit has bounded X and W extent,
	# so both endpoint slices encounter actual furniture without corridor-long slabs.
	modern_prop_specs.clear()
	abandoned_prop_specs.clear()
	for x in [-5.8,-3.7,-1.6,0.5,2.6,4.7,6.8,8.3]:
		for w in [0.35,2.95,5.55]:
			for side in [-1,1]:
				if side < 0 and x > 0.0 and x < 4.15: continue
				var z: float = side*2.28
				var width := 0.42 if x > 7.5 else 0.94
				modern_prop_specs.append({"center":Vector4(x,-1.20,z,w),"half":Vector4(width,0.55,0.38,1.15),"tint":Color("#405665")})
				modern_prop_specs.append({"center":Vector4(x,-0.57,z,w),"half":Vector4(width+0.04,0.07,0.44,1.19),"tint":Color("#8a9fa8")})
				modern_prop_specs.append({"center":Vector4(x,-0.24,z+side*0.15,w),"half":Vector4(width*0.80,0.25,0.13,0.96),"tint":Color("#78b9bc"),"detail":2.0})
				# Raised input rail on the worktop; separated from the monitor face.
				modern_prop_specs.append({"center":Vector4(x,-0.45,z-side*0.22,w),"half":Vector4(width*0.70,0.04,0.08,0.87),"tint":Color("#d0ac68")})
	# Large framed navigation displays above the same desks in both timelines.
	for x in [-5.8,-3.7,-1.6,0.5,2.6,4.7,6.8]:
		for w in [0.35,2.95,5.55]:
			for side in [-1,1]:
				var z: float = side*2.70
				modern_prop_specs.append({"center":Vector4(x,0.95,z,w),"half":Vector4(0.92,0.53,0.10,1.12),"tint":Color("#263b4a")})
				modern_prop_specs.append({"center":Vector4(x,0.95,z-side*0.125,w),"half":Vector4(0.82,0.43,0.02,1.02),"tint":Color("#72c1c7"),"detail":1.0})

func build_fasteners() -> void:
	# Small low-poly rivets trace structural seams across every corridor bay.
	var mesh := SphereMesh.new()
	mesh.radius = 0.065
	mesh.height = 0.11
	mesh.radial_segments = 6
	mesh.rings = 3
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = 48
	multimesh.visible_instance_count = 0
	ship_fasteners.multimesh = multimesh
	fastener_material.albedo_color = Color("#b5a16d")
	fastener_material.metallic = 0.78
	fastener_material.roughness = 0.32
	ship_fasteners.material_override = fastener_material
	ship_fasteners.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ship_fasteners)
	for x in [-5.8,-1.8,2.2,6.2]:
		for y in [-1.32,1.32]:
			for side in [-1,1]:
				fastener_specs.append({"center":Vector4(x,y,side*2.78,0.0),"radius":0.065})
	for x in [-6.83,8.83]:
		for z in [-2.0,0.0,2.0]:
			fastener_specs.append({"center":Vector4(x,0.0,z,0.0),"radius":0.065})
	for x in [-5.5,-1.5,2.5,6.5]:
		for z in [-2.0,2.0]:
			fastener_specs.append({"center":Vector4(x,1.73,z,0.0),"radius":0.065})
	for x in [-4.0,2.0,7.0]:
		for z in [-2.0,2.0]:
			fastener_specs.append({"center":Vector4(x,-1.73,z,0.0),"radius":0.065})

func update_fasteners(field: Field, inspecting: bool) -> void:
	if inspecting:
		ship_fasteners.visible = false
		return
	var blend := visual_transition_amount if visual_transition_active else float(field.mode)
	if blend < 0.015:
		ship_fasteners.visible = false
		return
	var basis: Dictionary = visual_basis(field)
	var offset: float = basis.normal.dot(field.player)
	var transforms: Array[Transform3D] = []
	for spec in fastener_specs:
		var center: Vector4 = spec.center
		if visual_reveal_active and center.x >= visual_reveal_boundary: continue
		var radius: float = spec.radius
		var distance := absf(basis.normal.dot(center)-offset)
		var support := radius*2.4
		if distance >= support: continue
		var depth := distance/support
		var fade := 1.0-smoothstep(0.48,1.0,depth)
		var size := radius*(1.0-blend+blend*(0.72+0.28*sqrt(maxf(0.0,1.0-depth*depth))))*fade
		if size < 0.006: continue
		var point := World.to_view_with_rows(center,basis.rows)
		transforms.append(Transform3D(Basis().scaled(Vector3(size,size*0.62,size)),point))
	var multimesh: MultiMesh = ship_fasteners.multimesh
	for i in range(transforms.size()): multimesh.set_instance_transform(i,transforms[i])
	multimesh.visible_instance_count = transforms.size()
	ship_fasteners.visible = not transforms.is_empty()

func update_moss(basis: Dictionary, field: Field, blend: float) -> void:
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var offset: float = basis.normal.dot(field.player)
	for spec in moss_specs:
		var center: Vector4 = spec.center
		var radius: float = spec.radius
		var distance := absf(basis.normal.dot(center)-offset)
		var support := radius*2.0
		if distance >= support: continue
		var depth := distance/support
		var fade := 1.0-smoothstep(0.42,1.0,depth)
		var size := radius*(0.72+0.28*sqrt(maxf(0.0,1.0-depth*depth)))*fade*(1.0-blend)
		if size < 0.01: continue
		var point := World.to_view_with_rows(center,basis.rows)
		transforms.append(Transform3D(Basis().scaled(Vector3.ONE*size),point))
		colors.append(Color(spec.color).lerp(Color("#415b51"),blend))
	var multimesh: MultiMesh = moss_clumps.multimesh
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i,transforms[i])
		multimesh.set_instance_color(i,colors[i])
	multimesh.visible_instance_count = transforms.size()
	moss_clumps.visible = transforms.size()>0

func update_vines(field: Field, inspecting: bool) -> void:
	if inspecting:
		last_vine_key.clear()
		vine_stems.visible = false
		vine_leaves.visible = false
		moss_clumps.visible = false
		return
	var basis: Dictionary = visual_basis(field)
	var blend := visual_transition_amount if visual_transition_active else float(field.mode)
	var slice_offset: float = basis.normal.dot(field.player)
	var key := [basis.rows,slice_offset,blend,visual_reveal_active,visual_reveal_boundary]
	if key == last_vine_key: return
	last_vine_key = key
	var theme_scale := 1.0-blend
	if theme_scale < 0.015:
		vine_stems.visible = false
		vine_leaves.visible = false
		moss_clumps.visible = false
		return
	var stem_transforms: Array[Transform3D] = []
	var stem_colors: Array[Color] = []
	var leaf_transforms: Array[Transform3D] = []
	var leaf_colors: Array[Color] = []
	# Fixed copies in each era bay; never relocate foliage with the player.
	for vegetation_w in [0.0,3.0,5.8]:
		for path in vine_paths:
			var points: Array[Vector4] = path.points
			var radius: float = path.radius
			for i in range(points.size()-1):
				var p0: Vector4 = points[i]
				var p1: Vector4 = points[i+1]
				if visual_reveal_active:
					if p0.x >= visual_reveal_boundary and p1.x >= visual_reveal_boundary: continue
					if p0.x < visual_reveal_boundary and p1.x > visual_reveal_boundary:
						p1 = p0.lerp(p1,(visual_reveal_boundary-p0.x)/(p1.x-p0.x))
					elif p1.x < visual_reveal_boundary and p0.x > visual_reveal_boundary:
						p0 = p1.lerp(p0,(visual_reveal_boundary-p1.x)/(p0.x-p1.x))
				p0.w += vegetation_w
				p1.w += vegetation_w
				var d0: float = basis.normal.dot(p0)-slice_offset
				var d1: float = basis.normal.dot(p1)-slice_offset
				# Give each vine a broad, soft 4D cross-section so it lingers as the
				# slicing plane turns past it instead of popping out at one angle.
				var slice_support := radius*2.0
				if absf(d0)>slice_support and absf(d1)>slice_support: continue
				var q0 := World.to_view_with_rows(p0,basis.rows)
				var q1 := World.to_view_with_rows(p1,basis.rows)
				var delta := q1-q0
				var length := delta.length()
				if length < 0.002: continue
				var depth := clampf((absf(d0)+absf(d1))*0.5/slice_support,0.0,1.0)
				var slice_fade := 1.0-smoothstep(0.42,1.0,depth)
				var tube_radius := radius*(0.72+0.28*sqrt(maxf(0.0,1.0-depth*depth)))*slice_fade*theme_scale
				if tube_radius < 0.006: continue
				var y_axis := delta/length
				var reference := Vector3.UP if absf(y_axis.dot(Vector3.UP))<0.94 else Vector3.RIGHT
				var x_axis := reference.cross(y_axis).normalized()
				var z_axis := x_axis.cross(y_axis).normalized()
				var center := (q0+q1)*0.5
				stem_transforms.append(Transform3D(Basis(x_axis*tube_radius,y_axis*length,z_axis*tube_radius),center))
				stem_colors.append(Color(path.get("color",Color("#527343"))).darkened(0.10+0.18*(0.5+0.5*sin(float(i)*2.39+points[0].x*5.1))).lerp(Color("#344d4b"),blend))
				if int(path.leaf_stride)>0 and i % int(path.leaf_stride)==0 and tube_radius>0.025:
					leaf_transforms.append(Transform3D(Basis(x_axis*tube_radius*1.6,y_axis*tube_radius*2.5,z_axis*tube_radius*0.5),center+x_axis*tube_radius*0.7))
					leaf_colors.append(Color("#648d4c").lerp(Color("#465d50"),blend))
	var stems: MultiMesh = vine_stems.multimesh
	if stems.instance_count < stem_transforms.size(): stems.instance_count = stem_transforms.size()
	for i in range(stem_transforms.size()):
		stems.set_instance_transform(i,stem_transforms[i])
		stems.set_instance_color(i,stem_colors[i])
	stems.visible_instance_count = stem_transforms.size()
	var leaves: MultiMesh = vine_leaves.multimesh
	if leaves.instance_count < leaf_transforms.size(): leaves.instance_count = leaf_transforms.size()
	for i in range(leaf_transforms.size()):
		leaves.set_instance_transform(i,leaf_transforms[i])
		leaves.set_instance_color(i,leaf_colors[i])
	leaves.visible_instance_count = leaf_transforms.size()
	vine_stems.visible = not stem_transforms.is_empty()
	vine_leaves.visible = not leaf_transforms.is_empty()
	stem_material.albedo_color = Color.WHITE
	leaf_material.albedo_color = Color.WHITE
	update_moss(basis,field,blend)
