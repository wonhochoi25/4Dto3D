extends Control

const Lessons = preload("res://levels/survey_school/lessons.gd")
const Field = preload("res://levels/survey_school/field.gd")
const Gallery = preload("res://levels/survey_school/gallery_view.gd")
const Reader = preload("res://levels/survey_school/reader.gd")
const SAVE := "user://pip_level_one.cfg"
const LAB := "res://scenes/app.tscn"
const CAMPAIGN := "res://hybrid/missing_span.tscn"
const CONTROLS := "WASD   Move     Mouse   Look     Q / E   Down / up\nShift   Move slowly     Hold 1   Blend to abandoned     Hold 2   Blend to modern\n1 / 2 also select the gameplay axes when collision checks allow\n3   Snap the visual blend to the current gameplay axis\nF   Inspect / return     Drag   Orbit in inspection mode     Scroll   Zoom\nG   Resize / release     T   Carry / release     ← / →   Turn mounted tesseract\n\n, / .   Review Pip’s cards     H   Hint     Enter   Continue\nTab   Show cursor     Esc   Menu"
const INITIAL_LOOK := Vector2(-PI/2,0)
var beat := 0
var page := 0
var showing_hint := false
var field := Field.new()
var gallery := Gallery.new()
var reader := Reader.new()
var look := INITIAL_LOOK
var inspecting := false
var dragging := false
var active := false
var save_path := SAVE
const VISUAL_BLEND_SPEED := 0.85
var visual_blend := 0.0
var visual_blend_lock := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gallery)
	add_child(reader)
	reader.action.connect(command)
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(save_path) and cfg.load(save_path)==OK:
		load_checkpoint(cfg.get_value("level","checkpoint",{}))
	active = true
	visual_blend = float(field.mode)
	resume(false)
	refresh()
	gallery.follow_player(1.0,inspecting,true)

func snapshot() -> Dictionary:
	return {
		"beat":beat,"page":page,"hint":showing_hint,"look":look,"inspect":inspecting,
		"orbit":Vector3(gallery.orbit_angle,gallery.orbit_height,gallery.orbit_size),
		"progress":field.progress,"player":field.player,"mode":field.mode,
		"box":field.box.position,"scale":field.box.scale,"angle":field.angle,"docked":field.docked,
		"powered":field.powered,"lamps":field.lamps.duplicate(),"complete":field.complete,
		"inspected":field.inspected,"walked_w":field.walked_w,"cleared_slot":field.cleared_slot,
		"carried_transfer":field.carried_transfer,"hold":field.grab.hold,
		"anchor":field.grab._anchor_offset,"ratio":field.grab._scale_per_depth
	}

func load_checkpoint(data: Dictionary) -> void:
	if data.is_empty(): return
	beat = clampi(data.beat,0,Lessons.TASKS.size()-1)
	page = clampi(data.page,0,beat)
	showing_hint = data.hint
	look = data.look
	inspecting = data.inspect
	gallery.orbit_angle = data.orbit.x
	gallery.orbit_height = data.orbit.y
	gallery.orbit_size = data.orbit.z
	for prop in ["progress","player","mode","angle","docked","powered","lamps","complete","inspected","walked_w","cleared_slot","carried_transfer"]:
		field.set(prop,data[prop])
	field.box.position = data.box
	field.box.scale = data.scale
	field.grab.hold = data.hold
	field.grab.held = field.box if data.hold!=Field.Grab.Hold.RELEASED else null
	field.grab._anchor_offset = data.anchor
	field.grab._scale_per_depth = data.ratio
	if field.powered: field.walls.erase(field.gate)

func save() -> void:
	if not active: return
	var cfg := ConfigFile.new()
	cfg.set_value("level","checkpoint",snapshot())
	if cfg.save(save_path)!=OK: push_warning("Could not save Level 1 progress.")

func menu() -> void:
	save()
	get_tree().paused = true
	dragging = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var options := [["Resume","resume"],["Retry level","retry"],["Controls","controls"],["Exit Tutorial","lab"]]
	if field.complete: options.push_front(["Continue to The Missing Span","campaign"])
	reader.menu("Level 1 with Pip","",options)

func resume(capture := true) -> void:
	get_tree().paused = false
	reader.close_menu()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture and not inspecting else Input.MOUSE_MODE_VISIBLE

func command(action: String) -> void:
	match action:
		"menu": menu()
		"controls": reader.menu("Controls",CONTROLS,[["Back to menu","menu"],["Resume","resume"]])
		"resume": resume()
		"retry":
			field = Field.new()
			visual_blend = 0.0
			gallery.end_visual_transition()
			beat = 0
			page = 0
			showing_hint = false
			look = INITIAL_LOOK
			inspecting = false
			gallery.last_room.clear()
			resume(false)
			save()
		"lab","campaign":
			if action=="campaign" and not field.complete: return
			save()
			active = false
			get_tree().paused = false
			get_tree().change_scene_to_file(LAB if action=="lab" else CAMPAIGN)
		"back","next":
			page = clampi(page+(-1 if action=="back" else 1),0,beat)
			showing_hint = false
		"hint": showing_hint = not showing_hint
		"continue":
			if page!=beat or field.progress<=beat: return
			if beat==Field.Beat.ROTATE:
				menu()
				reader.menu("Delivery complete","",[["Continue to The Missing Span","campaign"],["Exit Tutorial","lab"],["Back to room","resume"]])
			else:
				beat += 1
				page = beat
				showing_hint = false
				field.message = ""
				save()
	if active: refresh()

