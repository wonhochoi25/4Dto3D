extends SceneTree

const World = preload("res://hybrid/missing_span/world.gd")
var level
var world: World
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, caption: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",caption,"  player ",world.player,"  conductor ",world.box.position," ×",world.box.scale," ",world.message)

func press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	root.push_input(event,true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event,true)

func move(display_motion: Vector3, distance: float) -> void:
	var frames := ceili(distance / 0.04)
	for i in range(frames):
		world.step(display_motion*distance/frames,level.aim(),1.0/60)
	level.refresh()

func run() -> void:
	change_scene_to_file("res://scenes/app.tscn")
	await scene_changed
	var launch: Button
	for button in current_scene.find_children("*","Button",true,false):
		if button.text == "Play The Missing Span": launch = button
	if not launch:
		printerr("Missing lab launcher")
		quit(1)
		return
	launch.pressed.emit()
	await scene_changed
	level = current_scene
	world = level.world
	await capture("entry")
	if DisplayServer.get_name() != "headless":
		var click := InputEventMouseButton.new()
		click.position = root.size * 0.5
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click,true)
		check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"first click captures the pointer")
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(25,0)
		var previous_yaw: float = level.look.x
		root.push_input(motion,true)
		check(level.look.x!=previous_yaw,"captured motion routes to first-person look")
		level.look.x = previous_yaw
	var start := world.player
	press(KEY_2)
	level.update_guide(8)
	check(level.radio.visible and level.radio.text.contains("brass marks"),"Pip explains W alignment in YZW")
	level.view.follow_player(1,false,true)
	await capture("pip-rail")
	level.update_guide(8)
	check(not level.radio.visible,"heard observations expire without repeating")
	check(world.mode==1 and world.player==start and level.coords.text.contains("X -6.7 fixed"),"slice preserves pose and switches fixed axis")
	press(KEY_F)
	check(level.inspecting and level.view.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"inspection")
	press(KEY_G)
	check(world.grab.held==null,"inspection locks manipulation")
	press(KEY_F)
	press(KEY_1)
	move(Vector3.BACK,2.4)
	move(Vector3.RIGHT,0.7)
	press(KEY_G)
	check(world.grab.hold==World.Grab.Hold.RESIZE,"resize pickup through input")
	press(KEY_2)
	check(world.mode==0,"resize blocks transfer")
	move(Vector3.RIGHT,4.0)
	check(world.box.scale<0.65 and world.box.scale>0.3,"near glass shrinks the actual tesseract")
	press(KEY_G)
	var small := world.box.scale
	press(KEY_T)
	press(KEY_ESCAPE)
	var held_at := world.box.position
	level._physics_process(0.5)
	check(level.paused and world.grab.held==world.box and world.box.position==held_at,"menu pauses held state")
	for button in level.menu_items.get_children():
		if button is Button and button.text=="Controls":
			button.pressed.emit()
			check(level.detail.text.contains("Regular carry"),"menu controls")
		if button == level.guide_switch:
			button.pressed.emit()
			check(not level.guide_enabled and not level.radio.visible,"commentary can be silenced")
			button.pressed.emit()
		if button is Button and button.text=="Hint":
			button.pressed.emit()
			var first: String = level.detail.text
			button.pressed.emit()
			check(first!=level.detail.text,"menu progressive hints")
	press(KEY_ESCAPE)
	press(KEY_2)
	check(world.mode==1 and world.box.scale==small,"regular grip transfers at fixed scale")
	move(Vector3.RIGHT,3.0)
	check(level.observation().contains("inside the brass marks"),"rail alignment changes the observation")
	press(KEY_1)
	move(Vector3.RIGHT,3.7)
	check(world.player.x>1 and world.box.position.x>2 and world.box.scale==small,"deliver through service opening")
	press(KEY_T)
	press(KEY_G)
	check(world.grab.hold==World.Grab.Hold.RESIZE,"resize in far bay")
	move(Vector3.ZERO,0.04)
	check(world.box.scale>0.86 and world.box.scale<=1.05,"jaw height sets useful conductor size")
	# Moving the eye moves the gripped point along X at the size enforced by the jaws.
	var correction: float = World.CRADLE.x-world.box.position.x
	move(Vector3.RIGHT*signf(correction),absf(correction))
	press(KEY_G)
	check(world.docked and not world.powered,"released conductor docks with circuit open")
	check(level.observation().contains("contacts spaced along W"),"docked observation explains the dial")
	await capture("cradle")
	press(KEY_U)
	check(not world.docked and world.angle==0,"unseat for another size attempt")
	press(KEY_T)
	press(KEY_T)
	check(world.docked,"regular pickup and release can reseat the conductor")
	world.turn(28)
	check(world.lamps[0] and not world.lamps[1] and not world.powered,"individual contact responds before latch")
	world.turn(17)
	check(world.powered and world.lamps[0] and world.lamps[1] and not world.walls.has(world.gate),"diagonal touches both contacts and opens shutter")
	var section := world.slice()
	world.turn(45)
	check(not world.lamps[1] and world.powered and section!=world.slice(),"actual rotated section changes and shutter latches")
	move(Vector3.BACK,2)
	move(Vector3.RIGHT,8)
	check(world.complete,"walk through open shutter")
	level.open_menu()
	level.restart()
	world = level.world
	check(not world.powered and not world.docked and world.box.scale==1 and world.walls.has(world.gate),"restart restores gate and original conductor")
	# A straight approach on the wrong W slice and an unscaled cube in the correct
	# aperture both fail, even if the movement request spans the partition.
	move(Vector3.RIGHT,12)
	check(world.player.x<0,"glass and released conductor block straight approach")
	world.player = Vector4(-3.4,0,0,3)
	world.box.position = Vector4(-1.7,0,0,3)
	press(KEY_T)
	move(Vector3.RIGHT,5)
	check(world.box.position.x<0 and world.player.x<0,"full tesseract cannot pass aperture")
	level.queue_free()
	await process_frame
	print("Missing Span failures: ",failures)
	quit(int(failures>0))

func capture(label: String) -> void:
	if not "--captures" in OS.get_cmdline_user_args(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/missing-span-"+label+".png")
