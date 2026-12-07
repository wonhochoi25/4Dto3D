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
	check(menu.find_children("*","Button",true,false).size()==9,"Three routes with independent continue buttons")
	await capture("main-menu"); menu.queue_free(); await process_frame
	for id in ["pip","missing_span"]:
		Options.mode="guided"; Options.continue_saved=false
		game=load(Catalog.SCENES[id]).instantiate(); root.add_child(game); await process_frame; game.set_physics_process(false)
		check(game.world.experience_id==id and game.save_path==Catalog.save_path(id),"Scene selects correct route and save")
		check(game.paused and not game.preset_panel.visible,"No Relay-only presets leak into teammate scenes")
		await capture(id+"-menu")
		game.resume(); game.update_ui(); game.view.sync(game.world)
		check(game.header.text.contains(game.world.title),"Header identifies teammate level")
		check(game.view.labels[0].text==game.world.display.texts[0],"In-world signage uses correct level landmarks")
		await capture(id+"-entrance")
		var before:Dictionary=game.world.snapshot()
		press(KEY_F4); check(game.world.snapshot()==before,"Presenter preset cannot replace teammate world")
		press(KEY_H); check(game.help_depth==1,"Unified hint key")
		if id=="pip":
			game.review_card(1); game.update_ui()
			check(game.pip_label.text.contains("CARD") and game.world.snapshot()==before,"Pip cards can be reviewed without lesson action locks")
			await capture("pip-cards"); game.reviewed_card=-1
		press(KEY_F); check(game.view.survey,"Inspection shares same paused orbit controller")
		press(KEY_X); check(not game.view.xray,"Inspection X-ray control preserved")
		press(KEY_2); game.world.advance_transition(0.45); game.view.sync(game.world)
		check(game.world.transitioning and game.world.player==before.player,"Shared interpolated slice runs in teammate level")
		await capture(id+"-transition")
		game.world.cancel_transition(); game.world.frame.mode=0
		game.view.survey=false; game.view.xray=true
		game.world.player=Vector4(10.5,0,0.852,10.1) if id=="pip" else Vector4(6.2,0,0.852,3)
		game.world.box.position=game.world.cradle_position; game.world.box.scale=0.6 if id=="pip" else 1.0
		game.world.docked=true; game.world.cell=3; game.world.revision+=1; game.view.pitch=-0.12
		game.update_ui(); game.view.sync(game.world)
		check(game.view.contact_labels[0].visible and game.view.contact_labels[1].visible==(id!="pip"),"Contact callouts match one/two physical probes")
		check(game.crown_diagram.visible,"Contact diagram available in both teammate finales")
		await capture(id+"-contacts")
		game.world.turn(45); game.update_ui(); game.view.sync(game.world)
		check(game.world.circuit_on,"Renderer and mechanism agree on actual contact state")
		await capture(id+"-powered")
		game.queue_free(); await process_frame
	print("Teammate presentation: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
