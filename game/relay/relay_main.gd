extends Node3D
const World=preload("res://game/relay/relay_world.gd")
const View=preload("res://game/relay/relay_view.gd")
const Guidance=preload("res://game/relay/guidance.gd")
const Sprint=preload("res://game/sprint.gd")
var world:=World.new()
var view:=View.new()
var sprint:=Sprint.new()
var paused:=true
var jumping:=false
var orbiting:=false
var hint:=0
var diagram: Control
var info: Label
var clearance_label: Label
var feedback: Label
var help: Label
var cross: Label
var panel: PanelContainer
var inspect_button: Button
var xray_button: Button
const CONTROLS="WASD / mouse · walk / look     Space · jump     Double-tap W · sprint\n1 XYZ   2 XZW   3 XYW   4 YZW · change anywhere     F · inspect\nT · carry / release     G · resize / release     ← / → · wheel     U · unseat\nH · route hint     B · recover section     R · restart     Esc · menu"
func _ready() -> void:
	add_child(view)
	var hud:=CanvasLayer.new(); add_child(hud)
	var root:=Control.new(); hud.add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	info=make_label(root,20); info.position=Vector2(24,20)
	feedback=make_label(root,18); feedback.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); feedback.offset_left=24; feedback.offset_right=-24; feedback.offset_top=-112
	clearance_label=make_label(root,17); clearance_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); clearance_label.offset_left=24; clearance_label.offset_right=-24; clearance_label.offset_top=-205
	help=make_label(root,16); help.position=Vector2(24,190); help.custom_minimum_size.x=760; help.size.x=760; help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	cross=make_label(root,24); cross.text="+"; cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER); cross.offset_left=-7; cross.offset_top=-15
	var buttons:=HBoxContainer.new(); root.add_child(buttons); buttons.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); buttons.offset_left=-360; buttons.offset_top=20
	inspect_button=button(buttons,"F · Inspect",toggle_survey)
	xray_button=button(buttons,"X-ray",func(): view.xray=not view.xray)
	panel=PanelContainer.new(); root.add_child(panel); panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER); panel.offset_left=-410; panel.offset_top=-300; panel.offset_right=410; panel.offset_bottom=300
	var style:=StyleBoxFlat.new(); style.bg_color=Color("152536"); style.content_margin_left=24; style.content_margin_right=24; style.content_margin_top=24; style.content_margin_bottom=24; panel.add_theme_stylebox_override("panel",style)
	var list:=VBoxContainer.new(); list.add_theme_constant_override("separation",16); panel.add_child(list)
	make_label(list,28).text="THE FOLDED RELAY"
	make_label(list,17).text="Carry one copper key through the building to power the exit.\n\nKEY BASICS\nT picks up / puts down a fixed-size key.\nG starts / commits resizing: nearby wall = smaller, distant wall = larger.\nPut it down with T before starting G; aim at the key within 3 units.\n\n"+CONTROLS
	button(list,"Enter / Resume",resume)
	button(list,"Recover section",func(): world.recover(); resume())
	button(list,"Restart level",restart)
	button(list,"Return to SEAM",func(): get_tree().change_scene_to_file("res://game/main.tscn"))
	diagram=preload("res://game/relay/relay_diagram.gd").new(); root.add_child(diagram)
	diagram.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); diagram.offset_left=-304; diagram.offset_right=-24; diagram.offset_top=84; diagram.offset_bottom=354; diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	update_ui(); view.sync(world)
func make_label(parent: Node, size: int) -> Label:
	var l:=Label.new(); l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",Color("dbeaf3")); l.add_theme_color_override("font_shadow_color",Color("101923")); l.add_theme_constant_override("shadow_outline_size",4); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(l); return l
func button(parent: Node,text: String,action: Callable)->Button:
	var b:=Button.new(); b.text=text; b.focus_mode=Control.FOCUS_NONE; b.custom_minimum_size=Vector2(0,40); b.pressed.connect(action); parent.add_child(b); return b
func resume()->void:
	paused=false; view.survey=false; sprint.reset(); Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func restart()->void:
	world=World.new(); view.revision=""; view.yaw=-PI/2; view.pitch=0; hint=0; resume()
