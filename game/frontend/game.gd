extends Node3D
const Options=preload("res://game/frontend/run_options.gd")
const Pip=preload("res://game/guidance/pip.gd")
const Save=preload("res://game/runtime/save_game.gd")
const Catalog=preload("res://game/levels/catalog.gd")
@export var experience:String="relay"
const View=preload("res://game/rendering/relay_view.gd")
const Specimen=preload("res://game/presentation/specimen.gd")
const PipSliceExercise=preload("res://game/presentation/pip_slice_exercise.gd")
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
var pip_slice_exercise:PipSliceExercise
var pip_slice_seen:=false
var pip_rotation:PanelContainer
var pip_rotation_offered:=false
var pip_axes:RichTextLabel
var pip_compass:Control
var pip_complete:PanelContainer
var pip_fit_panel:PanelContainer
var pip_courier_map:Control
var pip_fit_label:Label
var pip_size_bar:ProgressBar
var pip_opening_bar:ProgressBar
var pip_coordinate_origin:=Vector4.ZERO
var pip_coordinate_changed_at:=[0,0,0,0]
const PIP_AXIS_COLORS=["ff9c8c","8cd9ae","8dbdfd","e1b2ff"]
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
	if experience=="pip":
		preview_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		preview_label.offset_left=-430; preview_label.offset_right=-24; preview_label.offset_top=66; preview_label.offset_bottom=144
		preview_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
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
		pip_axes=RichTextLabel.new()
		root.add_child(pip_axes)
		pip_axes.position=Vector2(24,54)
		pip_axes.size=Vector2(780,78)
		pip_axes.bbcode_enabled=true
		pip_axes.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pip_axes.add_theme_font_size_override("normal_font_size",20)
		pip_coordinate_origin=world.player
		pip_compass=preload("res://game/presentation/pip_compass.gd").new()
		root.add_child(pip_compass); pip_compass.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		pip_compass.offset_left=24; pip_compass.offset_right=284; pip_compass.offset_top=-250; pip_compass.offset_bottom=-138
		pip_compass.mouse_filter=Control.MOUSE_FILTER_IGNORE; pip_compass.view=view
		pip_compass.hide()
		pip_fit_panel=PanelContainer.new(); root.add_child(pip_fit_panel)
		pip_fit_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		pip_fit_panel.offset_left=-344; pip_fit_panel.offset_right=-24; pip_fit_panel.offset_top=144
		pip_fit_panel.add_theme_stylebox_override("panel",panel_style())
		pip_fit_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var sizing:=VBoxContainer.new(); pip_fit_panel.add_child(sizing)
		label(sizing,"ACTUAL WIDTH IN Y",17)
		label(sizing,"Slot width 1.50",16)
		pip_opening_bar=make_width_bar(sizing,Color("80dcd5")); pip_opening_bar.value=1.5
		pip_fit_label=label(sizing,"",16); pip_fit_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; pip_fit_label.custom_minimum_size.x=260
		pip_size_bar=make_width_bar(sizing,Color("edba78"))
		pip_fit_panel.hide()
		pip_courier_map=preload("res://game/presentation/pip_courier_map.gd").new()
		root.add_child(pip_courier_map)
		pip_courier_map.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		pip_courier_map.offset_left=-384; pip_courier_map.offset_right=-24; pip_courier_map.offset_top=155; pip_courier_map.offset_bottom=380
		pip_courier_map.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pip_courier_map.hide()
		intro_panel=PanelContainer.new(); root.add_child(intro_panel); intro_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); intro_panel.offset_left=30; intro_panel.offset_right=540; intro_panel.offset_top=-330; intro_panel.offset_bottom=-30
		var intro_style:=panel_style(); intro_style.bg_color=Color(0.035,0.07,0.11,0.91); intro_style.border_color=Color("65ddc3"); intro_panel.add_theme_stylebox_override("panel",intro_style)
		var intro_content:=VBoxContainer.new(); intro_panel.add_child(intro_content); intro_content.add_theme_constant_override("separation",12)
		label(intro_content,"Learn with Pip",29)
		var invitation:=label(intro_content,"Hey! I'm Pip. We're going to explore a world with four spatial dimensions. Let's start with the three you already know.",21); invitation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label(intro_content,"WASD · move    Mouse · look    Space · jump",16)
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
		button(list,"Replay the slice experiment",open_pip_slice)
		button(list,"Practice object rotation",open_pip_rotation)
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
	button(list,"Recover current station (B)",func(): recover_station(); resume())
	button(list,"Restart route (R)",restart)
	button(list,"Technical lab",func(): leave_for("res://scenes/app.tscn"))
	if experience=="pip": next_level_button=button(list,"Continue to The Folded Relay",func(): leave_for(Catalog.SCENES.projected_relay))
	button(list,"Main menu",func(): leave_for("res://game/main.tscn"))
	label(list,"Built together: teammate Pip / Missing Span mechanics + Folded Relay runtime.\n4D transforms, slicing, materials and inspection share one rule set.",14)
	pip_panel=PanelContainer.new(); root.add_child(pip_panel); pip_panel.position=Vector2(24,140); pip_panel.size.x=740; pip_panel.add_theme_stylebox_override("panel",panel_style()); pip_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pip_panel.scale=Vector2.ONE*PIP_UI_SCALE
	var pip_content:=VBoxContainer.new(); pip_panel.add_child(pip_content)
	pip_label=label(pip_content,"",21); pip_label.custom_minimum_size.x=670; pip_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pip_toast_panel=PanelContainer.new(); root.add_child(pip_toast_panel); pip_toast_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); pip_toast_panel.offset_left=-424; pip_toast_panel.offset_right=-24; pip_toast_panel.offset_top=-120; pip_toast_panel.offset_bottom=-24; pip_toast_panel.add_theme_stylebox_override("panel",panel_style()); pip_toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	pip_toast_label=label(pip_toast_panel,"",17); pip_toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; pip_toast_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; pip_toast_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	specimen=Specimen.new(); root.add_child(specimen); specimen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); specimen.offset_left=60; specimen.offset_right=-60; specimen.offset_top=60; specimen.offset_bottom=-60
	button(specimen.controls,"Close specimen / V",toggle_specimen)
	specimen.hide()
	if experience=="pip":
		pip_slice_exercise=PipSliceExercise.new()
		root.add_child(pip_slice_exercise)
		pip_slice_exercise.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pip_slice_exercise.offset_left=72
		pip_slice_exercise.offset_right=-72
		pip_slice_exercise.offset_top=52
		pip_slice_exercise.offset_bottom=-52
		pip_slice_exercise.finished.connect(close_pip_slice)
		pip_slice_exercise.hide()
		pip_rotation=Specimen.new()
		pip_rotation.practice_mode=true
		root.add_child(pip_rotation)
		pip_rotation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pip_rotation.offset_left=60; pip_rotation.offset_right=-60; pip_rotation.offset_top=44; pip_rotation.offset_bottom=-44
		pip_rotation.practice_finished.connect(finish_pip_rotation)
		pip_rotation.hide()
		pip_complete=PanelContainer.new(); root.add_child(pip_complete)
		pip_complete.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		pip_complete.offset_left=-360; pip_complete.offset_right=360; pip_complete.offset_top=-205; pip_complete.offset_bottom=205
		pip_complete.add_theme_stylebox_override("panel",panel_style())
		var complete_content:=VBoxContainer.new(); complete_content.add_theme_constant_override("separation",14); pip_complete.add_child(complete_content)
		label(complete_content,"YOU'VE COMPLETED LEARN WITH PIP",24)
		var recap:=label(complete_content,"You can now move through hidden directions, choose a slice, carry and resize a tesseract, rotate it to reach contacts, and track objects using the Echo.",19)
		recap.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; recap.custom_minimum_size.x=630
		button(complete_content,"Continue to The Folded Relay",func(): leave_for(Catalog.SCENES.projected_relay))
		button(complete_content,"Bonus · The Missing Span",func(): leave_for(Catalog.SCENES.missing_span))
		button(complete_content,"Review lessons",toggle_menu)
		button(complete_content,"Replay tutorial",restart)
		pip_complete.hide()
	if Options.continue_saved:
		Options.continue_saved=false
		var state:=Save.read(save_path,world)
		if not state.is_empty():
			world.restore(state); world.remember(); world.message="Saved route restored."
			if experience=="pip":
				pip_slice_seen=world.player.x>=-5.5 or world.shifts>0
				pip_coordinate_origin=world.player
				resume()
		else:
			world.message="Save unavailable or incompatible; starting a new route."
			intro_active=experience=="pip"
	update_ui(); view.sync(world)
