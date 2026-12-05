extends SceneTree

const School = preload("res://levels/survey_school/school.gd")
const Field = School.Field
var school: School
var problems := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if ok: return
	problems += 1
	if is_instance_valid(school):
		printerr(message," | progress ",school.field.progress," player ",school.field.player," box ",school.field.box.position," ×",school.field.box.scale," ",school.field.message)
	else: printerr(message)

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func hold_key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func click(at: Vector2, down: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.button_index = button
	event.pressed = down
	root.push_input(event,true)

func move(distance: Vector3) -> void:
	var frames := maxi(1,ceili(distance.length()/0.04))
	for i in frames: school.field.step(distance/frames,school.aim(),1.0/60.0)
	school.refresh()

func capture(name: String) -> void:
	if "--captures" not in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/level-one-"+name+".png")

func run() -> void:
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	var launch: Button
	for button in current_scene.find_children("*","Button",true,false):
		if button.text=="Learn with Pip": launch = button
	if not launch:
		printerr("Missing launcher")
		quit(1)
		return
	launch.pressed.emit()
	await scene_changed
	school = current_scene as School
	school.save_path = "res://.godot/level-one-test-%s.cfg" % OS.get_process_id()
	school.command("retry")
	var world := school.field
	var center := Vector2(root.size)*0.5
	click(center,true)
	click(center,false)
	if DisplayServer.get_name()!="headless":
		check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"Click captures cursor")
		hold_key(KEY_W,true)
		for i in 12: await physics_frame
		hold_key(KEY_W,false)
		check(world.player.x>Field.ENTRY_LIGHT.x-3.65,"W moves in first person")
	var original: String = school.reader.speech.text
	press(KEY_ENTER)
	check(school.beat==0 and school.reader.advance.disabled,"Cannot skip movement")
	for i in 20: await process_frame
	check(school.reader.speech.text==original,"Reading stays visible")
	move(Vector3.RIGHT*(Field.ENTRY_LIGHT.x-world.player.x))
	check(school.reader.speech.text==original and not school.reader.advance.disabled,"Movement waits for Continue")
	press(KEY_ENTER)
	check(school.beat==Field.Beat.AXES,"Movement advances")
	press(KEY_COMMA)
	check(school.page==0 and school.beat==1,"Earlier card is reviewable")
	press(KEY_PERIOD)
	press(KEY_H)
	check(school.reader.feedback.text==School.Lessons.TASKS[1][2],"Optional hint")
	press(KEY_H)
	move(Vector3.RIGHT*3)
	check(world.player.x<Field.DOOR_LOW.x,"Wrong W slice blocks the doorway")
	move(Vector3.LEFT*(world.player.x-Field.ENTRY_LIGHT.x))
	var before := world.player
	press(KEY_F)
	check(school.reader.ruler_panel.visible and school.reader.ruler.axis_name=="W","XYZ inspection shows W ruler")
	check(school.reader.ruler.landmark==world.doorway_band() and school.gallery.axes_mode==0,"Ruler uses full player clearance and shows current triad")
	await capture("inspection")
	click(center,true)
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.relative = Vector2(65,20)
	var old_orbit := school.gallery.orbit_angle
	root.push_input(motion,true)
	click(center,false)
	click(center,true,MOUSE_BUTTON_WHEEL_UP)
	check(school.gallery.orbit_angle!=old_orbit and world.player==before,"Orbit changes view while position stays fixed")
	press(KEY_2)
	check(school.reader.ruler.axis_name=="X" and school.gallery.axes_mode==1 and world.player==before,"YZW inspection shows X ruler without moving player")
	press(KEY_F)
	move(Vector3.RIGHT*3.0)
	press(KEY_1)
	move(Vector3.RIGHT*(0.84-world.player.x))
	check(world.progress==Field.Beat.RESIZE,"Inspect, move in W, and cross the divider in XYZ")
	press(KEY_ENTER)
	move(Vector3.FORWARD*1.6)
	await capture("workshop")
	press(KEY_G)
	check(world.grab.hold==Field.Grab.Hold.RESIZE,"G picks up the original tesseract")
	press(KEY_2)
	check(world.mode==0,"Perspective grip blocks slice transfer")
	move(Vector3.RIGHT*2.15)
	check(world.fits(),"Walk toward the sizing board to physically shrink")
	press(KEY_G)
	check(world.progress==Field.Beat.CARRY,"G release commits the fit")
	press(KEY_ENTER)
	press(KEY_T)
	move(Vector3.BACK*1.6)
	move(Vector3.RIGHT*(Field.LANDING.x-world.player.x))
	check(world.cleared_slot,"Full tesseract fits through slot")
	var carried_size := world.box.scale
	var before_switch := world.player
	press(KEY_2)
	check(world.mode==1 and world.carried_transfer and world.player==before_switch and world.box.scale==carried_size,"Landing switches a held box at its original size")
	move(Vector3.RIGHT*(Field.WHEEL.w-world.box.position.w))
	press(KEY_T)
	check(world.docked and world.progress==Field.Beat.ROTATE and not world.powered,"Delivery docks with contact open")
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(paused,"Pause menu")
	var saved := ConfigFile.new()
	check(saved.load(school.save_path)==OK,"Pause writes a checkpoint")
	school.load_checkpoint(saved.get_value("level","checkpoint",{}))
	check(world.docked and world.carried_transfer and school.page==Field.Beat.ROTATE,"Checkpoint preserves the solved delivery")
	press(KEY_ESCAPE)
	await capture("receiver")
	world.turn(22)
	school.refresh()
	check(not world.powered and world.walls.has(world.gate),"Partial turn does not open shutter")
	check(school.reader.speech.text.contains("X and W") and school.reader.feedback.text.contains("orange contact"),"Pip explains the turn while the corner approaches the contact")
	if DisplayServer.get_name()=="headless": world.turn(23)
	else:
		hold_key(KEY_RIGHT,true)
		for i in 48: await physics_frame
		hold_key(KEY_RIGHT,false)
	check(world.lamps[0] and world.powered and not world.walls.has(world.gate) and world.box.scale==carried_size,"One physical contact opens exit at constant size")
	school.refresh()
	check(school.reader.feedback.text.contains("open exit"),"Pip confirms the corner made contact")
	move(Vector3.BACK*1.45)
	move(Vector3.RIGHT*3.8)
	check(world.complete and not school.reader.advance.disabled,"Walk through the open exit")
	move(Vector3.LEFT*1.0)
	check(world.complete,"Completion survives walking back into the room")
	press(KEY_ENTER)
	check(paused and school.reader.menu_items.get_child(1).text=="Continue to The Missing Span","Completion offers next level")
	verify_fit()
	var checkpoint_path := school.save_path
	school.command("campaign")
	await scene_changed
	check(current_scene.scene_file_path==School.CAMPAIGN,"Completion launches The Missing Span")
	change_scene_to_file("res://levels/survey_school.tscn")
	await scene_changed
	school = current_scene as School
	school.save_path = checkpoint_path
	school.command("retry")
	press(KEY_ESCAPE)
	var leave: Button
	for child in school.reader.menu_items.get_children():
		if child is Button and child.text=="Exit Tutorial": leave = child
	check(leave!=null,"Pause menu offers Exit Tutorial")
	if leave:
		leave.pressed.emit()
		await scene_changed
		check(current_scene.scene_file_path==School.LAB and not paused,"Exit Tutorial returns to the lab and unpauses")
	print("Level 1 tutorial failures: ",problems)
	quit(int(problems>0))

func verify_fit() -> void:
	var blocked := Field.new()
	blocked.player = Vector4(1.02,0,0,3)
	blocked.box.position.z = 0
	blocked.progress = Field.Beat.RESIZE
	blocked.interact(Field.Grab.Hold.CARRY,Vector3.RIGHT)
	for i in range(110): blocked.step(Vector3.RIGHT*0.05,Vector3.RIGHT,1.0/60.0)
	check(blocked.box.position.x<Field.SLOT_LOW.x and blocked.rim_blocked,"Oversized solid cannot cross and lights the rim")
	check(absf(Field.PROBE)>Field.FIT_SIZE and absf(Field.PROBE)<Field.MIN_SIZE*sqrt(2),"All advertised sizes start clear and can reach the contact")
