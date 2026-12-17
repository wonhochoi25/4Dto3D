extends PanelContainer
## Interactive analogy for a 3D sphere intersecting a 2D world.
signal finished

class Diagram extends Control:
	var offset:= -1.25
	var section_radius:float:
		get: return sqrt(maxf(0.0,1.0-offset*offset))

	func _draw()->void:
		# Reserve room for the complete sphere at either end of the slider.
		var radius:=minf(size.y*0.17,size.x*0.13)
		var left:=Vector2(size.x*0.25,size.y*0.51)
		var right:=Vector2(size.x*0.75,size.y*0.51)
		var font:=ThemeDB.fallback_font
		var teal:=Color("80e5d6")
		var gold:=Color("edba78")
		var muted:=Color("6b899b")
		var sphere:=left-Vector2(0,offset*radius)
		draw_circle(sphere,radius,Color(0.91,0.65,0.38,0.18),true,-1,true)
		draw_arc(sphere,radius,0,TAU,80,gold,2.5,true)
		draw_line(left-Vector2(radius*1.7,0),left+Vector2(radius*1.7,0),teal,3,true)
		draw_line(Vector2(size.x/2,15),Vector2(size.x/2,size.y-15),muted,1,true)
		if section_radius>0:
			var extent:=section_radius*radius
			draw_line(left-Vector2(extent,0),left+Vector2(extent,0),gold,7,true)
			draw_circle(right,extent,Color(0.91,0.65,0.38,0.25),true,-1,true)
			draw_arc(right,extent,0,TAU,80,gold,3,true)
		else:
			draw_string(font,right-Vector2(56,0),"Empty slice",HORIZONTAL_ALIGNMENT_LEFT,-1,20,muted)
		draw_string(font,Vector2(size.x*0.25-113,24),"Sphere and sheet (side view)",HORIZONTAL_ALIGNMENT_LEFT,-1,20,teal)
		draw_string(font,Vector2(size.x*0.75-113,24),"Cross-section on the sheet",HORIZONTAL_ALIGNMENT_LEFT,-1,20,teal)
		draw_string(font,left+Vector2(-radius*1.7,24),"Flat world",HORIZONTAL_ALIGNMENT_LEFT,-1,16,teal)
		draw_string(font,Vector2(size.x*0.75-87,size.y-17),"Radius %.2f" % section_radius,HORIZONTAL_ALIGNMENT_LEFT,-1,20,gold)

var diagram:=Diagram.new()
var slider:=HSlider.new()
var observation:Label
var continue_button:Button
var saw_intersection:=false
var saw_exit:=false

func _ready()->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("102131")
	style.border_color=Color("447b80")
	style.border_width_left=3
	style.set_content_margin_all(24)
	add_theme_stylebox_override("panel",style)
	var content:=VBoxContainer.new()
	content.add_theme_constant_override("separation",12)
	add_child(content)
	add_text(content,"PIP · 02 / A WORLD INSIDE A WORLD",26)
	add_text(content,"Imagine your whole world is a sheet of paper. You can move across it and see only what crosses it. Drag the sphere through the sheet using the slider.",22)
	diagram.custom_minimum_size=Vector2(0,320)
	diagram.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content.add_child(diagram)
	add_text(content,"Move the sphere through the sheet",18)
	slider.min_value=-1.25
	slider.max_value=1.25
	slider.step=0.01
	slider.custom_minimum_size.y=35
	slider.value_changed.connect(update_slice)
	content.add_child(slider)
	observation=add_text(content,"",20)
	observation.custom_minimum_size.y=72
	continue_button=Button.new()
	continue_button.custom_minimum_size.y=44
	continue_button.pressed.connect(func(): finished.emit())
	content.add_child(continue_button)
	reset()

func add_text(parent:Control,content:String,font_size:int)->Label:
	var text:=Label.new()
	text.text=content
	text.add_theme_font_size_override("font_size",font_size)
	text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(text)
	return text

func reset()->void:
	saw_intersection=false
	saw_exit=false
	slider.set_value_no_signal(-1.25)
	update_slice(slider.value)

func update_slice(value:float)->void:
	diagram.offset=value
	diagram.queue_redraw()
	if absf(value)<0.7: saw_intersection=true
	if saw_intersection and absf(value)>=1.0: saw_exit=true
	if diagram.section_radius>0:
		observation.text="The circle is the part of the sphere crossing the sheet. Move farther until it disappears."
	elif saw_exit:
		observation.text="The sphere still exists. Above and below the sheet is a third direction. Our world has a fourth direction, W, beyond X, Y and Z. XYZ is our 3D cross-section at one W position."
	else:
		observation.text="The sphere is outside the sheet. Slide it toward the sheet until a circle appears."
	continue_button.disabled=not saw_exit
	continue_button.text="Continue to the fourth dimension" if saw_exit else "Move past the sheet" if saw_intersection else "Move the sphere into the sheet"
