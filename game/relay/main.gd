extends "res://game/main.gd"
const RelayWorld = preload("res://game/relay/world.gd")
const RelayView = preload("res://game/relay/view.gd")
func load_room(index: int) -> void:
	room = index; hint = -1; elapsed = 0; jump_requested = false; sprint.reset()
	if is_instance_valid(view):
		remove_child(view); view.queue_free()
	world = RelayWorld.new(room, false)
	world.definition.title = "FOLDED RELAY / MOVEMENT CALIBRATION"
	world.definition.brief = "Integration test using the existing SEAM layout. Frames can be requested anywhere with standing clearance. This is not the twelve-crossing final level."
	view = RelayView.new(); add_child(view)
	last_revision = world.revision; view.sync(world)
	paused = true; update_menu(true); update_hud()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
func update_menu(intro: bool = false) -> void:
	super.update_menu(intro)
	gravity_button.visible = false
	if not world.won:
		menu_body.text = world.definition.brief + "\n\n1–4 change frames freely. F surveys. Space jumps. Mouse looks. WASD walks."
func save_progress() -> void:
	pass # Calibration must never change the main campaign's unlock state.
