extends CanvasLayer

const Lessons = preload("res://levels/survey_school/lessons.gd")
const Field = preload("res://levels/survey_school/field.gd")
const Gallery = preload("res://levels/survey_school/gallery_view.gd")

class Ruler extends Control:
	var axis_name := "W"
	var tint := Color.WHITE
	var limits := Vector2.ZERO
	var landmark := Vector2.ZERO
	var landmark_name := ""
	var value := 0.0

	func _draw() -> void:
		if limits.x>=limits.y: return
		var font := get_theme_default_font()
		var width := size.x-32.0
		var left := 16.0
		var y := 56.0
		draw_string(font,Vector2(left,24),"%s fixed   ·   You %.2f" % [axis_name,value],HORIZONTAL_ALIGNMENT_LEFT,-1,17,tint)
		if landmark_name!="":
			var begin := left+inverse_lerp(limits.x,limits.y,landmark.x)*width
			var end := left+inverse_lerp(limits.x,limits.y,landmark.y)*width
			draw_rect(Rect2(begin,y-8,end-begin,16),Gallery.TEAL)
			draw_string(font,Vector2(left,103),"%s   %.2f to %.2f" % [landmark_name,landmark.x,landmark.y],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Gallery.TEAL)
		draw_line(Vector2(left,y),Vector2(left+width,y),tint,1)
		for tick in range(ceili(limits.x),floori(limits.y)+1):
			var x := left+inverse_lerp(limits.x,limits.y,tick)*width
			draw_line(Vector2(x,y+5),Vector2(x,y+10),tint)
			if tick%2==0: draw_string(font,Vector2(x-8,y+26),str(tick),HORIZONTAL_ALIGNMENT_LEFT,-1,13,tint)
		var point := left+clampf(inverse_lerp(limits.x,limits.y,value),0,1)*width
		draw_colored_polygon(PackedVector2Array([Vector2(point,y+3),Vector2(point-6,y-12),Vector2(point+6,y-12)]),Color.WHITE)

signal action(command: String)
var status := RichTextLabel.new()
var heading := Label.new()
var speech := Label.new()
var feedback := Label.new()
var cross := Label.new()
var back: Button
var next: Button
var advance: Button
var hint: Button
var shade := ColorRect.new()
var menu_items := VBoxContainer.new()
var menu_button: Button
var ruler_panel := PanelContainer.new()
var ruler := Ruler.new()

func button(parent: Node, caption: String, command: String) -> Button:
	var node := Button.new()
	node.text = caption
	node.focus_mode = Control.FOCUS_NONE
	parent.add_child(node)
	node.pressed.connect(func(): action.emit(command))
	return node

func skin() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101e2ef5")
	style.border_color = Gallery.TEAL
	style.border_width_left = 3
	for side in [SIDE_LEFT,SIDE_RIGHT]: style.set_content_margin(side,16)
	for side in [SIDE_TOP,SIDE_BOTTOM]: style.set_content_margin(side,10)
	return style

