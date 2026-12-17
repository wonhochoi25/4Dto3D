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
		RenderingServer.force_draw(); root.get_texture().get_image().save_png("/tmp/teammate-"+name+".png")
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
			press(KEY_P); check(game.menu.visible and game.paused,"P opens the full tutorial menu")
			press(KEY_P); check(not game.menu.visible and not game.paused,"P returns to play")
		check(game.header.text.contains(game.world.title),"Header identifies teammate level")
		check(game.view.labels[0].text==game.world.display.texts[0],"In-world signage uses correct level landmarks")
		await capture(id+"-entrance")
		if id=="pip":
			press(KEY_Q); press(KEY_TAB)
			game.view.preview_progress=1.0; game.view.sync(game.world)
			check(game.view.courier_preview_key.visible and not game.view.cargo.visible,"Q projects the cube even when its W coordinate misses the current slice")
			check(game.view.preview_target_mode==2,"Q still previews an unrelated frame")
			press(KEY_ENTER)
			check(not game.world.transitioning and game.view.preview_enabled and game.view.preview_target_mode==2 and game.pip_toast_text.contains("XZW (2) to follow W"),"Enter rejects the unrelated preview with feedback")
			press(KEY_Q)
			game.world.player=Vector4(-5.0,0,0.85,5.09); game.world.revision+=1; game.view.sync(game.world); game.update_ui()
			check(not game.view.doorway_tag.visible and not game.view.doorway_echo.visible and game.pip_label.text.contains("doorway is open"),"Visible doorway has no hidden-door cue")
			game.world.player.w=0.0; game.world.revision+=1; game.view.sync(game.world)
			press(KEY_Q)
			check(game.view.preview_target_mode==1 and game.preview_label.text.contains("Enter · enter selected axes"),"Q names Enter's current-axis action")
			press(KEY_ENTER)
			check(game.world.transitioning and not game.view.preview_enabled,"A successful Enter switch closes Q")
			game.world.cancel_transition(); game.world.frame.mode=0; game.world.player=Vector4(-12,0,0.85,0); game.world.revision+=1; game.view.sync(game.world)
		var before:Dictionary=game.world.snapshot()
		press(KEY_F4); check(game.world.snapshot()==before,"Presenter preset cannot replace teammate world")
		press(KEY_H); check(game.help_depth==(2 if id=="pip" else 1),"H expands current guidance")
		if id=="pip":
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
		if id=="pip":
			game.world.small_slot_cleared=true; game.world.player=Vector4(12.0,0,0.852,6.0); game.world._update_progress(); game.update_ui()
			check(game.world.cell==2 and game.pip_label.text.contains("Press 2 for XZW") and game.pip_toast_text.contains("Press 2 for XZW"),"Transfer room gives explicit axis guidance in Pip and progress toast")
		game.world.player=Vector4(10.0,0,0.852,10.1) if id=="pip" else Vector4(6.2,0,0.852,3)
		if id=="pip": game.world.frame.mode=1
		game.world.box.position=Vector4(10.5,0,0.62,10.1) if id=="pip" else game.world.cradle_position
		game.world.box.scale=0.6 if id=="pip" else 1.0
		game.world.docked=true; game.world.cell=3; game.world.small_slot_cleared=true; game.world.revision+=1; game.view.pitch=-0.12
		game.update_ui(); game.view.sync(game.world)
		if id=="pip":
			game.world.docked=false; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			check(game.world.courier_started and game.word_projection.visible and game.word_projection.loaded,"Set down cube starts a visible geometric HI projection")
			var first_points:Array[Vector2]=game.word_projection.projected_points()
			game.world.courier_time=2.5; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			check(game.world.box.position.y>1.0 and not game.view.cargo.visible,"Moving cube leaves ordinary slice")
			press(KEY_Q); game.view.preview_progress=1.0; game.view.sync(game.world)
			check(game.view.courier_projection.visible and game.view.courier_preview_key.visible and game.view.courier_path.visible,"Q reveals full moving cube, path and receiver")
			game.world.courier_time=5.0; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			var last_points:Array[Vector2]=game.word_projection.projected_points()
			check(first_points.size()>0 and last_points.size()==first_points.size() and first_points[0].distance_to(last_points[0])>0.1,"HI → 4D projection geometry changes with cube motion")
			var center:Vector3=game.view.FrameTween.project(game.world.box.position-game.world.player,game.view._preview_basis(game.world).rows)
			var offset:Vector3=center-game.view.camera.position
			game.view.yaw=atan2(-offset.x,-offset.z)
			game.view.pitch=atan2(offset.y,Vector2(offset.x,offset.z).length())
			game.view.sync(game.world)
			check(game.view.phase_pulse_hit(game.world) and game.world.phase_pulse(game.view.phase_pulse_hit(game.world)),"Aimed Q click at receiver catches cube")
			game.world.pulse_time=1.2; game.world._update_progress(); game.update_ui(); game.view.sync(game.world)
			check(game.world.circuit_on,"Pulse powers exit after cube returns")
			press(KEY_Q)
		else:
			check(game.view.contact_labels[0].visible and game.view.contact_labels[1].visible,"Final contacts show both probes")
			check(game.crown_diagram.visible,"Contact diagram available for the two-contact finale")
		await capture(id+"-contacts")
		if id!="pip": game.world.turn(45); game.update_ui(); game.view.sync(game.world)
		check(game.world.circuit_on,"Final mechanism powers the exit")
		if id=="pip":
			game.world.won=true; game.update_ui()
			check(game.next_level_button.visible,"Next level appears after tutorial completion")
		await capture(id+"-powered")
		game.queue_free(); await process_frame
	print("Teammate presentation: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
