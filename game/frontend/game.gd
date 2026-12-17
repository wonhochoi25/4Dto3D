extends Node3D
const Options=preload("res://game/frontend/run_options.gd")
const Pip=preload("res://game/guidance/pip.gd")
const Save=preload("res://game/runtime/save_game.gd")
const Catalog=preload("res://game/levels/catalog.gd")
@export var experience:String="relay"
const View=preload("res://game/rendering/relay_view.gd")
const Specimen=preload("res://game/presentation/specimen.gd")
const WordProjection=preload("res://game/presentation/word_projection.gd")
const CircuitProjection=preload("res://game/presentation/circuit_projection.gd")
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
var intro_panel:PanelContainer
var intro_active:=false
var next_level_button:Button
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
var pip_archive_label:Label
var pip_toast_panel:PanelContainer
var pip_toast_label:Label
var pip_observed_state:Dictionary={}
var pip_toast_until:=0
var pip_toast_text:=""
var preset_panel:VBoxContainer
var mode_button:Button
var pip_button:Button
var menu_controls:Label
var menu_feedback:Label
var preview_label:Label
var word_projection:Control
var circuit_projection:Control
var reviewed_card:=-1
var guide_enabled:=true
const PIP_UI_SCALE:=0.85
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
	intro_active=experience=="pip" and not Options.continue_saved
	add_child(view)
	var layer:=CanvasLayer.new(); add_child(layer)
	var root:=Control.new(); layer.add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	header=label(root,"",22); header.position=Vector2(24,20)
	objective=label(root,"",18); objective.position=Vector2(24,112); objective.size.x=740; objective.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	preview_label=label(root,"",17); preview_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); preview_label.offset_left=-390; preview_label.offset_right=390; preview_label.offset_top=54; preview_label.offset_bottom=124; preview_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; preview_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	word_projection=WordProjection.new(); root.add_child(word_projection); view.courier_word_source=word_projection
	word_projection.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	word_projection.offset_left=-338; word_projection.offset_right=-24
	word_projection.offset_top=110; word_projection.offset_bottom=250
	circuit_projection=CircuitProjection.new(); root.add_child(circuit_projection)
	circuit_projection.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	circuit_projection.offset_left=-390; circuit_projection.offset_right=-24
	circuit_projection.offset_top=265; circuit_projection.offset_bottom=475
	circuit_projection.mouse_filter=Control.MOUSE_FILTER_IGNORE
	status=label(root,"",17); status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); status.offset_left=24; status.offset_right=-24; status.offset_top=-132
	cross=label(root,"+",24); cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER); cross.offset_left=-7; cross.offset_top=-15
	var bar:=HBoxContainer.new(); root.add_child(bar); bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); bar.offset_left=-130 if experience=="pip" else -430; bar.offset_right=-24; bar.offset_top=20
	if experience!="pip":
		button(bar,"F · Inspect",toggle_survey)
		button(bar,"V · Specimen",toggle_specimen)
	button(bar,"P · Menu",toggle_menu)
	math_panel=PanelContainer.new(); root.add_child(math_panel); math_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); math_panel.offset_left=-410; math_panel.offset_right=-24; math_panel.offset_top=84; math_panel.add_theme_stylebox_override("panel",panel_style())
	technical=label(math_panel,"",16)
	crown_diagram=preload("res://game/presentation/contact_diagram.gd").new(); root.add_child(crown_diagram); crown_diagram.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); crown_diagram.offset_left=-304; crown_diagram.offset_right=-24; crown_diagram.offset_top=360; crown_diagram.offset_bottom=630; crown_diagram.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ruler=preload("res://game/presentation/clearance_ruler.gd").new(); root.add_child(ruler); ruler.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); ruler.offset_left=24; ruler.offset_right=624; ruler.offset_top=-310; ruler.offset_bottom=-160; ruler.mouse_filter=Control.MOUSE_FILTER_IGNORE
	menu=PanelContainer.new(); root.add_child(menu); menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER); menu.offset_left=-430; menu.offset_right=430; menu.offset_top=-355; menu.offset_bottom=355; menu.add_theme_stylebox_override("panel",panel_style())
	if experience=="pip":
		intro_panel=PanelContainer.new(); root.add_child(intro_panel); intro_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); intro_panel.offset_left=30; intro_panel.offset_right=540; intro_panel.offset_top=-275; intro_panel.offset_bottom=-30
		var intro_style:=panel_style(); intro_style.bg_color=Color(0.035,0.07,0.11,0.91); intro_style.border_color=Color("65ddc3"); intro_panel.add_theme_stylebox_override("panel",intro_style)
		var intro_content:=VBoxContainer.new(); intro_panel.add_child(intro_content); intro_content.add_theme_constant_override("separation",12)
		label(intro_content,"Learn with Pip",29)
		var invitation:=label(intro_content,"Follow the copper rail to Pip's light.",21); invitation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label(intro_content,"WASD · move    Mouse · look",16)
		button(intro_content,"Begin tutorial",resume)
		label(intro_content,"P · more options",14)
	var scroll:=ScrollContainer.new(); menu.add_child(scroll); scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	var list:=VBoxContainer.new(); scroll.add_child(list); list.size_flags_horizontal=Control.SIZE_EXPAND_FILL; list.add_theme_constant_override("separation",10)
	label(list,world.title+(" · PAUSED" if experience=="pip" else " · GUIDED BY PIP"),27)
	label(list,"Connect the copper path, then track the moving conductor across dimensions." if experience=="projected_relay" else "One copper key. One four-dimensional world. "+("Restore the relay." if experience=="relay" else "Deliver the conductor and open the exit."),17)
	mode_button=button(list,"",switch_mode)
	menu_controls=label(list,"WASD / mouse · move / look    Q · full 4D echo\nFirst room: Q holds XZW steady; follow the pulses and click a glowing route letter\nElsewhere: mouse turns the ghost · Tab cycles axes · Enter enters selected axes\nLast room: aim + click when the moving copper trace reaches the receiver\n2 · XZW makes W walkable    H · more guidance\nF · inspect    C · material blend    V · specimen    M · math\nP / Esc · menu    B · recover    R · restart" if experience=="projected_relay" else CONTROLS,15); menu_controls.hide()
	button(list,"Show / hide controls",func(): menu_controls.visible=not menu_controls.visible)
	if experience=="pip":
		label(list,"Pip's field notes · previous lessons",18)
		pip_archive_label=label(list,"",16); pip_archive_label.custom_minimum_size.x=720; pip_archive_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var cards:=HBoxContainer.new(); list.add_child(cards)
		button(cards,"← Previous",func(): review_card(-1))
		button(cards,"Current lesson",func(): reviewed_card=-1)
		button(cards,"Next →",func(): review_card(1))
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
	if experience=="pip": next_level_button=button(list,"Continue to The Folded Relay",func(): leave_for(Catalog.SCENES.projected_relay))
	button(list,"Main menu",func(): leave_for("res://game/main.tscn"))
	label(list,"Built together: teammate Pip / Missing Span mechanics + Folded Relay runtime.\n4D transforms, slicing, materials and inspection share one rule set.",14)
	pip_panel=PanelContainer.new(); root.add_child(pip_panel); pip_panel.position=Vector2(24,140); pip_panel.size.x=740; pip_panel.add_theme_stylebox_override("panel",panel_style()); pip_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pip_panel.scale=Vector2.ONE*PIP_UI_SCALE
	var pip_content:=VBoxContainer.new(); pip_panel.add_child(pip_content)
	pip_label=label(pip_content,"",21); pip_label.custom_minimum_size.x=670; pip_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pip_toast_panel=PanelContainer.new(); root.add_child(pip_toast_panel); pip_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); pip_toast_panel.offset_left=-360; pip_toast_panel.offset_right=360; pip_toast_panel.offset_top=-265; pip_toast_panel.offset_bottom=-175; pip_toast_panel.add_theme_stylebox_override("panel",panel_style()); pip_toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pip_toast_label=label(pip_toast_panel,"",19); pip_toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; pip_toast_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; pip_toast_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	specimen=Specimen.new(); root.add_child(specimen); specimen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); specimen.offset_left=60; specimen.offset_right=-60; specimen.offset_top=60; specimen.offset_bottom=-60
	button(specimen.controls,"Close specimen / V",toggle_specimen)
	specimen.hide()
	if Options.continue_saved:
		Options.continue_saved=false
		var state:=Save.read(save_path,world)
		if not state.is_empty():
			world.restore(state); world.remember(); world.message="Saved route restored."
			if experience=="pip": resume()
		else:
			world.message="Save unavailable or incompatible; starting a new route."
			intro_active=experience=="pip"
	update_ui(); view.sync(world)
