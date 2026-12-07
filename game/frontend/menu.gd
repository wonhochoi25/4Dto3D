extends Control
const Options=preload("res://game/frontend/run_options.gd")
const Catalog=preload("res://game/levels/catalog.gd")
func _ready()->void:
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	var background:=ColorRect.new(); add_child(background); background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); background.color=Color("0b1925")
	var center:=CenterContainer.new(); add_child(center); center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new(); center.add_child(panel); panel.custom_minimum_size=Vector2(820,0)
	var style:=StyleBoxFlat.new(); style.bg_color=Color("142938"); style.set_content_margin_all(24); style.border_color=Color("73d7cf"); style.border_width_left=4; panel.add_theme_stylebox_override("panel",style)
	var list:=VBoxContainer.new(); list.add_theme_constant_override("separation",10); panel.add_child(list)
	text(list,"FOUR DIMENSIONS / THREE JOURNEYS",30)
	text(list,"One rule set · three worlds · guided by Pip",18)
	experience(list,"Learn with Pip · guided tutorial","Follow the hidden doorway, resize a key, deliver it along W.","pip")
	experience(list,"The Folded Relay · main showcase","Explore the folded service loop and restore the contact crown.","relay")
	action(list,"Folded Relay · presentation mode",func(): start("presentation"))
	experience(list,"Bonus · The Missing Span","A compact shrink, carry, enlarge and bridge puzzle.","missing_span")
	action(list,"Technical lab / developer tools",func(): get_tree().change_scene_to_file("res://scenes/app.tscn"))
	text(list,"1 XYZ · 2 XZW · 3 XYW · 4 YZW / T carry · G resize\nF inspect · H Pip help · V specimen · M mathematics",15)
	text(list,"Teammate levels adapted from Survey School / Missing Span.\nShared team 4D core, interaction tools and Folded Relay presentation.",14)
	action(list,"Quit",func(): get_tree().quit())
func experience(parent:Node,title:String,description:String,id:String)->void:
	text(parent,description,16)
	var row:=HBoxContainer.new(); parent.add_child(row)
	var play:=action(row,title,func(): start("guided",false,id)); play.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var continued:=action(row,"Continue",func(): start("guided",true,id)); continued.disabled=not FileAccess.file_exists(Catalog.save_path(id))
func text(parent:Node,value:String,size:int)->void:
	var l:=Label.new(); parent.add_child(l); l.text=value; l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",Color("dcebf1"))
func action(parent:Node,value:String,callback:Callable)->Button:
	var b:=Button.new(); parent.add_child(b); b.text=value; b.custom_minimum_size.y=40; b.focus_mode=Control.FOCUS_NONE; b.pressed.connect(callback); return b
func start(mode:String,continued:=false,id:="relay")->void:
	Options.mode=mode; Options.continue_saved=continued; get_tree().change_scene_to_file(Catalog.SCENES[id])
func _unhandled_input(event:InputEvent)->void:
	if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ENTER: start("presentation")
