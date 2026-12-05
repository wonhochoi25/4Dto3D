extends Control

const World = preload("res://hybrid/missing_span/world.gd")
const SpanView = preload("res://hybrid/missing_span/view.gd")
const LAB := "res://scenes/app.tscn"
const CONTROLS := "WASD   Move     Q / E   Down / up     Shift   Move slowly\nMouse   Look     1   XYZ     2   YZW\nG   Perspective resize / release     T   Regular carry / release\nF   Inspect / return     Drag   Orbit     Scroll   Zoom\n[ / ] or ← / →   Turn the cradle wheel     U   Unseat conductor\nEsc   Menu"
const HINTS := [
	["Follow the floor inlay. Which view lets you walk along its length?", "Walk along W to the brass band at W 3, then switch to XYZ."],
	["Compare the conductor with the service frame. What changes when you aim a resize grip at a nearby surface?", "G holds apparent size. Step toward a nearby wall, release G when small, then use T for the journey."],
	["Release the conductor between the brass jaws. The deep bay gives a resize grip room to grow.", "Aim along X with the jaws at eye level. The cradle center is X 4.4, Y 0, Z 0, W 3."],
	["Look at the two dots on the X–W dial. Which corners move toward them as you turn the wheel?", "If the corners fall short at 45°, remove the conductor and enlarge it to roughly the jaw height."]
]
var world := World.new()
var view := SpanView.new()
var look := Vector2(-PI/2,0)
var inspecting := false
var paused := false
var orbiting := false
var coords := Label.new()
var prompt := Label.new()
var cross := Label.new()
var menu := Button.new()
var shade := ColorRect.new()
var menu_title := Label.new()
var detail := Label.new()
var menu_items := VBoxContainer.new()
var resume_button: Button
var restart_button: Button
var hint_count := [0,0,0,0]
var feedback_time := 0.0
var visited_band := false
var entered_bay := false
var learned_resize := false
var learned_carry := false
var radio := Label.new()
var heard := {}
var transmission_left := 0.0
var guide_enabled := true
var guide_switch: Button

func _ready() -> void:
	add_child(view)
	build_ui()
	refresh()

func hud_label(node: Label, size_px: int) -> void:
	node.add_theme_font_size_override("font_size",size_px)
	node.add_theme_color_override("font_shadow_color",Color("#06101c"))
	node.add_theme_constant_override("shadow_outline_size",5)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)

func build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_label(coords,18)
	coords.position = Vector2(24,18)
	coords.modulate = Color("#b9f3e6")
	hud_label(cross,20)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.text = "+"
	cross.offset_left = -6
	cross.offset_top = -14
	hud_label(prompt,19)
	prompt.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	prompt.offset_top = -74
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_label(radio,18)
	radio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	radio.offset_left = -285
	radio.offset_right = 285
	radio.offset_top = -174
	radio.offset_bottom = -84
	radio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	radio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.035,0.095,0.12,0.94)
	backing.border_color = Color("#76dbc5")
	backing.border_width_left = 3
	backing.content_margin_left = 14
	backing.content_margin_right = 14
	radio.add_theme_stylebox_override("normal",backing)
	radio.hide()
	menu.text = "Menu   Esc"
	add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -134
	menu.offset_right = -22
	menu.offset_top = 16
	menu.offset_bottom = 54
	menu.pressed.connect(open_menu)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025,0.055,0.083,0.93)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_items.add_theme_constant_override("separation",10)
	center.add_child(menu_items)
	menu_title.add_theme_font_size_override("font_size",34)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_items.add_child(menu_title)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x = 540
	menu_items.add_child(detail)
	resume_button = add_action("Resume",resume)
	add_action("Controls",func(): detail.text = CONTROLS)
	add_action("Hint",show_hint)
	guide_switch = add_action("Pip commentary · On",toggle_guide)
	restart_button = add_action("Restart level",restart)
	add_action("Return to lab",func(): get_tree().change_scene_to_file(LAB))
	add_action("Exit game",func(): get_tree().quit())
	shade.hide()