func resume()->void:
	intro_active=false
	paused=false; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey or specimen.visible else Input.MOUSE_MODE_CAPTURED
func toggle_menu()->void:
	if intro_active:
		intro_active=false; paused=true
	else: paused=not paused
	jumping=false; sprint.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or view.survey else Input.MOUSE_MODE_CAPTURED
func restart()->void:
	reviewed_card=-1
	pip_observed_state={}; pip_toast_text=""
	world=Catalog.create(experience); view.revision=""; view.yaw=-PI/2; view.pitch=0; view.survey=false; view.preview_enabled=false; specimen.hide()
	if experience=="pip":
		intro_active=true; paused=true; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	else: resume()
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

func show_pip_toast(message:String)->void:
	pip_toast_text=message
	pip_toast_until=Time.get_ticks_msec()+3300

func commit_frame(mode:int)->bool:
	var previous_message:String=world.message
	if world.request_frame(mode,view.forward()):
		if view.preview_enabled: view.preview_target_mode=-1
		sprint.reset(); jumping=false
		return true
	elif experience=="pip" and not world.transitioning and (mode in [2,3] or world.message!=previous_message):
		show_pip_toast(world.message)
	return false

func update_pip_feedback()->void:
	if experience!="pip": return
	var fit:String=world.fit_feedback()
	var fit_state:=""
	if fit.begins_with("SLOT"):
		fit_state="large" if fit.contains("too large") else "aligned" if fit.contains("Whole key fits") else "offset"
	var state:Dictionary={"cell":world.cell,"frame":world.frame.mode,"hold":world.grip.hold,"docked":world.docked,"powered":world.circuit_on,"fit":fit_state,"courier_started":world.courier_started,"pulse_locked":world.pulse_locked}
	if pip_observed_state.is_empty():
		pip_observed_state=state
		return
	if state.powered and not pip_observed_state.powered:
		show_pip_toast("Pulse connected. Follow the green W rail past W 13.3.")
	elif state.pulse_locked and not pip_observed_state.pulse_locked:
		show_pip_toast("Pulse hit. The cube is returning to this slice.")
	elif state.courier_started and not pip_observed_state.courier_started:
		show_pip_toast("The cube is moving through hidden Y. Q shows its full path.")
	elif state.cell>pip_observed_state.cell:
		show_pip_toast(["","Doorway crossed. Find the sizing gauge.","Slot cleared. Press 2 for XZW and follow W.","You reached the last room. Put down the small cube near W 10."][mini(state.cell,3)])
	elif state.frame!=pip_observed_state.frame and not world.transitioning:
		if state.cell==2 and state.frame==1:
			show_pip_toast("W is visible. Carry the cube along the turquoise rail to W 10.")
		elif state.cell==0 and world.player.w>=3.9 and world.player.w<=8.1:
			show_pip_toast("The doorway is open. Walk through." if state.frame==0 else "W is aligned. Press 1 for XYZ.")
	elif state.fit!=pip_observed_state.fit and not state.fit.is_empty():
		show_pip_toast("The key clears the slot." if state.fit=="aligned" else "The key hits the rim. Shrink it at the gauge." if state.fit=="large" else "The key needs a different Y or W alignment.")
	elif state.hold!=pip_observed_state.hold:
		if state.hold==world.Grip.Hold.RESIZE: show_pip_toast("Move toward the gauge to shrink the key; press G to keep that size.")
		elif state.hold==world.Grip.Hold.CARRY: show_pip_toast("T carries the cube at its current size.")
	pip_observed_state=state

