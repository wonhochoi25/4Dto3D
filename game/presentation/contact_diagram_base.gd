extends Control
## The same scale and angle used by the physical XW contact test.
var world: RefCounted
var practice_display:=false
var practice_square:=false
func _draw() -> void:
	if world==null: return
	var font:=ThemeDB.fallback_font
	draw_style_box(_background(),Rect2(Vector2.ZERO,size))
	if practice_display:
		var scale_factor:=minf(size.x/290.0,size.y/270.0)
		draw_set_transform((size-Vector2(290,270)*scale_factor)*0.5,0,Vector2.ONE*scale_factor)
	var center:=Vector2(142,126)
	var unit:=51.0
	draw_string(font,Vector2(16,27),"TURN THE SQUARE" if practice_square else "CONTACT CROWN / XW",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("dceaf4"))
	var poly:=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		poly.append(center+v.rotated(deg_to_rad(world.angle))*world.box.scale*unit)
	draw_colored_polygon(poly,Color(0.9,0.59,0.25,0.28))
	poly.append(poly[0]); draw_polyline(poly,Color("e9b66c"),2,true)
	for i in range(world.contact_probes().size()):
		draw_circle(center+Vector2(0,float(world.contact_probes()[i])*unit),6,Color("6aef9b") if world.lamps[i] else Color("ff805d"))
	draw_string(font,Vector2(16,226),"Scale %.2f   Angle %.0f°" % [world.box.scale,world.angle],HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("dceaf4"))
	draw_string(font,Vector2(16,249),"Drag the angle slider" if practice_square else "← / → rotate when docked",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("a8c3d4"))
func _background()->StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color(0.04,0.09,0.14,0.92); return s