func toggle_survey()->void:
	if paused: return
	view.survey=not view.survey; sprint.reset(); jumping=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey else Input.MOUSE_MODE_CAPTURED
func update_ui()->void:
	clearance_label.text=Guidance.clearance(world); clearance_label.visible=not paused
	clearance_label.modulate=Color("74e5b0") if clearance_label.text.begins_with("KEY FITS") else Color("ffd18a")
	panel.visible=paused
	help.visible=not paused
	cross.visible=not paused and not view.survey
	inspect_button.text="F · Return" if view.survey else "F · Inspect"
	xray_button.disabled=not view.survey
	info.text="THE FOLDED RELAY · %s\nFold %02d / 12 · %s\n%s\nX %.2f  Y %.2f  Z %.2f  W %.2f" % [world.Layout.TITLES[world.section],world.cell+1,world.Layout.BEATS[world.cell],world.frame.description(),world.player.x,world.player.y,world.player.z,world.player.w]
	var grip_name: String=["Released","Resize grip","Carry grip"][world.grip.hold]
	feedback.text="%s · KEY SIZE %.2f · %s\n%s\n%d:%02d · %d changes · %d recoveries" % ["INSPECTION / physics paused" if view.survey else "FIRST PERSON",world.box.scale,grip_name,world.message,int(world.elapsed)/60,int(world.elapsed)%60,world.shifts,world.recoveries]
	diagram.world=world; diagram.visible=world.cell>=9 and not paused; diagram.queue_redraw()
	help.text="NEXT: "+Guidance.objective(world)+"\n\n"+Guidance.handling(world)+"\n\n"+Guidance.hint(world,hint)
	if world.won: feedback.text="RELAY RESTORED · %d:%02d · %d dimension changes\nR restarts; Esc opens the menu." % [int(world.elapsed)/60,int(world.elapsed)%60,world.shifts]
func _physics_process(dt: float)->void:
	if not paused and not view.survey and get_window().has_focus():
		var local:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
		if not Input.is_physical_key_pressed(KEY_W): sprint.release()
		world.step(view.movement(local),jumping,dt,view.forward(),sprint.active); jumping=false
		var turn:=float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
		if turn!=0: world.turn(turn*45*dt)
	view.sync(world); update_ui()
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.physical_keycode==KEY_W and not event.echo:
		if event.pressed and not paused and not view.survey: sprint.press(Time.get_ticks_msec())
		else: sprint.release()
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode
		if k==KEY_ESCAPE:
			paused=not paused; sprint.reset(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or view.survey else Input.MOUSE_MODE_CAPTURED; return
		if paused:
			if k==KEY_ENTER: resume()
			return
		match k:
			KEY_F: toggle_survey()
			KEY_H: hint=(hint+1)%4
			KEY_R: restart()
			KEY_B: world.recover(); sprint.reset()
			KEY_1,KEY_2,KEY_3,KEY_4:
				if world.switch_frame(k-KEY_1,view.forward()): view.pitch=0; sprint.reset()
			KEY_TAB:
				if world.switch_frame((world.frame.mode+1)%4,view.forward()): view.pitch=0; sprint.reset()
			KEY_G,KEY_T:
				if not view.survey: world.interact(world.Grip.Hold.RESIZE if k==KEY_G else world.Grip.Hold.CARRY,view.forward())
			KEY_U:
				if not view.survey: world.unseat()
			KEY_SPACE:
				if not view.survey: jumping=true
	if event is InputEventMouseButton and view.survey:
		if event.button_index==MOUSE_BUTTON_LEFT: orbiting=event.pressed
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP: view.zoom=maxf(10,view.zoom-2)
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN: view.zoom=minf(50,view.zoom+2)
	if event is InputEventMouseMotion and not paused:
		if view.survey and orbiting:
			view.orbit_yaw-=event.relative.x*0.006; view.orbit_pitch=clampf(view.orbit_pitch+event.relative.y*0.006,-1.45,1.45)
		elif not view.survey and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: view.look(event.relative)
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		paused=true; jumping=false; orbiting=false; sprint.reset(); Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _exit_tree()->void: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