func update_ui()->void:
	update_pip_feedback()
	view.contact_hints=experience in ["relay","missing_span"] and not clean and not paused and not specimen.visible
	preview_label.visible=experience in ["pip","projected_relay"] and view.preview_enabled and not paused and not specimen.visible
	word_projection.visible=experience in ["pip","projected_relay"] and world.courier_started and not paused and not specimen.visible and not clean
	if word_projection.visible: word_projection.set_phase(world.courier_phase())
	circuit_projection.visible=experience=="projected_relay" and world.courier_final and not paused and not specimen.visible and not clean
	if circuit_projection.visible: circuit_projection.world=world; circuit_projection.queue_redraw()
	if preview_label.visible:
		preview_label.text="4D ECHO · XZW\nFollow the pulses through W. Aim at a glowing letter and click.\nTab · other axes   Q · close" if experience=="projected_relay" and not world.projection_latched and view.preview_target_mode==1 else "4D ECHO · %s\nMouse · turn ghost   Tab · choose axes\nEnter · enter selected axes   Q · close%s" % [view.preview_direction_name(world),"   Left click · lock W" if experience=="projected_relay" and world.courier_started and not world.w_locked else "   Left click · phase pulse" if world.courier_started else "   Left click · choose continuous route" if experience=="projected_relay" and not world.projection_latched else ""]
	ruler.world=world; ruler.visible=view.survey and not paused and not specimen.visible and not clean; ruler.queue_redraw()
	mode_button.text="Mode: %s · switch to %s" % ["Presentation" if presentation_mode else "Guided play","Guided play" if presentation_mode else "Presentation"]
	pip_button.text="Pip commentary: "+("On" if guide_enabled else "Off")
	preset_panel.visible=presentation_mode and world.supports_presets
	if experience=="pip": next_level_button.visible=world.won
	menu_feedback.text=world.message
	pip_panel.visible=guide_enabled and not paused and not specimen.visible and not clean
	if experience=="pip":
		if help_depth==0: pip_label.text="PIP / "+Pip.brief(world)+"\nH · details"
		elif reviewed_card>=0: pip_label.text="PIP / FIELD NOTE %d OF 5\n%s\n, / . browse · H close" % [reviewed_card+1,world.lesson_cards()[reviewed_card]]
		else: pip_label.text="PIP / "+Pip.text(world,2)+"\n, / . review lessons · H close"
		pip_archive_label.text=world.lesson_cards()[reviewed_card if reviewed_card>=0 else world.current_lesson()]
	else:
		pip_label.text="PIP / "+Pip.text(world,help_depth)+"\n\nH · more help (%d / 4)" % (help_depth+1)
	pip_toast_panel.visible=experience in ["pip","projected_relay"] and guide_enabled and not paused and not specimen.visible and Time.get_ticks_msec()<pip_toast_until
	if pip_toast_panel.visible: pip_toast_label.text=pip_toast_text
	menu.visible=paused and not intro_active
	if experience=="pip": intro_panel.visible=paused and intro_active
	math_panel.visible=math_visible and not paused and not specimen.visible and not clean
	crown_diagram.world=world; crown_diagram.visible=experience in ["relay","missing_span"] and world.cell==3 and not paused and not specimen.visible and not clean; crown_diagram.queue_redraw()
	header.visible=not clean and not paused and not specimen.visible; objective.visible=not clean and not paused and not specimen.visible and (experience not in ["pip","projected_relay"] or not guide_enabled); status.visible=not clean and not paused and not specimen.visible; cross.visible=not view.survey and not paused and not specimen.visible
	var frame_name:String=world.Frame.MODES[world.frame.mode].name
	if world.transitioning: frame_name="%s → %s · %.0f%%" % [world.Frame.MODES[world.from_mode].name,world.Frame.MODES[world.to_mode].name,world.transition_time*100]
	header.text="%s · %02d / %s\n%s · X %.2f Y %.2f Z %.2f W %.2f%s" % [world.title,world.cell+1,world.level_titles[world.cell],frame_name,world.player.x,world.player.y,world.player.z,world.player.w," · PRESENTER PRESET" if world.preset_used else ""]
	objective.text="NEXT / "+(next_action() if presentation_mode else Pip.goal(world))+"\n\n"+fit_message()
	if hints and experience=="relay": objective.text+="\n\nT preserves size; G changes real scale. Put down the current grip before taking the other.\nV: compare geometry · C: appearance only · F: inspection · B: local recovery.\nOptional wall-gravity alcove: set the key down, reach X≈27.3 / Y≈4, press 3, then 1 to return."
	var hold:String=["Hands free","G: resizing / G commits","T: carrying / T puts down"][world.grip.hold]
	status.text="KEY SIZE %.2f · %s\n%s" % [world.box.scale,hold,world.message] if experience=="pip" else "KEY SIZE %.2f · %s · %s\n%s\nF inspect · V specimen · C materials · M math · H steps · O transition speed · P menu\n%s" % [world.box.scale,hold,"PHYSICS PAUSED" if view.survey or paused or world.transitioning or specimen.visible else "FIRST PERSON",world.message,"PRESET ACTIVE" if world.preset_used else "CONTINUOUS ROUTE · %.0f s active play · %d shifts" % [world.elapsed,world.shifts]]
	if experience=="projected_relay": status.text="COPPER CONDUCTOR · %s\n%s\nQ preview · Tab axes · click route / moving cube · H help" % ["MOVING THROUGH 4D" if world.courier_started and not world.circuit_on else "CIRCUIT LIVE" if world.circuit_on else "ON PEDESTAL",world.message]
	var b:Dictionary=world.basis()
	technical.text="LIVE 4D FRAME / M to hide\nVisible rows (X,Y,Z,W):\n%s\n%s\n%s\nHidden normal:\n%s\n\nn · (v − player) = 0\n4D linear rotation: 4×4\nAffine transform: 5×5\nLinear projection: 3×4\n\nSlice points: %d · triangles: %d\nCPU view update: %.2f ms\nFPS: %.0f\n\nTween: visual geometry only.\nSwept-box physics at endpoints.\nC: material blend %.2f" % [str(b.rows[0]),str(b.rows[1]),str(b.rows[2]),str(b.normal),view.slice_vertices,view.slice_triangles,view.last_cost_usec/1000.0,Engine.get_frames_per_second(),view.material_blend]
	if world.cell==3 and experience!="projected_relay":
		technical.text="CONTACT GEOMETRY / XW\nInverse-rotate each probe into key space:\nx′ = W sin θ,  w′ = W cos θ\nInside if max(|x′|, |w′|) ≤ scale\n\nProbes: W offsets −1.2 / +1.2\nScale %.2f · angle %.1f°\nContact A: %s · B: %s\nRotation preserves physical size.\nPhysics: full 4D swept boxes." % [world.box.scale,world.angle,"ON" if world.lamps[0] else "off","ON" if world.lamps.size()>1 and world.lamps[1] else "off"]

	if world.cell==3 and experience not in ["relay","projected_relay"]: technical.text="CONTACT GEOMETRY / XW\nActual W offsets: %s\nInverse-rotate probes into key space.\nInside if max(|x′|, |w′|) ≤ scale\nScale %.2f · angle %.1f°\nLit contacts: %s\nRotation preserves size." % [str(world.contact_probes()),world.box.scale,world.angle,str(world.lamps)]
	if world.cell==3 and experience=="pip": technical.text="MOVING 4D CUBE / XZW slice\nCube hidden Y: %.2f\nCycle: %.1f / 10 s\nQ: full cube, path and receiver\nLeft click: pulse at alignment\nProjection: HI → 4D → HI" % [world.box.position.y,world.courier_phase()]
	if experience=="projected_relay": technical.text="4D MATERIAL ROUTES\nRoute A continuous: %s\nRoute B continuous: %s\nRoute C continuous: %s\nSelected: %s\nFirst partition: %s\nMoving receiver: %s\nPatterns use source X/Y/Z/W coordinates." % [str(world.Routes.continuous(0)),str(world.Routes.continuous(1)),str(world.Routes.continuous(2)),str(world.selected_route),"OPEN" if world.projection_latched else "closed","LIVE" if world.pulse_ready() else "waiting"]


