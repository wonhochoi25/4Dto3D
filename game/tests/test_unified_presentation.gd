extends SceneTree
const Game=preload("res://game/levels/relay/relay.tscn")
var failures:=0
var checks:=0
var game
var measurements:Array[float]=[]
func _initialize()->void:
	root.mode=Window.MODE_WINDOWED; root.size=Vector2i(1440,900); run.call_deferred()
func check(ok:bool,text:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(text)
func capture(name:String)->void:
	game.view.sync(game.world); game.update_ui()
	await process_frame; await process_frame
	if DisplayServer.get_name()!="headless":
		RenderingServer.force_draw()
		var img:=root.get_texture().get_image(); img.resize(1440,810); img.save_png("res://.godot/showcase-"+name+".png")
func key(code:int)->void:
	var e:=InputEventKey.new(); e.physical_keycode=code; e.pressed=true; game._unhandled_input(e)
func run()->void:
	preload("res://game/frontend/run_options.gd").mode="presentation"
	game=Game.instantiate(); root.add_child(game); await process_frame
	root.mode=Window.MODE_WINDOWED; root.size=Vector2i(1440,900)
	game.set_physics_process(false)
	check(game.paused and game.menu.visible,"Presentation menu ready")
	await capture("menu")
	key(KEY_ENTER); game.update_ui(); check(not game.paused,"Enter resumes")
	check(game.view.local_lights.size()==4 and game.view.surface_materials.size()>0,"Exhibit lights and textured surface palette ready")
	check(game.view.conductor_material.shader.resource_path.ends_with("rendering/materials/key.gdshader"),"Showcase copper finish assigned")
	await capture("entrance")
	key(KEY_M); key(KEY_F); game.update_ui()
	check(game.view.survey and game.math_visible,"Inspection and math controls")
	var p:Vector4=game.world.player; var box:Vector4=game.world.box.position
	key(KEY_2)
	for i in range(19):
		game.world.advance_transition(0.025); game.view.sync(game.world)
		measurements.append(float(game.view.last_cost_usec)/1000.0)
	check(game.world.player==p and game.world.box.position==box,"Animated slice leaves physics frozen")
	await capture("transition")
	while game.world.transitioning: game.world.advance_transition(0.025)
	check(game.world.frame.mode==1,"Visual transition commits frame")
	key(KEY_V); game.update_ui(); await capture("specimen")
	check(game.specimen.visible and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"Specimen opens with cursor")
	game.specimen.offset_slider.value=1.8; game.specimen.angle_slider.value=0
	check(not game.specimen.slice_hull.visible and game.specimen.project_hull.visible,"Slice can vanish while projection persists")
	for plane in range(6):
		game.specimen.plane_index=plane; game.specimen.offset=0; game.specimen.refresh()
		check(game.specimen.project_hull.visible,"Each of six rotation planes renders")
	game.specimen.plane_index=2; game.specimen.offset=0; game.specimen.angle=25; game.specimen.refresh()
	game.specimen.matrix_visible=true; game.specimen.refresh()
	check(game.specimen.matrix_label.visible and game.specimen.matrix_label.text.contains("column vectors") and game.specimen.matrix_label.text.contains("0.00") and not game.specimen.matrix_label.text.contains("%.2f"),"Live affine matrix exhibit")
	await capture("specimen-matrix")
	game.specimen.matrix_visible=false; game.specimen.refresh()
	key(KEY_V)
	for i in range(4):
		key(KEY_F1+i); game.update_ui(); check(game.world.preset_used and game.world.cell==i,"Presenter preset restores station")
		await capture("station%d" % (i+1))
	key(KEY_C); check(game.material_target==0,"Material control changes target")
	game.view.material_blend=0; await capture("abandoned")
	game.view.material_blend=1
	game.world.bookmark(2); game.world.player=Vector4(27.3,4,1.5,3); game.world.request_frame(2)
	while game.world.transitioning: game.world.advance_transition(0.05)
	for i in range(90): game.world.step(Vector3.ZERO,false,1.0/60.0,Vector3.RIGHT)
	await capture("gravity")
	game.world.bookmark(3); game.world.player.x=36.4; game.world.box.position=game.world.cradle_position; game.world.box.scale=1; game.world.docked=true; game.view.pitch=-0.1
	await capture("contact-targets")
	check(game.view.contact_labels[0].visible and game.view.contact_labels[1].visible,"Both contact hints visible when docking")
	check(game.view.contact_labels[0].text.contains("outside slice") and game.view.contact_labels[0].text.contains("off"),"XYZ explains projected inactive contact")
	game.world.turn(45)
	await capture("crown")
	check(game.world.circuit_on,"Finale rendered from physical contact state")
	check(game.view.contact_labels[0].text.contains("ON") and game.view.contact_labels[1].text.contains("ON"),"Contact hints track real activation")
	key(KEY_O); check(game.world.transition_duration==2.6,"Slow presentation animation")
	key(KEY_O); check(game.world.transition_duration==0,"Instant fallback")
	var state:Dictionary=game.world.snapshot()
	game.paused=false; game.view.survey=true; game.set_physics_process(true)
	for i in range(5): await physics_frame
	check(game.world.player==state.player and game.world.box.position==state.key,"Inspection freezes player and cargo")
	game.set_physics_process(false)
	game.world=preload("res://game/levels/relay/world.gd").new(); game.view.survey=true; game.view.orbit_yaw=-0.8; game.view.orbit_pitch=0.5
	game.view.sync(game.world); game.update_ui()
	check(game.view.fixture_emitters[0].visible,"4D emitter geometry visible in XYZ")
	await capture("lights-xyz")
	game.world.request_frame(2)
	while game.world.transitioning: game.world.advance_transition(0.05)
	game.view.sync(game.world); game.update_ui()
	check(game.view.fixture_emitters[0].visible and game.view.fixture_emitters[0].hull.get("dimension",0)==3,"Same fixture has full XYW cross-section at player height")
	await capture("lights-xyw")
	key(KEY_F8); game.update_ui(); check(not game.header.visible,"Clean audience view")
	print("Showcase presentation: ",checks," checks / ",failures," failures")
	if not measurements.is_empty():
		measurements.sort(); print("Transition CPU view rebuild median ms: ",measurements[measurements.size()/2]," / max ",measurements[-1]," (not total GPU frame time)")
	game.queue_free(); await process_frame
	quit(1 if failures else 0)
