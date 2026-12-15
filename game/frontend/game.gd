extends Node3D
const Options=preload("res://game/frontend/run_options.gd")
const Pip=preload("res://game/guidance/pip.gd")
const Save=preload("res://game/runtime/save_game.gd")
const Catalog=preload("res://game/levels/catalog.gd")
@export var experience:String="relay"
const View=preload("res://game/rendering/relay_view.gd")
const Specimen=preload("res://game/presentation/specimen.gd")
const Sprint=preload("res://game/runtime/sprint.gd")
var world
var view:=View.new()
var sprint:=Sprint.new()
var paused:=true
var jumping:=false
var orbiting:=false
var math_visible:=false
var hints:=false
var material_target:=1.0
var header:Label
var objective:Label
var status:Label
var technical:Label
var menu:PanelContainer
var specimen:PanelContainer
var cross:Label
var math_panel:PanelContainer
var ruler:Control
var crown_diagram:Control
var clean:=false
var presentation_mode:=false
var help_depth:=0
var pip_label:Label
var pip_panel:PanelContainer
var preset_panel:VBoxContainer
var mode_button:Button
var pip_button:Button
var menu_controls:Label
var menu_feedback:Label
var preview_label:Label
var reviewed_card:=-1
var guide_enabled:=true
const PIP_UI_SCALE:=2.0/3.0
var save_path:=Save.PATH
const CONTROLS="WASD / mouse · walk / look    Space · jump    Double-tap W · sprint\n1 XYZ · 2 XZW · 3 XYW · 4 YZW    F · inspect / orbit    Q · first-person 4D echo\nIn echo mode: mouse turns the ghost · Tab cycles its frame · Enter switches to that frame · Q close\nX · X-ray    T · carry / put down    G · resize / commit    ← / → · rotate docked key    U · unseat\nV · slice/projection exhibit    C · material blend    M · math    H · detailed steps\nO · normal / slow / instant transition    P / Esc · menu    B · recover    R · restart\nF1–F4 · presenter station presets    F8 · clean view (toggle back for controls)"
func label(parent:Node,text:String,size:int=18)->Label:
	var l:=Label.new(); parent.add_child(l); l.text=text; l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",Color("d9eaf2")); l.add_theme_color_override("font_shadow_color",Color("06121e")); l.add_theme_constant_override("shadow_outline_size",5); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; return l
func button(parent:Node,text:String,action:Callable)->Button:
	var b:=Button.new(); parent.add_child(b); b.text=text; b.custom_minimum_size.y=38; b.focus_mode=Control.FOCUS_NONE; b.pressed.connect(action); return b