func _physics_process(dt:float)->void:
	if not paused and not specimen.visible and get_window().has_focus():
		if view.preview_enabled and view.preview_target_mode>=0:
			view.advance_frame_preview(dt)
			if experience=="projected_relay" and not world.projection_latched and view.preview_target_mode==1:
				# Keep the W separation visible while the player reads the three routes.
				view.preview_turn=1.0; view.preview_progress=1.0
		if world.transitioning:
			world.advance_transition(dt); jumping=false
			if view.preview_enabled and not world.transitioning and view.preview_target_mode<0:
				view.begin_frame_preview(world,(world.frame.mode+1)%4)
		elif not view.survey:
			var local:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
			if not Input.is_physical_key_pressed(KEY_W): sprint.release()
			if experience in ["pip","projected_relay"]: world.echo_active=view.preview_enabled
			world.step(view.movement(local),jumping,dt,view.forward(),sprint.active); jumping=false
			var turn:=float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
			if turn!=0 and experience!="projected_relay": world.turn(turn*45*dt)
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
		if k==KEY_Q and experience in ["pip","projected_relay"]:
			if world.transitioning and not view.preview_enabled: return
			if view.survey: toggle_survey()
			view.preview_enabled=not view.preview_enabled
			if view.preview_enabled:
				view.begin_frame_preview(world,2 if experience=="projected_relay" and world.courier_started and not world.w_locked and world.frame.mode==1 else 0 if world.courier_started and world.frame.mode==1 else (world.frame.mode+1)%4)
				if experience=="projected_relay" and not world.projection_latched and view.preview_target_mode==1:
					view.preview_turn=1.0; view.preview_progress=1.0
			return
		if view.preview_enabled:
			if k==KEY_ENTER:
				if view.preview_target_mode>=0 and commit_frame(view.preview_target_mode): view.preview_enabled=false
				return
			if k==KEY_TAB:
				if not world.transitioning: view.begin_frame_preview(world,(view.preview_target_mode+1)%4)
				return
		match k:
			KEY_COMMA:
				if experience=="pip" and help_depth>0: review_card(-1)
			KEY_PERIOD:
				if experience=="pip" and help_depth>0: review_card(1)
			KEY_F8:
				if presentation_mode: clean=not clean
			KEY_M: math_visible=not math_visible
			KEY_H:
				help_depth=0 if experience=="pip" and help_depth>0 else 2 if experience=="pip" else (help_depth+1)%4
				if experience=="pip": reviewed_card=-1
				hints=help_depth>0 and presentation_mode
			KEY_C: material_target=1.0-material_target
			KEY_O: world.transition_duration=2.6 if world.transition_duration<1 and world.transition_duration>0 else 0.0 if world.transition_duration>1 else 0.9; world.message="Transition duration %.1f s (normal / slow / instant)" % world.transition_duration
			KEY_F:
				toggle_survey()
			KEY_X: view.xray=not view.xray
			KEY_B: world.recover(); jumping=false; sprint.reset()
			KEY_R: restart()
			KEY_1,KEY_2,KEY_3,KEY_4:
				commit_frame(k-KEY_1)
			KEY_T,KEY_G:
				if not view.survey: world.interact(world.Grip.Hold.CARRY if k==KEY_T else world.Grip.Hold.RESIZE,view.forward())
			KEY_U:
				if not view.survey and not world.transitioning: world.unseat()
			KEY_SPACE:
				if not view.survey and not world.transitioning: jumping=true
	if event is InputEventKey and event.physical_keycode==KEY_W and not event.echo:
		if event.pressed and not paused and not view.survey and not specimen.visible and not world.transitioning: sprint.press(Time.get_ticks_msec())
		else: sprint.release()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and experience in ["pip","projected_relay"] and view.preview_enabled and not paused and world.courier_started:
		world.phase_pulse(view.phase_pulse_hit(world))
		show_pip_toast(world.message)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and experience=="projected_relay" and view.preview_enabled and not paused and not world.projection_latched:
		world.select_route(view.route_hit(world))
		show_pip_toast(world.message)
		return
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
