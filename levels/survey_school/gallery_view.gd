extends "res://hybrid/missing_span/view.gd"

const Field = preload("res://levels/survey_school/field.gd")
const AXIS_PALETTE := [Color("#ff948b"),Color("#8ee5a8"),Color("#88bcff"),Color("#d3a5ff")]
var axes := Node3D.new()
var axes_mode := -1
var cues: Array = []

func _ready() -> void:
	super()
	add_child(axes)

func inspection_focus(model: Span) -> Vector3:
	return World.to_view(model.player,model.mode)

func present(model: Span, inspecting: bool, look: Vector2) -> void:
	var field := model as Field
	var updated_cues := [field.fits(),field.progress]
	if cues != updated_cues:
		cues = updated_cues
		last_room.clear()
	super(model,inspecting,look)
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
	clear_items(geometry)
	for wall in field.walls:
		var tint := Color("#324a60")
		match wall.kind:
			"shell":
				if inspecting and wall.high.y>Field.ROOM_LOW.y: continue
				tint = Color("#263849")
			"divider": tint = Color("#426e82")
			"slot": tint = Color("#4b505e")
			"jaw": tint = Color("#598f87")
			"gate": tint = Color("#67523e")
		box_slice(wall.low,wall.high,field,fixed,tint,wall.kind=="shell" or wall.kind=="divider")

	var band := field.doorway_band()
	for i in range(15):
		var w := -0.1+0.25*i
		box_slice(Vector4(-6.9,-1.77,-0.17,w),Vector4(-0.33,-1.72,0.17,w+0.16),field,fixed,TEAL.darkened(0.28))
	box_slice(Vector4(-6.9,-1.77,-0.85,band.x),Vector4(-0.33,-1.71,0.85,band.y),field,fixed,TEAL)
	frame(field,Field.DOOR_LOW,Field.DOOR_HIGH,TEAL,fixed)
	frame(field,Field.SLOT_LOW,Field.SLOT_HIGH,Color("#ff806c") if field.rim_blocked else TEAL,fixed)

	if field.mode == 0:
		if field.progress==Field.Beat.MOVE:
			var light := World.to_view(Field.ENTRY_LIGHT,0)
			piece(geometry,light+Vector3.DOWN*1.74,Vector3(0.9,0.08,0.9),TEAL)
			stroke(geometry,light+Vector3.DOWN*1.7,light+Vector3.DOWN*0.95,0.09,BRASS)
			piece(geometry,light+Vector3.DOWN*0.91,Vector3.ONE*0.18,TEAL)
			sign_at("PIP’S MARKER",light+Vector3.DOWN*0.52,TEAL)
		if fixed >= band.x and fixed <= band.y:
			var board := World.to_view(Field.BOARD,0)
			var tint := TEAL if field.fits() else BRASS
			piece(geometry,board,Vector3(0.07,1.65,1.65),Color("#213e50"))
			for side in [-1,1]:
				var edge: float = side*Field.FIT_SIZE
				piece(geometry,board+Vector3(-0.05,edge,0),Vector3(0.03,0.04,2*Field.FIT_SIZE),tint)
				piece(geometry,board+Vector3(-0.05,0,edge),Vector3(0.03,2*Field.FIT_SIZE,0.04),tint)
			sign_at("SIZING BOARD",board+Vector3(-0.1,0.91,0),tint)
			sign_at("DELIVERY SLOT",Vector3(Field.SLOT_LOW.x-0.1,0.96,0),TEAL)
			var landing := World.to_view(Field.LANDING,0)
			piece(geometry,landing+Vector3.DOWN*1.76,Vector3(0.9,0.06,1.1),TEAL)
			for i in range(5):
				piece(geometry,Vector3(Field.SLOT_HIGH.x+0.24+i*0.38,-1.77,0),Vector3(0.19,0.04,0.16),TEAL.darkened(0.24))
			sign_at("SWITCH HERE  ·  2",landing+Vector3(0,-0.79,0.6),TEAL)
	elif absf(fixed-Field.WHEEL.x)<=0.6:
		var cradle := World.to_view(Field.WHEEL,1)
		piece(geometry,cradle+Vector3.DOWN*1.75,Vector3(1.3,0.08,1.35),TEAL.darkened(0.4))
		add_wire_box(cradle,Vector3(1.25,1.24,1.25),TEAL)
		sign_at("RECEIVER",cradle+Vector3(0,-0.97,0),TEAL)
		var exit_color := TEAL if field.powered else BRASS
		sign_at("EXIT",Vector3(Field.SHUTTER_W-0.09,0.91,1.60),exit_color)
		for y in [-1.74,1.74]:
			piece(geometry,Vector3(Field.SHUTTER_W-0.035,y,0),Vector3(0.11,0.075,5.6),exit_color)
		for z in [-2.7,2.7]:
			piece(geometry,Vector3(Field.SHUTTER_W-0.035,0,z),Vector3(0.11,3.5,0.075),exit_color)
		for i in range(7):
			piece(geometry,Vector3(3.05+i*0.28,-1.77,0),Vector3(0.19,0.05,0.25),TEAL.darkened(0.25))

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
		var p := World.to_view(probe-model.contact_origin(),model.mode)
		piece(trace,p,Vector3.ONE*0.12,lamp)
		stroke(trace,p,p-Vector3.UP*0.63,0.034,lamp)