func aim() -> Vector3:
	return -Basis.from_euler(Vector3(look.y,look.x,0)).z

func key(code: Key) -> float:
	return float(Input.is_physical_key_pressed(code))

func request_slice(next: int) -> void:
	if next == field.mode: return
	field.change_slice(next,aim())
	if field.mode == next:
		if not gallery.visual_transition_active: gallery.begin_visual_transition(0,1)
		gallery.set_visual_transition_amount(visual_blend)

func _physics_process(dt: float) -> void:
	if not active or get_tree().paused: return
	var blend_direction := key(KEY_2)-key(KEY_1)
	if visual_blend_lock:
		if key(KEY_1)==0.0 and key(KEY_2)==0.0: visual_blend_lock = false
		blend_direction = 0.0
	if blend_direction != 0.0:
		var target := 1.0 if blend_direction > 0.0 else 0.0
		if not is_equal_approx(visual_blend,target):
			if not gallery.visual_transition_active:
				gallery.begin_visual_transition(0,1)
				gallery.set_visual_transition_amount(visual_blend)
			visual_blend = move_toward(visual_blend,target,VISUAL_BLEND_SPEED*dt)
			gallery.set_visual_transition_amount(visual_blend)
		if is_equal_approx(visual_blend,target) and is_equal_approx(visual_blend,float(field.mode)):
			gallery.end_visual_transition()
	elif gallery.visual_transition_active and is_equal_approx(visual_blend,float(field.mode)):
		gallery.end_visual_transition()
	if not inspecting and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var movement := Vector3(key(KEY_D)-key(KEY_A),key(KEY_E)-key(KEY_Q),key(KEY_S)-key(KEY_W))
		var speed := 0.85 if key(KEY_SHIFT) else 3.0
		var turn := key(KEY_RIGHT)-key(KEY_LEFT)
		if turn: field.turn(turn*dt*50)
		field.step(Basis(Vector3.UP,look.x)*movement.limit_length(1)*dt*speed,aim(),dt)
	refresh()
	gallery.follow_player(dt,inspecting,true)

func refresh() -> void:
	var ready := field.progress>beat
	var message := field.message if page==beat else ""
	if page==beat and message=="":
		if field.rim_blocked: message = "The tesseract caught the rim. Check its size and line up with the slot."
		elif ready: message = "Ready when you are."
		elif beat==Field.Beat.ROTATE and field.powered:
			message = "The corner reached the contact along W. Go around the cradle and through the open exit."
		elif beat==Field.Beat.ROTATE and field.angle>0:
			message = "As the corner swings outward along W, it closes the gap to the orange contact."
	reader.display(beat,page,showing_hint,ready,message)
	reader.show_axes(field,inspecting,Input.mouse_mode==Input.MOUSE_MODE_CAPTURED)
	gallery.present(field,inspecting,look)

func _input(event: InputEvent) -> void:
	if not active or not event is InputEventKey or not event.pressed or event.echo: return
	var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if code==KEY_ESCAPE:
		command("resume" if get_tree().paused else "menu")
	elif not get_tree().paused:
		match code:
			KEY_COMMA: command("back")
			KEY_PERIOD: command("next")
			KEY_H: command("hint")
			KEY_ENTER,KEY_KP_ENTER: command("continue")
			KEY_TAB:
				if not inspecting:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
			_: return
	else: return
	get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not active or get_tree().paused: return
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
		match code:
			KEY_F:
				inspecting = not inspecting
				dragging = false
				if inspecting: field.inspect()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inspecting else Input.MOUSE_MODE_CAPTURED
			KEY_1,KEY_2:
				if not inspecting or field.grab.held==null: request_slice(int(code==KEY_2))
			KEY_3:
				visual_blend = float(field.mode)
				visual_blend_lock = true
				gallery.end_visual_transition()
			KEY_G,KEY_T:
				if not inspecting:
					field.interact(Field.Grab.Hold.RESIZE if code==KEY_G else Field.Grab.Hold.CARRY,aim())
			_: return
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			dragging = inspecting and event.pressed
			if not inspecting and event.pressed: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif inspecting and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			gallery.orbit_size = clampf(gallery.orbit_size+(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1),4,22)
	elif event is InputEventMouseMotion:
		if inspecting and dragging:
			gallery.orbit_angle -= event.relative.x*0.007
			gallery.orbit_height = clampf(gallery.orbit_height+event.relative.y*0.006,-1.2,1.2)
		elif not inspecting and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
			look.x -= event.relative.x*0.0024
			look.y = clampf(look.y-event.relative.y*0.0024,-1.48,1.48)
	else: return
	get_viewport().set_input_as_handled()
	refresh()

func _notification(what: int) -> void:
	if not active: return
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and not get_tree().paused: menu()
	if what==NOTIFICATION_WM_CLOSE_REQUEST: save()

func _exit_tree() -> void:
	save()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