func _ready() -> void:
	layer = 8
	add_child(status)
	status.position = Vector2(18,14)
	status.size.x = 575
	status.fit_content = true
	status.scroll_active = false
	status.bbcode_enabled = true
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_stylebox_override("normal",skin())
	menu_button = button(self,"Menu   Esc","menu")
	menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	menu_button.offset_left = -130
	menu_button.offset_right = -18
	menu_button.offset_top = 14
	menu_button.offset_bottom = 48
	add_child(cross)
	cross.text = "+"
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cross.offset_left = -5
	cross.offset_top = -12
	var card := PanelContainer.new()
	add_child(card)
	card.add_theme_stylebox_override("panel",skin())
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_left = 18
	card.offset_right = 615
	card.offset_bottom = -16
	card.offset_top = -16
	var column := VBoxContainer.new()
	card.add_child(column)
	for label in [heading,speech,feedback]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
	heading.modulate = Gallery.TEAL
	speech.add_theme_font_size_override("font_size",20)
	feedback.modulate = Gallery.BRASS
	var row := HBoxContainer.new()
	column.add_child(row)
	back = button(row,"‹ Back   ,","back")
	next = button(row,"Next   .","next")
	hint = button(row,"Ask Pip   H","hint")
	advance = button(row,"Continue   Enter","continue")

	add_child(ruler_panel)
	ruler_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	ruler_panel.offset_left = -365
	ruler_panel.offset_top = 65
	ruler_panel.offset_right = -18
	ruler_panel.add_theme_stylebox_override("panel",skin())
	ruler_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ruler.custom_minimum_size.y = 111
	ruler_panel.add_child(ruler)
	ruler_panel.hide()

	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#091323f5")
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",skin())
	panel.custom_minimum_size.x = 480
	center.add_child(panel)
	menu_items.add_theme_constant_override("separation",10)
	panel.add_child(menu_items)
	shade.hide()

func display(beat: int, page: int, show_hint: bool, ready: bool, message: String) -> void:
	var entry: Array = Lessons.TASKS[page]
	heading.text = "PIP   /   %s" % entry[0]
	speech.text = entry[1]
	feedback.text = entry[2] if show_hint else message
	feedback.visible = feedback.text!=""
	back.disabled = page==0
	next.visible = page<beat
	advance.visible = page==beat
	advance.disabled = not ready
	hint.text = "Close hint   H" if show_hint else "Ask Pip   H"

func show_axes(field: Field, inspecting: bool, captured: bool) -> void:
	var frame: Dictionary = Field.Space.MODES[field.mode]
	var axis: int = frame.hidden
	var values := PackedStringArray()
	for i in range(4):
		var value := snappedf(field.player[i],0.01)
		values.append("[color=#%s]%s %.2f%s[/color]" % [
			Gallery.AXIS_PALETTE[i].to_html(false),Field.Space.AXIS_NAMES[i],value," fixed" if i==axis else ""])
	var readout: String = frame.name+"   "+ "    ".join(values)
	if not inspecting and not captured: readout += "\nClick to look and move"
	if field.grab.held != null:
		readout += "\n%s   ×%.2f" % ["Resize grip" if field.grab.hold==Field.Grab.Hold.RESIZE else "Carry grip",field.box.scale]
		if field.grab.hold==Field.Grab.Hold.RESIZE and field.fits():
			readout += "    [color=#6ff1ca]Fits the frame[/color]"
	if status.text != readout: status.text = readout
	cross.visible = not inspecting
	ruler_panel.visible = inspecting
	if not inspecting: return
	ruler.axis_name = Field.Space.AXIS_NAMES[axis]
	ruler.tint = Gallery.AXIS_PALETTE[axis]
	ruler.value = field.player[axis]
	ruler.limits = Vector2(Field.ROOM_LOW[axis],Field.ROOM_HIGH[axis])
	ruler.landmark_name = ""
	if axis==3 and field.player.x<Field.DOOR_LOW.x:
		ruler.landmark_name = "Doorway"
		ruler.landmark = field.doorway_band()
	elif axis==0 and field.progress>=Field.Beat.CARRY and not field.docked:
		ruler.landmark_name = "Switch landing"
		ruler.landmark = Vector2(Field.LANDING.x-0.45,Field.LANDING.x+0.45)
	ruler.queue_redraw()

func menu(title: String, detail: String, options: Array) -> void:
	for child in menu_items.get_children():
		menu_items.remove_child(child)
		child.queue_free()
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size",29)
	menu_items.add_child(label)
	if detail!="":
		var blurb := Label.new()
		blurb.custom_minimum_size.x = 440
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		blurb.text = detail
		menu_items.add_child(blurb)
	for item in options: button(menu_items,item[0],item[1])
	shade.show()
	menu_button.hide()

func close_menu() -> void:
	shade.hide()
	menu_button.show()