func panel_style()->StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color(0.035,0.07,0.11,0.96); s.set_content_margin_all(20); s.border_color=Color("437777"); s.border_width_left=3; return s
func _ready()->void:
	world=Catalog.create(experience)
	save_path=Catalog.save_path(experience)
	presentation_mode=Options.mode=="presentation"; guide_enabled=not presentation_mode
	add_child(view)
	var layer:=CanvasLayer.new(); add_child(layer)
	var root:=Control.new(); layer.add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header=label(root,"",22); header.position=Vector2(24,20)
	objective=label(root,"",18); objective.position=Vector2(24,112); objective.size.x=740; objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	preview_label=label(root,"",17); preview_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); preview_label.offset_left=-390; preview_label.offset_right=390; preview_label.offset_top=54; preview_label.offset_bottom=124; preview_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; preview_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status=label(root,"",17); status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); status.offset_left=24; status.offset_right=-24; status.offset_top=-132
	cross=label(root,"+",24); cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER); cross.offset_left=-7; cross.offset_top=-15
	var bar:=HBoxContainer.new(); root.add_child(bar); bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); bar.offset_left=-430; bar.offset_top=20
	button(bar,"F · Inspect",toggle_survey); button(bar,"V · Specimen",toggle_specimen); button(bar,"P · Menu",toggle_menu)
	math_panel=PanelContainer.new(); root.add_child(math_panel); math_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); math_panel.offset_left=-410; math_panel.offset_right=-24; math_panel.offset_top=84; math_panel.add_theme_stylebox_override("panel",panel_style())
	technical=label(math_panel,"",16)
	crown_diagram=preload("res://game/presentation/contact_diagram.gd").new(); root.add_child(crown_diagram); crown_diagram.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); crown_diagram.offset_left=-304; crown_diagram.offset_right=-24; crown_diagram.offset_top=360; crown_diagram.offset_bottom=630; crown_diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ruler=preload("res://game/presentation/clearance_ruler.gd").new(); root.add_child(ruler); ruler.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); ruler.offset_left=24; ruler.offset_right=624; ruler.offset_top=-310; ruler.offset_bottom=-160; ruler.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu=PanelContainer.new(); root.add_child(menu); menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER); menu.offset_left=-430; menu.offset_right=430; menu.offset_top=-355; menu.offset_bottom=355; menu.add_theme_stylebox_override("panel",panel_style())
	var scroll:=ScrollContainer.new(); menu.add_child(scroll); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var list:=VBoxContainer.new(); scroll.add_child(list); list.size_flags_horizontal=Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation",10)
	label(list,world.title+" · GUIDED BY PIP",27)
	label(list,"One copper key. One four-dimensional world. "+("Restore the relay." if experience=="relay" else "Deliver the conductor and open the exit."),17)
	mode_button=button(list,"",switch_mode)
	menu_controls=label(list,CONTROLS,15); menu_controls.hide()
	button(list,"Show / hide controls",func(): menu_controls.visible=not menu_controls.visible)
	button(list,"Enter / Resume",resume)
	pip_button=button(list,"",func(): guide_enabled=not guide_enabled)
	preset_panel=VBoxContainer.new(); list.add_child(preset_panel)
	var stations:=GridContainer.new(); stations.columns=2; preset_panel.add_child(stations)
	for i in range(4):
		var station:=i
		button(stations,"F%d · %s" % [i+1,world.level_titles[i]],func(): load_bookmark(station))
	label(preset_panel,"Presenter presets restore authored states; they are labeled on screen.",14)
	button(list,"Save current route",save_game)
	menu_feedback=label(list,"",15); menu_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(list,"Recover current station (B)",func(): world.recover(); resume())
	button(list,"Restart route (R)",restart)
	button(list,"Technical lab",func(): leave_for("res://scenes/app.tscn"))
	if experience=="pip": button(list,"Continue to The Missing Span",func(): leave_for(Catalog.SCENES.missing_span))
	button(list,"Main menu",func(): leave_for("res://game/main.tscn"))
	label(list,"Built together: teammate Pip / Missing Span mechanics + Folded Relay runtime.\n4D transforms, slicing, materials and inspection share one rule set.",14)
	pip_panel=PanelContainer.new(); root.add_child(pip_panel); pip_panel.position=Vector2(24,222); pip_panel.size.x=740; pip_panel.add_theme_stylebox_override("panel",panel_style()); pip_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pip_panel.scale=Vector2.ONE*PIP_UI_SCALE
	var pip_content:=VBoxContainer.new(); pip_panel.add_child(pip_content)
	pip_label=label(pip_content,"",18); pip_label.custom_minimum_size.x=700; pip_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	if experience=="pip":
		var cards:=HBoxContainer.new(); pip_content.add_child(cards)
		button(cards,"← Previous card",func(): review_card(-1))
		button(cards,"Follow progress",func(): reviewed_card=-1)
		button(cards,"Next card →",func(): review_card(1))
	specimen=Specimen.new(); root.add_child(specimen); specimen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); specimen.offset_left=60; specimen.offset_right=-60; specimen.offset_top=60; specimen.offset_bottom=-60
	button(specimen.controls,"Close specimen / V",toggle_specimen)
	specimen.hide()
	if Options.continue_saved:
		Options.continue_saved=false
		var state:=Save.read(save_path,world)
		if not state.is_empty(): world.restore(state); world.remember(); world.message="Saved route restored."
		else: world.message="Save unavailable or incompatible; starting a new route."
	update_ui(); view.sync(world)
func resume()->void:
	paused=false; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey or specimen.visible else Input.MOUSE_MODE_CAPTURED
func toggle_menu()->void:
	paused=not paused; jumping=false; sprint.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or view.survey else Input.MOUSE_MODE_CAPTURED
func restart()->void:
	reviewed_card=-1
	world=Catalog.create(experience); view.revision=""; view.yaw=-PI/2; view.pitch=0; view.survey=false; specimen.hide(); resume()
func load_bookmark(station:int)->void:
	if not presentation_mode or not world.supports_presets: return
	world.bookmark(station); view.revision=""; view.yaw=-PI/2; view.pitch=0; view.survey=false; specimen.hide(); resume()
func toggle_survey()->void:
	if paused or specimen.visible: return
	view.preview_enabled=false
	view.survey=not view.survey; jumping=false; sprint.reset(); orbiting=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey else Input.MOUSE_MODE_CAPTURED
