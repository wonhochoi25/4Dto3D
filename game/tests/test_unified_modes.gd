extends SceneTree
const Game=preload("res://game/levels/relay/relay.tscn")
const World=preload("res://game/levels/relay/world.gd")
const Options=preload("res://game/frontend/run_options.gd")
const Save=preload("res://game/runtime/save_game.gd")
const Pip=preload("res://game/guidance/pip.gd")
var failures:=0
var checks:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,text:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(text)
func press(game:Node,key:int)->void:
	var e:=InputEventKey.new(); e.physical_keycode=key; e.pressed=true; game._unhandled_input(e); game.update_ui()
func run()->void:
	Options.mode="guided"; Options.continue_saved=false
	var game:=Game.instantiate(); root.add_child(game); await process_frame; game.set_physics_process(false); game.resume(); game.update_ui()
	check(not game.presentation_mode and game.guide_enabled and game.pip_panel.visible,"Guided mode starts with Pip")
	check(not game.preset_panel.visible,"Guided UI hides presenter presets")
	var before:Dictionary=game.world.snapshot()
	press(game,KEY_F4); check(game.world.snapshot()==before,"Presenter shortcuts cannot move a guided player")
	press(game,KEY_H); check(game.help_depth==1 and not game.pip_label.text.is_empty(),"H progresses physical-state guidance")
	game.switch_mode(); game.update_ui()
	check(game.presentation_mode and game.world.snapshot().player==before.player and game.world.box.position==before.key and not game.guide_enabled,"Switching mode preserves physical state")
	game.world.bookmark(2); game.world.box.scale=0.6
	check(Pip.text(game.world,2).contains("6.4"),"Unified guide explains the actual folded loop")
	game.world.bookmark(3); game.world.box.position=game.world.cradle_position; game.world.docked=true; game.world.player.x=36.4
	game.world.turn(45); check(not game.world.circuit_on,"Small key cannot power crown")
	game.world.unseat(); check(not game.world.docked,"Wrong-size key remains recoverable")
	game.world.box.scale=1; game.world.deliver(); game.world.turn(45)
	check(game.world.circuit_on,"Full-size rotated key powers physical contacts")
	game.world.remember(); var checkpoint:Dictionary=game.world.snapshot()
	game.world.player=Vector4.ZERO; game.world.box.scale=0.5; game.world.circuit_on=false; game.world.recover()
	check(game.world.player==checkpoint.player and game.world.box.scale==checkpoint.scale and game.world.circuit_on,"Single recovery schema restores mechanism and key")
	var path:=ProjectSettings.globalize_path("res://.godot/folded-relay-unified-save-test.cfg")
	check(Save.write(path,game.world,"presentation")==OK,"Versioned save writes")
	var state:=Save.read(path,World.new())
	check(not state.is_empty() and state.player==game.world.player and state.key==game.world.box.position,"Same save schema loads in either mode")
	var cfg:=ConfigFile.new(); cfg.load(path); cfg.set_value("relay","version",99); cfg.save(path)
	check(Save.read(path,World.new()).is_empty(),"Incompatible save version rejected")
	DirAccess.remove_absolute(path)
	game.queue_free(); await process_frame
	change_scene_to_file("res://game/main.tscn"); await scene_changed
	check(current_scene.find_children("*","Button",true,false).size()==6,"Final menu has tutorial and projected relay with separate continue actions, lab and quit")
	print("Unified modes / saves: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