func resume()->void:
	intro_active=false
	paused=false; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey or exhibit_visible() or experience=="pip" and world.won else Input.MOUSE_MODE_CAPTURED
func make_width_bar(parent:Control,color:Color)->ProgressBar:
	var bar:=ProgressBar.new(); parent.add_child(bar)
	bar.max_value=2.1; bar.step=0.001; bar.show_percentage=false
	bar.custom_minimum_size.y=16; bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var fill:=StyleBoxFlat.new(); fill.bg_color=color; bar.add_theme_stylebox_override("fill",fill)
	var background:=StyleBoxFlat.new(); background.bg_color=Color("263d4b"); bar.add_theme_stylebox_override("background",background)
	return bar
func exhibit_visible()->bool:
	return specimen.visible or (pip_slice_exercise!=null and pip_slice_exercise.visible) or (pip_rotation!=null and pip_rotation.visible)
func open_pip_rotation()->void:
	if experience!="pip" or world.transitioning: return
	pip_rotation_offered=true; view.preview_enabled=false
	pip_rotation.reset_practice_stage(0); pip_rotation.show()
	jumping=false; sprint.reset(); resume(); update_ui()
func close_pip_rotation()->void:
	pip_rotation.hide(); resume(); update_ui()
func finish_pip_rotation()->void:
	world.pip_rotation_done=true
	if world.cell==2: world.remember()
	close_pip_rotation()
