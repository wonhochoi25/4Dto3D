extends SceneTree
const World=preload("res://game/levels/projected_relay/world.gd")

func _initialize()->void:
	call_deferred("run")

func check(ok:bool,description:String)->void:
	if not ok:
		push_error("FAIL: "+description)
		quit(1)

func run()->void:
	var w:=World.new()
	var box_start:Vector4=w.box.position
	for i in range(20): w.step(Vector3(0,0,-1),false,0.016,Vector3.FORWARD)
	check(w.box.position.is_equal_approx(box_start),"first-room box is fixed in 4D while the player walks")
	w=World.new()
	check(not w.projection_latched,"first partition starts closed")
	check(not w.Routes.continuous(0) and w.Routes.continuous(1) and not w.Routes.continuous(2),"only route B is connected in 4D")
	w.select_route(0)
	check(not w.projection_latched and w.selected_route==0,"projected near miss cannot open gate")
	w.select_route(1)
	check(w.projection_latched and w.selected_route==1,"choosing continuous 4D route opens gate")
	check(w.physical_walls().all(func(wall): return wall.role!="projection_gate"),"projection gate opens")
	w.player=Vector4(31,0,0.852,3)
	for i in range(205): w.step(Vector3.ZERO,false,0.016,Vector3.RIGHT)
	check(w.courier_started,"conductor transfers continuously into W chamber")
	w.courier_clock=2.5
	w.box.position=w.courier_position_at(2.5)
	w.phase_pulse(false)
	check(not w.w_locked,"missed W phase pulse does nothing")
	w.phase_pulse(true)
	check(w.w_locked and w.relay_transfer_active,"Q pulse at W 3 locks hidden phase")
	check(w.physical_walls().all(func(wall): return wall.role!="phase_gate"),"W phase gate opens")
	w.player=Vector4(41,0,0.852,3)
	for i in range(205): w.step(Vector3.ZERO,false,0.016,Vector3.RIGHT)
	check(w.courier_final,"conductor reaches separate receiver chamber")
	w.courier_clock=5.0
	w.box.position=w.courier_position_at(5.0)
	w.angle=45
	check(w.pulse_ready(),"4D copper trace reaches moving receiver")
	w.phase_pulse(false)
	check(not w.circuit_on,"missed aim cannot solve")
	w.phase_pulse(true)
	check(w.circuit_on,"aimed pulse at projected alignment powers exit")
	var state:=w.snapshot()
	var fresh:=World.new()
	fresh.restore(state)
	check(fresh.circuit_on and fresh.projection_latched and fresh.w_locked and fresh.courier_final,"new route saves all puzzle states")
	var scene:Node3D=load("res://game/levels/projected_relay/projected_relay.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	check(scene.get("world").experience_id=="projected_relay","main showcase scene loads")
	check(scene.get("circuit_projection")!=null,"projected copper diagram is available")
	var game_world:RefCounted=scene.get("world")
	var game_view:Node3D=scene.get("view")
	game_view.set("preview_enabled",true)
	game_view.call("begin_frame_preview",game_world,1)
	game_view.set("preview_progress",1.0)
	game_view.call("sync",game_world)
	check(game_view.get("route_copper")[1].visible,"Q shows the complete route")
	check(game_view.get("route_oxide")[0].visible,"Q exposes the false route's W gap")
	check(game_view.get("first_room_box_link").visible,"Q links the box ghost to its fixed source position")
	var old_depth:String=game_view.get("first_room_box_label").text
	var old_ghost:PackedVector3Array=game_view.get("courier_preview_key").last_points.duplicate()
	var old_source:PackedVector3Array=game_view.get("cargo").last_points.duplicate()
	game_world.player.y+=1.0
	game_view.call("sync",game_world)
	check(game_view.get("courier_preview_key").last_points==old_ghost,"XZW correctly hides Y displacement in the ghost")
	check(game_view.get("cargo").last_points!=old_source,"the fixed box shifts relative to the walking player in XYZ")
	check(game_view.get("first_room_box_label").text!=old_depth,"hidden Y movement changes the box's depth cue")
	game_world.player.y-=1.0
	game_view.call("sync",game_world)
	check(game_view.get("route_targets")[1].visible and game_view.get("route_pulses")[1].visible,"Q provides a visible target and moving signal")
	game_view.set("yaw",-PI/2)
	game_view.set("pitch",0.0)
	check(game_view.call("route_hit",game_world)==1,"forward aim selects the center route's glowing target")
	game_world.elapsed=0.0
	game_view.call("sync",game_world)
	var early_pulse:Vector3=game_view.get("route_pulses")[1].position
	game_world.elapsed=1.0
	game_view.call("sync",game_world)
	check(game_view.get("route_pulses")[1].position.distance_to(early_pulse)>0.1,"connected route visibly carries a moving pulse")
	var can_aim:=false
	for pitch_step in range(-8,9):
		game_view.set("pitch",float(pitch_step)*0.05)
		if game_view.call("route_hit",game_world)==1: can_aim=true
	check(can_aim,"the continuous route can be selected with first-person aim")
	game_view.set("pitch",0.0)
	scene.set("paused",false)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	scene.call("_unhandled_input",click)
	check(game_world.projection_latched and game_world.selected_route==1,"a normal Q left click on B opens the partition")
	game_world.courier_started=true
	game_world.w_locked=true
	game_world.courier_final=true
	game_world.courier_clock=5.0
	game_world.box.position=game_world.courier_position_at(5.0)
	game_world.angle=45
	game_view.call("sync",game_world)
	check(game_view.get("courier_path").visible,"Q shows the full moving path")
	check(game_view.get("courier_preview_key").visible,"Q shows the whole conductor")
	check(game_view.get("courier_word_mesh").visible,"HI to 4D sign follows conductor phase")
	var sign:Control=scene.get("word_projection")
	sign.call("set_phase",5.0)
	var glyph:Array[Vector2]=sign.call("projected_points")
	var d_top:=false; var d_bottom:=false
	for point in glyph:
		if point.distance_to(Vector2(0.55,-1))<0.001: d_top=true
		if point.distance_to(Vector2(0.55,1))<0.001: d_bottom=true
	check(d_top and d_bottom,"4D projection retains D's left stroke")
	scene.queue_free()
	print("PASS: projected relay")
	quit()