func toggle_specimen()->void:
	if world.transitioning: return
	specimen.visible=not specimen.visible; jumping=false; sprint.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if specimen.visible or paused or view.survey else Input.MOUSE_MODE_CAPTURED
func next_action()->String:
	if world.has_method("goal"): return world.goal()
	if world.won: return "RELAY RESTORED · Keep this final view for questions. P opens station presets."
	if world.transitioning: return "The slicing hyperplane rotates continuously. Physics is frozen. Copper: source key slice; cyan ghost (if carrying): validated destination projection."
	if world.cell==0: return "V compares slice / projection. Facing forward: press 2, hold D until W≈3, press 1, then W through the doorway."
	if world.cell==1:
		if world.box.scale>0.70: return "Shrink the key: T carry to the sizing board (Y≈2.5), T down → aim + G → walk closer → G commit at 0.55–0.65 → aim + T."
		return "Small key ready. T carries at fixed size; pass the turquoise slot. Keep Y near 0 and W near 3."
	if world.cell==2:
		if world.player.x<29.0: return "Fold-out: use 1 to reach Y≈−2.5, then 2 to reach W≈6.4. Keep carrying the small key; walk through the first opening into the turning pocket. C blends materials."
		return "Fold-back: in 2, keep facing forward and strafe to return W toward 3. Press 1 and move Y toward +2.5; pass the second opening, then return Y to 0 for the crown."
	if world.circuit_on: return "Relay powered. Leave the key mounted; walk around it (Y≈−2.4), then through the green shutter."
	if world.docked:
		return "Key too small: U removes it; enlarge toward a distant wall and dock again." if world.box.scale<0.83 else "Hold ← / →. The true XW rotation changes reach; two green contacts open the exit."
	return "Enlarge toward 0.78–1.05: T down → aim + G → aim at a distant wall slightly upward → G commit → T carry. Release over the gold pad."
func fit_message()->String:
	var receiver:String=world.receiver_hint()
	if not receiver.is_empty(): return receiver
	if world.has_method("fit_feedback"): return world.fit_feedback()
	if world.grip.hold!=world.Grip.Hold.CARRY: return ""
	var key:Vector4=world.box.position; var h:Vector4=world.box.half_extents()
	if world.player.x>=24 and world.player.x<33:
		var first:bool=world.player.x<29.0
		var y:float=-2.5 if first else 2.5
		var target_w:float=6.4 if first else 3.0
		if absf(key.y-y)+h.y>1.8: return "FOLDED PASSAGE · Adjust key Y toward %.1f using 1 / XYZ." % y
		if absf(key.w-target_w)+h.w>1.8: return "FOLDED PASSAGE · Hidden extent: adjust key W toward %.1f using 2 / XZW." % target_w
		return "FOLDED PASSAGE · Whole key fits Y / W."
	if world.player.x<17 or world.player.x>24: return ""
	if h.y>0.75: return "SLOT · Key is too large in Y. Shrink below 0.70."
	if absf(key.y)+h.y>0.75: return "SLOT · Center the key in Y: use 1 / XYZ."
	if absf(key.w-3)+h.w>2.6: return "SLOT · Hidden W extent hits the rim. Use 2 / XZW to move toward W=3."
	return "SLOT · Whole key fits Y/W. Keep the key above the floor."