func offer_pip_rotation()->void:
	if experience=="pip" and guide_enabled and not world.pip_rotation_done and not pip_rotation_offered and not paused and not exhibit_visible() and not view.survey and not world.transitioning and world.cell==2: open_pip_rotation()
func open_pip_slice()->void:
	if experience!="pip" or world.transitioning: return
	pip_slice_seen=true
	view.preview_enabled=false
	pip_slice_exercise.reset()
	pip_slice_exercise.show()
	jumping=false; sprint.reset(); resume(); update_ui()
func close_pip_slice()->void:
	pip_slice_exercise.hide()
	resume(); update_ui()
func offer_pip_slice()->void:
	if experience=="pip" and guide_enabled and not pip_slice_seen and not paused and not exhibit_visible() and not view.survey and not view.preview_enabled and not world.transitioning and world.cell==0 and world.player.x>=-5.5 and world.player.w<1.0 and world.frame.mode==0:
		open_pip_slice()
func toggle_menu()->void:
	if intro_active:
		intro_active=false; paused=true
	else: paused=not paused
	jumping=false; sprint.reset()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or view.survey or experience=="pip" and world.won else Input.MOUSE_MODE_CAPTURED
func restart()->void:
	reviewed_card=-1
	pip_observed_state={}; pip_toast_text=""
	world=Catalog.create(experience); view.revision=""; view.yaw=-PI/2; view.pitch=0; view.survey=false; view.preview_enabled=false; specimen.hide()
	if experience=="pip":
		pip_slice_seen=false
		pip_rotation_offered=false; pip_rotation.hide()
		pip_slice_exercise.hide()
		pip_coordinate_origin=world.player
		pip_coordinate_changed_at=[0,0,0,0]
		intro_active=true; paused=true; Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	else: resume()
func load_bookmark(station:int)->void:
	if not presentation_mode or not world.supports_presets: return
	world.bookmark(station); view.revision=""; view.yaw=-PI/2; view.pitch=0; view.survey=false; specimen.hide(); resume()
func toggle_survey()->void:
	if paused or exhibit_visible(): return
	view.preview_enabled=false
	view.survey=not view.survey; jumping=false; sprint.reset(); orbiting=false
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if view.survey else Input.MOUSE_MODE_CAPTURED
func toggle_specimen()->void:
	if world.transitioning or (pip_slice_exercise!=null and pip_slice_exercise.visible) or (pip_rotation!=null and pip_rotation.visible): return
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

