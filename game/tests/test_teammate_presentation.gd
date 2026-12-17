extends SceneTree
const Catalog=preload("res://game/levels/catalog.gd")
const Options=preload("res://game/frontend/run_options.gd")
var failures:=0
var checks:=0
var game
func _initialize()->void:
	root.mode=Window.MODE_WINDOWED; root.size=Vector2i(1440,900); run.call_deferred()
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func capture(name:String)->void:
	await process_frame; await process_frame
	if DisplayServer.get_name()!="headless":
		RenderingServer.force_draw(); root.get_texture().get_image().save_png("res://.godot/teammate-"+name+".png")
func press(key:int)->void:
	var event:=InputEventKey.new(); event.physical_keycode=key; event.pressed=true
	game._unhandled_input(event); game.update_ui()
func run()->void:
	var menu=load("res://game/main.tscn").instantiate(); root.add_child(menu); await process_frame
	check(menu.find_children("*","Button",true,false).size()==6,"Tutorial and projected relay have independent continue buttons")
	await capture("main-menu"); menu.queue_free(); await process_frame
	for id in ["pip","missing_span"]:
		Options.mode="guided"; Options.continue_saved=false
		game=load(Catalog.SCENES[id]).instantiate(); root.add_child(game); await process_frame; game.set_physics_process(false)
		check(game.world.experience_id==id and game.save_path==Catalog.save_path(id),"Scene selects correct route and save")
		check(game.paused and not game.preset_panel.visible,"No Relay-only presets leak into teammate scenes")
		if id=="pip":
			check(game.intro_active and game.intro_panel.visible and not game.menu.visible,"Fresh tutorial opens with the small intro card")
			check(not game.next_level_button.visible,"Next level stays hidden until completion")
			check(game.view.doorway_pulse.visible,"Starting rail pulse guides the player toward Pip")
		await capture(id+"-menu")
		game.resume(); game.update_ui(); game.view.sync(game.world)
		if id=="pip":
			check(not game.intro_active and not game.intro_panel.visible,"Begin dismisses the intro card")
			check(game.pip_axes.text.contains("Hidden") and game.pip_axes.text.contains("W") and game.pip_label.text.contains("height"),"Opening introduces familiar coordinates and marks hidden W")
			check(game.pip_compass.visible and game.pip_axes.text.contains("3 XYW") and game.pip_axes.text.contains("4 YZW"),"Compass and all four frame choices are available during play")
			var before_gravity:Dictionary=game.world.snapshot()
			game.world.player=Vector4(2.3,-3.5,0.852,6.0); game.world.cell=1
			press(KEY_3); game.world.advance_transition(0.4); game.view.sync(game.world); game.update_ui()
			check(game.world.transitioning and game.pip_axes.text.contains("↓ −Z") and game.pip_axes.text.contains("↓ −X"),"Gravity transition displays the outgoing and incoming down directions")
			await capture("pip-gravity-transition")
			game.world.advance_transition(2.0); game.update_ui()
			check(game.world.frame.gravity==0 and game.pip_axes.text.contains("↓ −X"),"Wall gravity remains indicated after the transition")
			game.world.restore(before_gravity); game.view.sync(game.world); game.update_ui()
			game.open_pip_rotation()
			var practice=game.pip_rotation
			check(practice.visible and practice.practice_stage==0 and practice.practice_next.disabled,"Rotation workshop starts with the square and a real contact")
			practice.angle_slider.value=45
			check(not practice.practice_next.disabled and practice.practice_world.circuit_on,"Turning the square reaches the contact at fixed scale")
			await capture("pip-rotation-square")
			practice.practice_next.pressed.emit(); practice.angle_slider.value=30
			check(practice.practice_stage==1 and practice.practice_angles[0]==30 and practice.practice_angles[2]==0 and practice.practice_instruction.text.contains("shadow"),"XY exercise isolates a visible plane and explains projection")
			await capture("pip-rotation-xy")
			practice.practice_next.pressed.emit(); practice.angle_slider.value=35
			check(practice.practice_stage==2 and practice.practice_angles[0]==0 and practice.practice_angles[2]==35 and practice.practice_plane.visible and practice.practice_plane.angle==35,"XW exercise uses a live plane cross-section alongside the 3D views")
			await capture("pip-rotation-xw")
			practice.practice_next.pressed.emit(); practice.angle_slider.value=25
			check(practice.practice_stage==3 and practice.practice_angles[0]==25 and practice.practice_angles[2]==35 and practice.practice_picker.item_count==6 and practice.practice_next.disabled and practice.info.text.contains("XY 25° → XW 35°"),"Independent planes compose in fixed order and ask the player to compare")
			practice.practice_compare.pressed.emit()
			check(practice.practice_compare_first and practice.practice_angles[0]==25 and practice.practice_angles[2]==35 and not practice.practice_next.disabled,"Comparing XW alone leaves composed angles intact and unlocks the next exercise")
			practice.practice_compare.pressed.emit()
			practice.angle_slider.value=30
			check(practice.practice_next.disabled and not practice.practice_compare_first,"Changing an angle asks for a fresh comparison of the new orientation")
			practice.practice_compare.pressed.emit(); practice.practice_compare.pressed.emit()
			await capture("pip-rotation-combined")
			practice.practice_next.pressed.emit()
			for i in range(9): practice.practice_right.pressed.emit()
			check(practice.practice_stage==4 and practice.practice_world.circuit_on and practice.practice_world.box.scale==1.0 and practice.practice_contact.visible and practice.practice_axis_labels[1].text=="W","Mounted XZW view uses the real XW contact rule and labels W")
			await capture("pip-rotation-contact")
			practice.practice_next.pressed.emit()
			check(not practice.visible and game.world.pip_rotation_done and not game.paused,"Finishing workshop resumes the main route")
			check(not game.pip_label.text.contains("Movement hint"),"Primary guidance leaves movement to the player")
			press(KEY_H); check(game.pip_label.text.contains("Movement hint"),"H exposes the camera-relative movement key")
			press(KEY_H); press(KEY_H)
			var entrance:Dictionary=game.world.snapshot()
			game.offer_pip_slice()
			check(not game.pip_slice_exercise.visible,"Slice experiment waits for the marker")
			game.world.player.x=-5.4
			var marker_state:Dictionary=game.world.snapshot()
			game.offer_pip_slice()
			check(game.pip_slice_exercise.visible and not game.pip_panel.visible and not game.cross.visible,"Reaching Pip opens the experiment and suspends gameplay HUD")
			if DisplayServer.get_name()!="headless": check(Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Experiment releases the first-person mouse for slider input")
			check(game.pip_slice_exercise.continue_button.disabled and not game.view.slice_demo.visible,"A fresh experiment starts outside the sheet and the physical hologram is hidden in XYZ at W0")
			game.pip_slice_exercise.slider.value=0.0
			check(is_equal_approx(game.pip_slice_exercise.diagram.section_radius,1.0) and game.pip_slice_exercise.saw_intersection,"Sphere center produces its widest circle")
			await capture("pip-slice-experiment")
			game.pip_slice_exercise.slider.value=1.25
			check(game.pip_slice_exercise.saw_exit and game.pip_slice_exercise.diagram.section_radius==0.0 and game.pip_slice_exercise.observation.text.contains("fourth direction, W") and not game.pip_slice_exercise.continue_button.disabled,"Leaving sheet connects the hidden third direction to W")
			press(KEY_2)
			check(game.world.snapshot()==marker_state,"Experiment controls do not change physical frame or geometry")
			game.pip_slice_exercise.continue_button.pressed.emit()
			check(not game.pip_slice_exercise.visible and not game.paused and game.pip_label.text.contains("Press 2"),"Completing experiment resumes with first frame lesson")
			if DisplayServer.get_name()!="headless": check(Input.mouse_mode==Input.MOUSE_MODE_CAPTURED,"Leaving the experiment recaptures the first-person mouse")
			game.offer_pip_slice()
			check(not game.pip_slice_exercise.visible,"Experiment opens automatically only once")
			game.open_pip_slice(); check(game.pip_slice_exercise.visible and not game.pip_slice_exercise.saw_exit,"Experiment can be replayed from a fresh slider state")
			press(KEY_ESCAPE)
			check(not game.pip_slice_exercise.visible and game.world.snapshot()==marker_state,"Escape returns to the unchanged route")
			game.world.player.w=2.0
			game.world.shifts=2
			game.view.sync(game.world); game.update_ui()
			check(game.view.slice_demo.visible and game.view.slice_demo_tag.visible and game.pip_label.text.contains("Echo"),"Hologram intersects XYZ at W2 and prompts the hidden-door lesson")
			check(game.world.pip_focus_target().look and game.world.pip_focus_target().point==game.world.display.slice_demo,"At W2 the compass points toward the actual hologram rather than assuming camera orientation")
			await capture("pip-demonstration")
			game.world.restore(entrance); game.view.sync(game.world); game.update_ui()
			press(KEY_P); check(game.menu.visible and game.paused,"P opens the full tutorial menu")
			press(KEY_P); check(not game.menu.visible and not game.paused,"P returns to play")
		check(game.header.text.contains(game.world.title),"Header identifies teammate level")
		check(game.view.labels[0].text==game.world.display.texts[0],"In-world signage uses correct level landmarks")
		await capture(id+"-entrance")
		if id=="pip":
			press(KEY_Q); press(KEY_TAB)
			game.view.preview_progress=1.0; game.view.sync(game.world)
			check(not game.view.courier_preview_key.visible and not game.view.cargo.visible,"Doorway Echo excludes the unrelated key")
			check(game.view.preview_target_mode==2,"Q still previews an unrelated frame")
			press(KEY_ENTER)
			check(not game.world.transitioning and game.view.preview_enabled and game.view.preview_target_mode==2 and game.pip_toast_text.contains("gravity marker"),"Enter rejects the unrelated preview and explains the later practice area")
			press(KEY_Q)
			game.world.player=Vector4(-5.0,0,0.85,5.09); game.world.revision+=1; game.view.sync(game.world); game.update_ui()
			check(not game.view.doorway_tag.visible and not game.view.doorway_echo.visible and game.pip_label.text.contains("doorway is open"),"Visible doorway has no hidden-door cue")
			game.world.player.w=0.0; game.world.revision+=1; game.view.sync(game.world)
			press(KEY_Q)
			check(game.view.preview_target_mode==1 and game.preview_label.text.contains("Enter · enter selected axes"),"Q names Enter's current-axis action")
			check(game.view.preview_progress==1.0 and game.pip_label.text.contains("W = 6") and game.pip_label.text.contains("preview percentage"),"Opening Q explains mouse look, preview angle and next action")
			check(game.preview_label.text.contains("XYZ → XZW") and game.preview_label.text.contains("100%"),"Echo distinguishes the live and preview frames and indicates its angle")
			press(KEY_H); check(game.pip_label.text.contains("walking directions stay fixed"),"Echo H1 explains the live frame")
			press(KEY_H); check(game.pip_label.text.contains("Tab selects XZW"),"Echo H2 explains the preview controls")
			press(KEY_H); check(game.help_depth==0 and game.pip_label.text.contains("H · hint"),"Echo hint cycle closes normally")
			if DisplayServer.get_name()!="headless":
				var original_yaw:float=game.view.yaw
				var original_pitch:float=game.view.pitch
				var original_player:Vector4=game.world.player
				var motion:=InputEventMouseMotion.new(); motion.relative=Vector2(60,30)
				game._unhandled_input(motion); game.view.sync(game.world); game.update_ui()
				var angle:float=game.view.preview_progress
				check(game.view.yaw!=original_yaw and game.view.pitch!=original_pitch and angle>0.0 and angle<1.0,"Horizontal and vertical mouse look work while Echo turns the ghost")
				await process_frame; game.view.sync(game.world)
				check(game.view.preview_progress==angle and game.world.player==original_player and game.world.frame.mode==0,"Echo angle stays selected without moving or switching the player")
				var inspected_yaw:float=game.view.yaw
				press(KEY_Q)
				check(not game.view.preview_enabled and game.view.yaw==inspected_yaw and game.world.player==original_player and game.world.frame.mode==0,"Closing Echo preserves the chosen camera orientation and live frame")
				game.view.yaw=original_yaw; game.view.pitch=original_pitch
				press(KEY_Q)
			press(KEY_ENTER)
			check(game.world.transitioning and not game.view.preview_enabled,"A successful Enter switch closes Q")
			game.world.cancel_transition(); game.world.frame.mode=0; game.world.player=Vector4(-12,0,0.85,0); game.world.revision+=1; game.view.sync(game.world)
		var before:Dictionary=game.world.snapshot()
		press(KEY_F4); check(game.world.snapshot()==before,"Presenter preset cannot replace teammate world")
		press(KEY_H); check(game.help_depth==1,"H expands current guidance")
		if id=="pip":
			press(KEY_H); check(game.help_depth==2 and game.pip_label.text.contains("WASD"),"Second H requests exact controls")
			game.review_card(1); game.update_ui()
			check(game.pip_archive_label.text==game.world.lesson_cards()[game.reviewed_card] and game.world.snapshot()==before,"Pip field notes can be reviewed without lesson action locks")
			await capture("pip-cards"); game.reviewed_card=-1
		press(KEY_F); check(game.view.survey,"Inspection shares same paused orbit controller")
		press(KEY_X); check(not game.view.xray,"Inspection X-ray control preserved")
		press(KEY_2); game.world.advance_transition(0.45); game.view.sync(game.world)
		check(game.world.transitioning and game.world.player==before.player,"Shared interpolated slice runs in teammate level")
		await capture(id+"-transition")
		game.world.cancel_transition(); game.world.frame.mode=0
		game.view.survey=false; game.view.xray=true
		game.world.player=Vector4(10.5,0,0.852,10.1) if id=="pip" else Vector4(6.2,0,0.852,3)
		if id=="pip": game.world.frame.mode=1
		game.world.box.position=game.world.cradle_position; game.world.box.scale=0.6 if id=="pip" else 1.0
		game.world.docked=true; game.world.cell=3; game.world.small_slot_cleared=true; game.world.revision+=1; game.view.pitch=-0.12
		game.update_ui(); game.view.sync(game.world)
		if id=="pip":
			check(not game.world.courier_started and game.world.pip_at_courier_plate(),"Courier remains waiting until the player chooses to start")
			press(KEY_ENTER); check(game.world.courier_started,"Enter starts the courier through ordinary game input")
			game.world.courier_time=2.5; game.update_ui(); game.view.sync(game.world)
			check(not game.view.courier_slice.visible and not game.view.courier_projection.visible and game.view.courier_sign_board.visible,"Normal slice hides the courier while the room sign remains")
			check(game.pip_courier_map.visible and game.pip_courier_map.world==game.world,"Courier map tracks the physical world while the object is hidden")
			await capture("pip-courier-map")
			press(KEY_Q); game.view.preview_progress=1.0; game.view.sync(game.world)
			check(game.view.preview_target_mode==0 and game.view.courier_projection.visible and game.view.courier_preview_key.visible and game.view.courier_preview_pads[0].visible and game.view.courier_preview_pads[1].visible,"Q reveals the courier route, carried cube and both pads in XYZ")
			check(game.world.pip_courier_examined and game.pip_label.text.contains("gold ghost") and not game.view.courier_sign_board.visible,"Courier Echo explains the gold projection and hides overlapping room sign")
			press(KEY_Q)
			check(not game.crown_diagram.visible,"Courier lesson does not show the contact wheel")
			game.world.courier_time=5.5; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			check(game.view.courier_slice.visible and game.world.handoff_started and not game.world.circuit_on,"Courier reappears and starts lifting the cube")
			game.world.courier_time=7.5; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			check(not game.view.courier_slice.visible and game.world.circuit_on and not game.view.cargo.visible,"Courier and cube leave the ordinary slice together")
			press(KEY_Q); game.view.preview_progress=1.0; game.view.sync(game.world)
			check(game.view.courier_preview_key.visible and game.view.courier_projection.visible,"Q keeps the cube and courier visible after both leave the current slice")
			press(KEY_Q)
		else:
			check(game.view.contact_labels[0].visible and game.view.contact_labels[1].visible,"Final contacts show both probes")
			check(game.crown_diagram.visible,"Contact diagram available for the two-contact finale")
		await capture(id+"-contacts")
		if id!="pip": game.world.turn(45); game.update_ui(); game.view.sync(game.world)
		check(game.world.circuit_on,"Final mechanism powers the exit")
		if id=="pip":
			game.world.won=true; game.update_ui()
			check(game.next_level_button.visible and game.pip_complete.visible,"Completion card offers the next level, replay and review")
		await capture(id+"-powered")
		game.queue_free(); await process_frame
	print("Teammate presentation: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