func add_action(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 38
	menu_items.add_child(button)
	button.pressed.connect(action)
	return button

func open_menu() -> void:
	paused = true
	orbiting = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	shade.show()
	menu.hide()
	menu_title.text = "The Missing Span"
	detail.text = "Restore the observatory circuit."
	if world.complete:
		menu_title.text = "Observatory restored"
		detail.text = "The conductor bridged both W contacts."
	resume_button.visible = not world.complete
	if world.complete: restart_button.grab_focus()
	else: resume_button.grab_focus()

func resume() -> void:
	if world.complete: return
	paused = false
	shade.hide()
	menu.show()
	get_viewport().gui_release_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inspecting else Input.MOUSE_MODE_CAPTURED
	refresh()

func restart() -> void:
	world = World.new()
	look = Vector2(-PI/2,0)
	inspecting = false
	visited_band = false
	entered_bay = false
	learned_carry = false
	learned_resize = false
	hint_count = [0,0,0,0]
	feedback_time = 0
	heard.clear()
	transmission_left = 0
	radio.hide()
	view.last_room.clear()
	view.orbit_angle = -0.85
	view.orbit_height = 0.48
	view.orbit_size = 11
	resume()

func show_hint() -> void:
	var stage := 3 if world.docked else 2 if entered_bay else 1 if visited_band else 0
	detail.text = HINTS[stage][mini(hint_count[stage],1)]
	hint_count[stage] += 1

func toggle_guide() -> void:
	guide_enabled = not guide_enabled
	guide_switch.text = "Pip commentary · On" if guide_enabled else "Pip commentary · Off"
	transmission_left = 0
	radio.hide()

func observation() -> String:
	if world.powered:
		return "Both contacts lit. I can see the observatory shutter opening."
	if world.docked:
		if world.lamps.has(true):
			return "One lamp! That corner reached its contact. Watch the other as the wheel turns."
		if world.angle > 30 and world.box.scale * sqrt(2.0) < 1.17:
			return "See the gap even at the widest part of the turn? U unseats the conductor if you want to try a different size."
		return "The two dots are contacts spaced along W. The outline is your conductor. Watch what the wheel does to its reach."
	if world.box.position.x > 1:
		return "These jaws hold the conductor while it turns. Their height shows how large it can be. Release it between them to see its outline on the dial."
	if world.player.x > 0.4:
		return "Here’s the empty cradle. That copper conductor on the other side belongs between its jaws."
	if world.rim_blocked:
		return "The rim caught the conductor. The square on the nearby gauge is the same size as this opening."
	if world.mode == 1:
		if absf(world.player.w-3)<0.7:
			return "You're inside the brass marks. Switch back to XYZ here and look along the glass for the matching frame."
		return "Same room, same position. Those brass marks show where the window lies along W. Watch your W reading as you walk."
	if world.grab.hold == World.Grab.Hold.RESIZE:
		return "Try aiming at the size gauge, then at a farther wall. Release G when you like the fit. T keeps that size for transport."
	if absf(world.player.w-3)<0.7:
		return "There's the window in the glass. Its turquoise rim matches the size gauge beside it."
	if world.player.distance_to(Vector4(-1.2,0,1.65,world.player.w)) < 3:
		return "That square is a sizing bench. Its outline copies the delivery window so you can judge the conductor before carrying it."
	return "I'm Pip, the survey instrument. The copper block powers the observatory. See the window marking on the glass? Try viewing the rail in YZW with 2."

func update_guide(seconds: float) -> void:
	transmission_left = maxf(0,transmission_left-seconds)
	if guide_enabled and transmission_left <= 0:
		var line := observation()
		if not heard.has(line):
			heard[line] = true
			radio.text = "PIP   /   " + line
			transmission_left = 7.5
	radio.visible = guide_enabled and transmission_left > 0

func aim() -> Vector3:
	return -Basis.from_euler(Vector3(look.y,look.x,0)).z

static func key(k: Key) -> float:
	return float(Input.is_physical_key_pressed(k))

func _physics_process(seconds: float) -> void:
	if paused: return
	feedback_time = maxf(0,feedback_time-seconds)
	if not inspecting and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var local := Vector3(key(KEY_D)-key(KEY_A),key(KEY_E)-key(KEY_Q),key(KEY_S)-key(KEY_W))
		var speed := 0.85 if key(KEY_SHIFT) else 3.0
		world.step(Basis(Vector3.UP,look.x)*local.limit_length(1)*seconds*speed,aim(),seconds)
		var turn_input := maxf(key(KEY_RIGHT),key(KEY_BRACKETRIGHT))-maxf(key(KEY_LEFT),key(KEY_BRACKETLEFT))
		if turn_input: world.turn(turn_input*seconds*42)
		visited_band = visited_band or absf(world.player.w-3)<0.55
		entered_bay = entered_bay or world.box.position.x > 1
		if world.complete:
			open_menu()
			return
	refresh()
	if inspecting or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		update_guide(seconds)
	view.follow_player(seconds,inspecting,radio.visible)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if paused: resume()
		else: open_menu()
		get_viewport().set_input_as_handled()
		return
	if paused: return
	if event is InputEventMouseButton:
		if menu.get_global_rect().has_point(event.position) and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
		if event.button_index == MOUSE_BUTTON_LEFT:
			orbiting = inspecting and event.pressed
			if not inspecting and event.pressed: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if inspecting and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: view.orbit_size = maxf(4,view.orbit_size-1)
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: view.orbit_size = minf(22,view.orbit_size+1)
	elif event is InputEventMouseMotion:
		if inspecting and orbiting:
			view.orbit_angle -= event.relative.x*0.007
			view.orbit_height = clampf(view.orbit_height+event.relative.y*0.006,-1.2,1.2)
		elif not inspecting and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			look.x -= event.relative.x*0.0024
			look.y = clampf(look.y-event.relative.y*0.0024,-1.48,1.48)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				inspecting = not inspecting
				orbiting = false
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inspecting else Input.MOUSE_MODE_CAPTURED
			KEY_1, KEY_2:
				if inspecting and world.grab.held != null:
					world.message = "Return to first person to transfer a held conductor."
				else:
					world.change_slice(int(event.physical_keycode==KEY_2),aim())
			KEY_G, KEY_T:
				if inspecting: return
				var action := World.Grab.Hold.RESIZE if event.physical_keycode==KEY_G else World.Grab.Hold.CARRY
				world.interact(action,aim())
				learned_resize = learned_resize or world.grab.hold == World.Grab.Hold.RESIZE
				learned_carry = learned_carry or world.grab.hold == World.Grab.Hold.CARRY
			KEY_U:
				if not inspecting: world.undock()
			_: return
		feedback_time = 2.8
	else: return
	get_viewport().set_input_as_handled()
	refresh()

func refresh() -> void:
	view.present(world,inspecting,look)
	var frame: Dictionary = World.Space.MODES[world.mode]
	var values := PackedStringArray()
	for i in range(4):
		var value := 0.0 if absf(world.player[i]) < 0.05 else world.player[i]
		values.append("%s %.1f%s" % [World.Space.AXIS_NAMES[i],value," fixed" if i==frame.hidden else ""])
	coords.text = "%s    /    %s" % [frame.name,"     ".join(values)]
	cross.visible = not inspecting
	if inspecting: prompt.text = "Inspection   ·   Drag to orbit   ·   Scroll to zoom   ·   F to return"
	elif feedback_time>0 and not world.message.is_empty(): prompt.text = world.message
	elif Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: prompt.text = "Restore the observatory circuit     ·     Click to enter"
	elif world.rim_blocked: prompt.text = "The conductor touches the service frame."
	elif world.grab.hold==World.Grab.Hold.RESIZE: prompt.text = "G   Release at ×%.2f" % world.box.scale
	elif world.grab.hold==World.Grab.Hold.CARRY: prompt.text = "T   Release   ·   ×%.2f" % world.box.scale
	elif world.at_wheel(): prompt.text = "←  →   Turn X–W wheel     ·     U   Unseat conductor" + ("     ·     Exit open" if world.powered else "")
	elif world.powered: prompt.text = "Observatory shutter open"
	elif world.box.position.distance_to(world.player)<4 and not (learned_resize and learned_carry) and World.Space.to_view(world.box.position-world.player,world.mode).normalized().dot(aim())>0.8: prompt.text = "G   Perspective resize     ·     T   Carry"
	else: prompt.text = ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready() and not paused:
		open_menu()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