func recover_station()->void:
	world.recover(); jumping=false; sprint.reset()
	if experience=="pip":
		reviewed_card=-1; help_depth=0
		view.preview_enabled=false
		update_pip_feedback()
		show_pip_toast("Recovered the last checkpoint.")

func use_grip(action:int)->void:
	var before:int=world.grip.hold
	var previous_message:String=world.message
	world.interact(action,view.forward())
	if experience=="pip" and not world.transitioning:
		update_pip_feedback()
		# A failed pickup or rejected release gets its immediate feedback even
		# though the primary teaching card remains on the required action.
		if before==world.grip.hold and before!=action and not world.won:
			show_pip_toast(world.message)
		elif before==action and world.message!=previous_message and (world.grip.hold==before or world.message.begins_with("No handoff") or world.cell==4 and not world.won):
			show_pip_toast(world.message)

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
	var state:Dictionary={"cell":world.cell,"frame":world.frame.mode,"hold":world.grip.hold,"docked":world.docked,"powered":world.circuit_on,"instruction":world.pip_text(0)}
	if pip_observed_state.is_empty():
		pip_observed_state=state
		return
	if state.instruction!=pip_observed_state.instruction:
		pip_toast_until=0
		if reviewed_card<0: help_depth=0
	if state.frame!=pip_observed_state.frame and not world.transitioning:
		show_pip_toast("Frame changed. Your four coordinates stayed fixed.")
	elif state.hold==world.Grip.Hold.RELEASED and pip_observed_state.hold==world.Grip.Hold.RESIZE:
		show_pip_toast("Size kept at %.2f." % world.box.scale)
	elif state.docked and not pip_observed_state.docked:
		show_pip_toast("Delivery pad accepted the cube.")
	pip_observed_state=state

func update_pip_axes()->void:
	var now:=Time.get_ticks_msec()
	var coordinates:=PackedStringArray()
	var visible_axes:=PackedStringArray()
	for i in range(4):
		if absf(world.player[i]-pip_coordinate_origin[i])>0.005:
			pip_coordinate_changed_at[i]=now
		var value:="%s %.2f" % [world.Frame.AXIS_NAMES[i],world.player[i]]
		if now-pip_coordinate_changed_at[i]<900 and pip_coordinate_changed_at[i]!=0:
			value="[b]"+value+"[/b]"
		coordinates.append("[color=#%s]%s[/color]" % [PIP_AXIS_COLORS[i],value])
		if i!=world.frame.hidden(): visible_axes.append("[color=#%s]%s[/color]" % [PIP_AXIS_COLORS[i],world.Frame.AXIS_NAMES[i]])
	pip_coordinate_origin=world.player
	var hidden:int=world.frame.hidden()
	var gravity_axis:int=world.frame.gravity
	var gravity_text:="[color=#%s][b]↓ −%s[/b][/color]" % [PIP_AXIS_COLORS[gravity_axis],world.Frame.AXIS_NAMES[gravity_axis]]
	var description:="Visible — %s    Hidden — [color=#%s]%s[/color]    Gravity %s" % [", ".join(visible_axes),PIP_AXIS_COLORS[hidden],world.Frame.AXIS_NAMES[hidden],gravity_text]
	if world.transitioning:
		description="Turning your slice · coordinates stay fixed"
		if world.pip_frame_lesson():
			var target_gravity:int=world.Frame.priority_axis(world.to_mode)
			var target_text:="[color=#%s][b]↓ −%s[/b][/color]" % [PIP_AXIS_COLORS[target_gravity],world.Frame.AXIS_NAMES[target_gravity]]
			description="Gravity %s → %s   ·   Turning slice" % [gravity_text,target_text]
	var frame_keys:=PackedStringArray()
	for i in range(4):
		var choice:="%d %s" % [i+1,world.Frame.MODES[i].name]
		frame_keys.append("[b][color=#ffffff]"+choice+"[/color][/b]" if i==world.frame.mode else "[color=#91a9b8]"+choice+"[/color]")
	pip_axes.text=description+"\n"+"     ".join(coordinates)+"\n[font_size=15]"+"    ".join(frame_keys)+"[/font_size]"