func update_ui()->void:
	view.contact_hints=not clean and not paused and not specimen.visible
	preview_label.visible=experience=="pip" and view.preview_enabled and not paused and not specimen.visible
	if preview_label.visible:
		preview_label.text="4D ECHO · %s\nMouse turns ghost · Tab cycles frame · Enter switches to selected frame · Q close" % view.preview_direction_name(world)
	ruler.world=world; ruler.visible=view.survey and not paused and not specimen.visible and not clean; ruler.queue_redraw()
	mode_button.text="Mode: %s · switch to %s" % ["Presentation" if presentation_mode else "Guided play","Guided play" if presentation_mode else "Presentation"]
	pip_button.text="Pip commentary: "+("On" if guide_enabled else "Off")
	preset_panel.visible=presentation_mode and world.supports_presets
	menu_feedback.text=world.message
	pip_panel.visible=guide_enabled and not paused and not specimen.visible and not clean
	pip_label.text="PIP / "+Pip.text(world,help_depth)+"\n\nH · more help (%d / 4)" % (help_depth+1)
	if experience=="pip" and reviewed_card>=0: pip_label.text="PIP / CARD %d OF 5\n%s\nReading cards never changes puzzle progress." % [reviewed_card+1,world.lesson_cards()[reviewed_card]]
	menu.visible=paused; math_panel.visible=math_visible and not paused and not specimen.visible and not clean
	crown_diagram.world=world; crown_diagram.visible=world.cell==3 and not paused and not specimen.visible and not clean; crown_diagram.queue_redraw()
	header.visible=not clean and not paused and not specimen.visible; objective.visible=not clean and not paused and not specimen.visible; status.visible=not clean and not paused and not specimen.visible; cross.visible=not view.survey and not paused and not specimen.visible
	var frame_name:String=world.Frame.MODES[world.frame.mode].name
	if world.transitioning: frame_name="%s → %s · %.0f%%" % [world.Frame.MODES[world.from_mode].name,world.Frame.MODES[world.to_mode].name,world.transition_time*100]
	header.text="%s · %02d / %s\n%s · X %.2f Y %.2f Z %.2f W %.2f%s" % [world.title,world.cell+1,world.level_titles[world.cell],frame_name,world.player.x,world.player.y,world.player.z,world.player.w," · PRESENTER PRESET" if world.preset_used else ""]
	objective.text="NEXT / "+(next_action() if presentation_mode else Pip.goal(world))+"\n\n"+fit_message()
	if hints and experience=="relay": objective.text+="\n\nT preserves size; G changes real scale. Put down the current grip before taking the other.\nV: compare geometry · C: appearance only · F: inspection · B: local recovery.\nOptional wall-gravity alcove: set the key down, reach X≈27.3 / Y≈4, press 3, then 1 to return."
	var hold:String=["Hands free","G: resizing / G commits","T: carrying / T puts down"][world.grip.hold]
	status.text="KEY SIZE %.2f · %s · %s\n%s\nF inspect · V specimen · C materials · M math · H steps · O transition speed · P menu\n%s" % [world.box.scale,hold,"PHYSICS PAUSED" if view.survey or paused or world.transitioning or specimen.visible else "FIRST PERSON",world.message,"PRESET ACTIVE" if world.preset_used else "CONTINUOUS ROUTE · %.0f s active play · %d shifts" % [world.elapsed,world.shifts]]
	var b:Dictionary=world.basis()
	technical.text="LIVE 4D FRAME / M to hide\nVisible rows (X,Y,Z,W):\n%s\n%s\n%s\nHidden normal:\n%s\n\nn · (v − player) = 0\n4D linear rotation: 4×4\nAffine transform: 5×5\nLinear projection: 3×4\n\nSlice points: %d · triangles: %d\nCPU view update: %.2f ms\nFPS: %.0f\n\nTween: visual geometry only.\nSwept-box physics at endpoints.\nC: material blend %.2f" % [str(b.rows[0]),str(b.rows[1]),str(b.rows[2]),str(b.normal),view.slice_vertices,view.slice_triangles,view.last_cost_usec/1000.0,Engine.get_frames_per_second(),view.material_blend]
	if world.cell==3:
		technical.text="CONTACT GEOMETRY / XW\nInverse-rotate each probe into key space:\nx′ = W sin θ,  w′ = W cos θ\nInside if max(|x′|, |w′|) ≤ scale\n\nProbes: W offsets −1.2 / +1.2\nScale %.2f · angle %.1f°\nContact A: %s · B: %s\nRotation preserves physical size.\nPhysics: full 4D swept boxes." % [world.box.scale,world.angle,"ON" if world.lamps[0] else "off","ON" if world.lamps.size()>1 and world.lamps[1] else "off"]

	if world.cell==3 and experience!="relay": technical.text="CONTACT GEOMETRY / XW\nActual W offsets: %s\nInverse-rotate probes into key space.\nInside if max(|x′|, |w′|) ≤ scale\nScale %.2f · angle %.1f°\nLit contacts: %s\nRotation preserves size." % [str(world.contact_probes()),world.box.scale,world.angle,str(world.lamps)]

