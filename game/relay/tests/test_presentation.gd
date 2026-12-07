extends SceneTree
const Guidance=preload("res://game/relay/guidance.gd")
const Game=preload("res://game/relay/folded_relay.tscn")
var failures:=0
func _initialize()->void:
	root.mode=Window.MODE_WINDOWED; root.size=Vector2i(1440,900); run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok: failures+=1; push_error(label)
func capture(name:String)->void:
	await process_frame; await process_frame
	if DisplayServer.get_name()!="headless":
		RenderingServer.force_draw()
		var img:=root.get_texture().get_image(); img.resize(1440,810); img.save_png("/tmp/folded-relay-"+name+".png")
func run()->void:
	var g:=Game.instantiate(); root.add_child(g); await process_frame
	check(g.paused and g.panel.visible,"Start menu")
	await capture("menu")
	g.resume(); await process_frame
	g.set_physics_process(false); g.update_ui(); g.view.sync(g.world)
	await capture("entrance")
	g.toggle_survey(); g.update_ui(); g.view.sync(g.world)
	var before:Vector4=g.world.player; var key_before:Vector4=g.world.box.position
	g.set_physics_process(true)
	for i in range(8): await physics_frame
	check(g.world.player==before and g.world.box.position==key_before,"Inspection freezes body and conductor")
	check(g.view.camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"Orbit inspection camera")
	await capture("survey")
	g.set_physics_process(false)
	# Rendering fixtures only. test_playthrough traverses the whole route physically.
	g.world.player=Vector4(189,4,4.452,4); g.world.cell=10; g.world.section=3
	g.world.frame.mode=1; g.world.frame.gravity=2; g.world.box.position=g.world.CRADLE
	g.world.box.scale=1; g.world.docked=true; g.world.angle=45; g.world.lamps=[true,true]; g.world.circuit_on=true; g.world.revision+=1
	g.view.survey=false; g.view.pitch=-0.1; g.view.sync(g.world); g.update_ui()
	await capture("crown")
	check(g.diagram.visible,"Mechanism diagram visible")
	g.view.survey=true; g.view.sync(g.world); g.update_ui(); await capture("crown-survey")
	for mode in range(4):
		g.world.frame.mode=mode; g.world.frame.gravity=g.world.Frame.priority_axis(mode)
		g.view.sync(g.world); check(g.view.camera.position.is_finite(),"All frame render bases finite")
	g.world=preload("res://game/relay/relay_world.gd").new()
	g.world.player=Vector4(54.8,4,4.452,4); g.world.cell=3; g.world.section=1
	g.view.survey=false; g.hint=2; g.update_ui(); g.view.sync(g.world)
	check(g.help.text.contains("0.55–0.65") and g.help.text.contains("G commits"),"Shrink instructions show target and commit action")
	await capture("key-instructions")
	g.world.box.scale=0.6; g.update_ui()
	check(Guidance.objective(g.world).contains("Carry the small key"),"Objective follows accepted key size")
	g.world.cell=6; g.update_ui()
	check(g.help.text.contains("distant wall") and g.help.text.contains("0.95–1.05"),"Enlargement guidance follows puzzle state")
	g.world.box.scale=1; g.world.cell=7; g.update_ui()
	check(g.help.text.contains("T picks it up again"),"Plate explains key retrieval")
	g.world.plate_on=true; g.world.docked=true; g.world.box.scale=0.6; g.update_ui()
	check(g.help.text.contains("too small") and g.help.text.contains("Press U"),"Wrong-size dock explains recovery")
	g.world=preload("res://game/relay/relay_world.gd").new()
	g.world.player=Vector4(105,0,0.852,-1); g.world.cell=5; g.world.box.position=Vector4(106.6,0,1.492,-1)
	g.world.box.scale=1; g.world.grip.held=g.world.box; g.world.grip.hold=g.world.Grip.Hold.CARRY
	g.world.grip.body_center=g.world.player; g.view.survey=false; g.hint=0
	g.view.sync(g.world); g.update_ui()
	check(g.clearance_label.text.begins_with("KEY FITS"),"Reported W minus one pose fits widened doorway")
	await capture("clearance")
	g.world.box.position.w=-1.8; g.update_ui()
	check(g.clearance_label.text.contains("W (hidden)") and g.clearance_label.text.contains("+W"),"Hidden-axis obstruction explains correction")
	await capture("hidden-obstruction")
	g.queue_free(); await process_frame
	print("Relay presentation: ",failures," failures")
	quit(1 if failures else 0)