func pip_direction_text()->String:
	if view.preview_enabled or view.survey: return ""
	var target=world.pip_movement_target()
	if target==null: return ""
	var delta:Vector3=world.frame.to_view(target-world.player)
	delta.y=0
	if delta.length()<0.1: return ""
	var forward_amount:=delta.dot(view.movement(Vector3.FORWARD))
	var side_amount:=delta.dot(view.movement(Vector3.RIGHT))
	var control:="W · forward" if forward_amount>=0.0 else "S · back"
	if absf(side_amount)>absf(forward_amount): control="D · right" if side_amount>=0.0 else "A · left"
	return "\nMovement hint — "+control

func update_ui()->void:
	if experience=="pip" and view.preview_enabled and not world.transitioning and view.preview_progress>=0.8:
		world.pip_examined_echo(view.preview_target_mode)
	update_pip_feedback()
	var in_exhibit:=exhibit_visible()
	view.contact_hints=experience in ["relay","missing_span"] and not clean and not paused and not in_exhibit
	preview_label.visible=experience in ["pip","projected_relay"] and view.preview_enabled and not paused and not in_exhibit
	word_projection.visible=experience=="projected_relay" and world.courier_started and not paused and not in_exhibit and not clean
	if word_projection.visible: word_projection.set_phase(world.courier_phase())
	circuit_projection.visible=experience=="projected_relay" and world.courier_final and not paused and not in_exhibit and not clean
	if circuit_projection.visible: circuit_projection.world=world; circuit_projection.queue_redraw()
	if preview_label.visible and experience=="pip":
		preview_label.text="4D ECHO · %s → %s · %.0f%% preview\nMouse left: toward target · right: toward live\nTab · axes   Enter · enter selected axes   Q · close" % [world.Frame.MODES[world.frame.mode].name,view.preview_direction_name(world),view.preview_progress*100.0]
	elif preview_label.visible:
		preview_label.text="4D ECHO · XZW\nFollow the pulses through W. Aim at a glowing letter and click.\nTab · other axes   Q · close" if not world.projection_latched and view.preview_target_mode==1 else "4D ECHO · %s\nMouse · turn ghost   Tab · choose axes\nEnter · enter selected axes   Q · close%s" % [view.preview_direction_name(world),"   Left click · lock W" if world.courier_started and not world.w_locked else "   Left click · phase pulse" if world.courier_started else "   Left click · choose continuous route" if not world.projection_latched else ""]
	ruler.world=world; ruler.visible=view.survey and not paused and not in_exhibit and not clean; ruler.queue_redraw()
	mode_button.text="Mode: %s · switch to %s" % ["Presentation" if presentation_mode else "Guided play","Guided play" if presentation_mode else "Presentation"]
	pip_button.text="Pip commentary: "+("On" if guide_enabled else "Off")
	preset_panel.visible=presentation_mode and world.supports_presets
	if experience=="pip": next_level_button.visible=world.won
	menu_feedback.text=world.message
	pip_panel.visible=guide_enabled and not paused and not in_exhibit and not clean
	if experience=="pip":
		var complete_now:bool=world.won and not paused and not in_exhibit
		if complete_now and not pip_complete.visible: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
		pip_complete.visible=complete_now
		if view.preview_enabled and not world.transitioning and reviewed_card<0:
			pip_label.text="PIP / "+world.pip_preview_text(view.preview_target_mode)
			if help_depth>0:
				pip_label.text+="\n"+world.pip_echo_hint(view.preview_target_mode,help_depth)
			pip_label.text+="\nH · "+["hint","steps","close"][help_depth]
		elif help_depth==0: pip_label.text="PIP / "+Pip.brief(world)+"\nH · hint"
		elif reviewed_card>=0: pip_label.text="PIP / FIELD NOTE %d OF %d\n%s\n, / . browse · H close" % [reviewed_card+1,world.lesson_cards().size(),world.lesson_cards()[reviewed_card]]
		else: pip_label.text="PIP / "+Pip.text(world,help_depth)+"\n"+world.pip_hint_detail(help_depth)+pip_direction_text()+"\n, / . review · B restore checkpoint (you, cube, puzzle) · H "+("steps" if help_depth==1 else "close")
		pip_archive_label.text=world.lesson_cards()[reviewed_card if reviewed_card>=0 else world.current_lesson()]
	else:
		pip_label.text="PIP / "+Pip.text(world,help_depth)+"\n\nH · more help (%d / 4)" % (help_depth+1)
	pip_toast_panel.visible=experience in ["pip","projected_relay"] and guide_enabled and not paused and not in_exhibit and Time.get_ticks_msec()<pip_toast_until
	if pip_toast_panel.visible: pip_toast_label.text=pip_toast_text
	menu.visible=paused and not intro_active and not in_exhibit
	if experience=="pip": intro_panel.visible=paused and intro_active and not in_exhibit
	math_panel.visible=math_visible and not paused and not in_exhibit and not clean
	crown_diagram.world=world; crown_diagram.visible=experience in ["relay","missing_span"] and world.cell==3 and not paused and not in_exhibit and not clean; crown_diagram.queue_redraw()
	header.visible=not clean and not paused and not in_exhibit; objective.visible=not clean and not paused and not in_exhibit and (experience not in ["pip","projected_relay"] or not guide_enabled); status.visible=not clean and not paused and not in_exhibit; cross.visible=not view.survey and not paused and not in_exhibit
	var frame_name:String=world.Frame.MODES[world.frame.mode].name
	if world.transitioning: frame_name="%s → %s · %.0f%%" % [world.Frame.MODES[world.from_mode].name,world.Frame.MODES[world.to_mode].name,world.transition_time*100]
	header.text="%s · %02d / %s\n%s · X %.2f Y %.2f Z %.2f W %.2f%s" % [world.title,world.cell+1,world.level_titles[world.cell],frame_name,world.player.x,world.player.y,world.player.z,world.player.w," · PRESENTER PRESET" if world.preset_used else ""]
	if experience=="pip":
		header.text="%s · %s" % [world.title,"FOUR FRAMES / GRAVITY" if world.pip_frame_lesson() else world.level_titles[world.cell]]
		pip_axes.visible=header.visible
		update_pip_axes()
		pip_compass.world=world
		pip_compass.visible=header.visible and guide_enabled and not view.survey and not world.transitioning and not view.preview_enabled and not world.won
		if pip_compass.visible: pip_compass.queue_redraw()
		pip_fit_panel.visible=header.visible and not view.preview_enabled and (world.cell==1 and not world.pip_frame_lesson() or world.cell==4 and world.player.w<world.Layout.PIP_FINAL_SLOT)
		pip_courier_map.world=world
		pip_courier_map.visible=header.visible and guide_enabled and world.cell==3 and world.frame.mode==1 and not world.circuit_on
		if pip_courier_map.visible: pip_courier_map.queue_redraw()
		if pip_fit_panel.visible:
			pip_size_bar.value=world.box.half_extents().y*2.0
			var fill:=pip_size_bar.get_theme_stylebox("fill") as StyleBoxFlat
			fill.bg_color=Color("72f5a3") if world.pip_size_ready() else Color("edba78")
			pip_fit_label.text="Cube width %.2f · size %.2f\n1.00 = original width 2.00\n%s" % [world.box.half_extents().y*2.0,world.box.scale,world.fit_feedback().replace("SLOT · ","")]
	objective.text="NEXT / "+(next_action() if presentation_mode else Pip.goal(world))+"\n\n"+fit_message()
	if hints and experience=="relay": objective.text+="\n\nT preserves size; G changes real scale. Put down the current grip before taking the other.\nV: compare geometry · C: appearance only · F: inspection · B: local recovery.\nOptional wall-gravity alcove: set the key down, reach X≈27.3 / Y≈4, press 3, then 1 to return."
	var hold:String=["Hands free","G: resizing / G commits","T: carrying / T puts down"][world.grip.hold]
	status.text="KEY SIZE %.2f · %s\n%s" % [world.box.scale,hold,world.message] if experience=="pip" else "KEY SIZE %.2f · %s · %s\n%s\nF inspect · V specimen · C materials · M math · H steps · O transition speed · P menu\n%s" % [world.box.scale,hold,"PHYSICS PAUSED" if view.survey or paused or world.transitioning or specimen.visible else "FIRST PERSON",world.message,"PRESET ACTIVE" if world.preset_used else "CONTINUOUS ROUTE · %.0f s active play · %d shifts" % [world.elapsed,world.shifts]]
	if experience=="pip" and guide_enabled:
		status.text="" if world.cell==0 or world.pip_frame_lesson() else "KEY SIZE %.2f · %s" % [world.box.scale,hold]
	elif experience=="pip" and world.cell==0: status.text=world.message
	if experience=="pip" and world.grip.held!=null: status.text+="\nHeld cube is shown translucent so you can see the room."
	if experience=="projected_relay": status.text="COPPER CONDUCTOR · %s\n%s\nQ preview · Tab axes · click route / moving cube · H help" % ["MOVING THROUGH 4D" if world.courier_started and not world.circuit_on else "CIRCUIT LIVE" if world.circuit_on else "ON PEDESTAL",world.message]
	var b:Dictionary=world.basis()
	technical.text="LIVE 4D FRAME / M to hide\nVisible rows (X,Y,Z,W):\n%s\n%s\n%s\nHidden normal:\n%s\n\nn · (v − player) = 0\n4D linear rotation: 4×4\nAffine transform: 5×5\nLinear projection: 3×4\n\nSlice points: %d · triangles: %d\nCPU view update: %.2f ms\nFPS: %.0f\n\nTween: visual geometry only.\nSwept-box physics at endpoints.\nC: material blend %.2f" % [str(b.rows[0]),str(b.rows[1]),str(b.rows[2]),str(b.normal),view.slice_vertices,view.slice_triangles,view.last_cost_usec/1000.0,Engine.get_frames_per_second(),view.material_blend]
	if world.cell==3 and experience!="projected_relay":
		technical.text="CONTACT GEOMETRY / XW\nInverse-rotate each probe into key space:\nx′ = W sin θ,  w′ = W cos θ\nInside if max(|x′|, |w′|) ≤ scale\n\nProbes: W offsets −1.2 / +1.2\nScale %.2f · angle %.1f°\nContact A: %s · B: %s\nRotation preserves physical size.\nPhysics: full 4D swept boxes." % [world.box.scale,world.angle,"ON" if world.lamps[0] else "off","ON" if world.lamps.size()>1 and world.lamps[1] else "off"]

	if world.cell==3 and experience not in ["relay","projected_relay"]: technical.text="CONTACT GEOMETRY / XW\nActual W offsets: %s\nInverse-rotate probes into key space.\nInside if max(|x′|, |w′|) ≤ scale\nScale %.2f · angle %.1f°\nLit contacts: %s\nRotation preserves size." % [str(world.contact_probes()),world.box.scale,world.angle,str(world.lamps)]
	if world.cell==3 and experience=="pip": technical.text="4D COURIER / XZW slice\nHidden Y coordinate: %.2f\nCourier loop: %.1f / %.1f s\nSolid: intersection with current Y slice\nQ: projection of full 4D cube, pads and courier\nCube on pad: %s\nNo frame switch is needed here." % [world.courier_position().y,world.courier_phase(),world.COURIER_PERIOD,"yes" if world.docked else "no"]
	if experience=="projected_relay": technical.text="4D MATERIAL ROUTES\nRoute A continuous: %s\nRoute B continuous: %s\nRoute C continuous: %s\nSelected: %s\nFirst partition: %s\nMoving receiver: %s\nPatterns use source X/Y/Z/W coordinates." % [str(world.Routes.continuous(0)),str(world.Routes.continuous(1)),str(world.Routes.continuous(2)),str(world.selected_route),"OPEN" if world.projection_latched else "closed","LIVE" if world.pulse_ready() else "waiting"]