func _physics_process(dt:float)->void:
	if not paused and not specimen.visible and get_window().has_focus():
		if view.preview_enabled and view.preview_target_mode>=0:
			view.advance_frame_preview(dt)
		if world.transitioning:
			world.advance_transition(dt); jumping=false
			if view.preview_enabled and not world.transitioning and view.preview_target_mode<0:
				view.begin_frame_preview(world,(world.frame.mode+1)%4)
		elif not view.survey:
			var local:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
			if not Input.is_physical_key_pressed(KEY_W): sprint.release()
			world.step(view.movement(local),jumping,dt,view.forward(),sprint.active); jumping=false
			var turn:=float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
			if turn!=0: world.turn(turn*45*dt)
		view.material_blend=move_toward(view.material_blend,material_target,dt*0.8)
	view.sync(world); update_ui()
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode
		if k==KEY_ESCAPE or k==KEY_P:
			if specimen.visible: specimen.hide(); resume()
			else: toggle_menu()
			return
		if k>=KEY_F1 and k<=KEY_F4 and presentation_mode and world.supports_presets: load_bookmark(k-KEY_F1); return
		if k==KEY_V: toggle_specimen(); return
		if paused:
			if k==KEY_ENTER: resume()
			return
		if specimen.visible: return
		if k==KEY_Q and experience=="pip":
			if world.transitioning and not view.preview_enabled: return
			if view.survey: toggle_survey()
			view.preview_enabled=not view.preview_enabled
			if view.preview_enabled:
				view.begin_frame_preview(world,(world.frame.mode+1)%4)
			return
		if view.preview_enabled:
			if k==KEY_ENTER:
				if view.preview_target_mode>=0 and world.request_frame(view.preview_target_mode,view.forward()):
					view.preview_target_mode=-1; sprint.reset(); jumping=false
				return
			if k==KEY_TAB:
				if not world.transitioning: view.begin_frame_preview(world,(view.preview_target_mode+1)%4)
				return
		match k:
			KEY_COMMA: review_card(-1)
			KEY_PERIOD: review_card(1)
			KEY_F8:
				if presentation_mode: clean=not clean
			KEY_M: math_visible=not math_visible
			KEY_H: help_depth=(help_depth+1)%4; hints=help_depth>0 and presentation_mode
			KEY_C: material_target=1.0-material_target
			KEY_O: world.transition_duration=2.6 if world.transition_duration<1 and world.transition_duration>0 else 0.0 if world.transition_duration>1 else 0.9; world.message="Transition duration %.1f s (normal / slow / instant)" % world.transition_duration
			KEY_F: toggle_survey()
			KEY_X: view.xray=not view.xray
			KEY_B: world.recover(); jumping=false; sprint.reset()
			KEY_R: restart()
			KEY_1,KEY_2,KEY_3,KEY_4:
				if world.request_frame(k-KEY_1,view.forward()):
					if view.preview_enabled: view.preview_target_mode=-1
					sprint.reset(); jumping=false
			KEY_T,KEY_G:
				if not view.survey: world.interact(world.Grip.Hold.CARRY if k==KEY_T else world.Grip.Hold.RESIZE,view.forward())
			KEY_U:
				if not view.survey and not world.transitioning: world.unseat()
			KEY_SPACE:
				if not view.survey and not world.transitioning: jumping=true
	if event is InputEventKey and event.physical_keycode==KEY_W and not event.echo:
		if event.pressed and not paused and not view.survey and not specimen.visible and not world.transitioning: sprint.press(Time.get_ticks_msec())
		else: sprint.release()
	if event is InputEventMouseButton and view.survey:
		if event.button_index==MOUSE_BUTTON_LEFT: orbiting=event.pressed
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP: view.zoom=maxf(10,view.zoom-2)
		if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN: view.zoom=minf(45,view.zoom+2)
	if event is InputEventMouseMotion and not paused and not specimen.visible:
		if view.survey and orbiting:
			view.orbit_yaw-=event.relative.x*0.006; view.orbit_pitch=clampf(view.orbit_pitch+event.relative.y*0.006,-1.45,1.45)
		elif not view.survey and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not world.transitioning:
			view.look(event.relative)
			if view.preview_enabled: view.turn_frame_preview(event.relative.x)
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		paused=true; jumping=false; orbiting=false; sprint.reset(); view.preview_enabled=false; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func _exit_tree()->void: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func switch_mode()->void:
	presentation_mode=not presentation_mode
	Options.mode="presentation" if presentation_mode else "guided"
	guide_enabled=not presentation_mode; clean=false; hints=false; help_depth=0
	world.message="Mode changed; player, key and puzzle state preserved."
func save_game()->void:
	var result:=Save.write(save_path,world,Options.mode)
	world.message="Route saved. Continue from the main menu." if result==OK else "Finish the dimension transition before saving." if result==ERR_BUSY else "Could not write the save file."

func review_card(direction:int)->void:
	if experience!="pip": return
	if reviewed_card<0: reviewed_card=world.current_lesson()
	reviewed_card=clampi(reviewed_card+direction,0,4)

func leave_for(scene:String)->void:
	if world.transitioning: world.cancel_transition()
	save_game()
	get_tree().change_scene_to_file(scene)