func _physics_process(dt:float)->void:
	if not paused and not exhibit_visible() and get_window().has_focus():
		if experience=="projected_relay" and view.preview_enabled and view.preview_target_mode>=0:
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
			if experience=="projected_relay": world.echo_active=view.preview_enabled
			world.step(view.movement(local),jumping,dt,view.forward(),sprint.active); jumping=false
			var turn:=float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
			if turn!=0 and experience!="projected_relay": world.turn(turn*45*dt)
			offer_pip_slice()
			offer_pip_rotation()
		view.material_blend=move_toward(view.material_blend,material_target,dt*0.8)
	view.sync(world); update_ui()
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k:int=event.physical_keycode
		if k==KEY_ESCAPE or k==KEY_P:
			if pip_slice_exercise!=null and pip_slice_exercise.visible: close_pip_slice()
			elif pip_rotation!=null and pip_rotation.visible: close_pip_rotation()
			elif specimen.visible: specimen.hide(); resume()
			else: toggle_menu()
			return
		if k>=KEY_F1 and k<=KEY_F4 and presentation_mode and world.supports_presets: load_bookmark(k-KEY_F1); return
		if k==KEY_V: toggle_specimen(); return
		if exhibit_visible(): return
		if paused:
			if k==KEY_ENTER: resume()
			return
		if k==KEY_Q and experience in ["pip","projected_relay"]:
			if world.transitioning and not view.preview_enabled: return
			if view.survey: toggle_survey()
			view.preview_enabled=not view.preview_enabled
			if view.preview_enabled:
				view.begin_frame_preview(world,2 if experience=="projected_relay" and world.courier_started and not world.w_locked and world.frame.mode==1 else 0 if experience=="pip" and world.cell==3 and world.frame.mode==1 else 0 if experience=="projected_relay" and world.courier_started and world.frame.mode==1 else (world.frame.mode+1)%4)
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
			KEY_ENTER:
				if experience=="pip" and world.start_courier(): update_ui()
			KEY_COMMA:
				if experience=="pip" and help_depth>0: review_card(-1)
			KEY_PERIOD:
				if experience=="pip" and help_depth>0: review_card(1)
			KEY_F8:
				if presentation_mode: clean=not clean
			KEY_M: math_visible=not math_visible
			KEY_H:
				help_depth=(0 if reviewed_card>=0 else (help_depth+1)%3) if experience=="pip" else (help_depth+1)%4
				if experience=="pip": reviewed_card=-1
				hints=help_depth>0 and presentation_mode
			KEY_C: material_target=1.0-material_target
			KEY_O: world.transition_duration=2.6 if world.transition_duration<1 and world.transition_duration>0 else 0.0 if world.transition_duration>1 else 0.9; world.message="Transition duration %.1f s (normal / slow / instant)" % world.transition_duration
			KEY_F:
				toggle_survey()
			KEY_X: view.xray=not view.xray
			KEY_B: recover_station()
			KEY_R: restart()
			KEY_1,KEY_2,KEY_3,KEY_4:
				commit_frame(k-KEY_1)
			KEY_T,KEY_G:
				if not view.survey: use_grip(world.Grip.Hold.CARRY if k==KEY_T else world.Grip.Hold.RESIZE)
			KEY_U:
				if not view.survey and not world.transitioning: world.unseat()
			KEY_SPACE:
				if not view.survey and not world.transitioning: jumping=true
	if event is InputEventKey and event.physical_keycode==KEY_W and not event.echo:
		if event.pressed and not paused and not view.survey and not exhibit_visible() and not world.transitioning: sprint.press(Time.get_ticks_msec())
		else: sprint.release()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and experience=="projected_relay" and view.preview_enabled and not paused and world.courier_started:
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
	if event is InputEventMouseMotion and not paused and not exhibit_visible():
		if view.survey and orbiting:
			view.orbit_yaw-=event.relative.x*0.006; view.orbit_pitch=clampf(view.orbit_pitch+event.relative.y*0.006,-1.45,1.45)
		elif not view.survey and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not world.transitioning:
			view.look(event.relative)
			if view.preview_enabled: view.turn_frame_preview(event.relative.x,experience=="projected_relay")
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
	reviewed_card=clampi(reviewed_card+direction,0,world.lesson_cards().size()-1)

func leave_for(scene:String)->void:
	if world.transitioning: world.cancel_transition()
	save_game()
	get_tree().change_scene_to_file(scene)
