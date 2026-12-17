extends Control
## The XW square through the center of the tesseract, using the actual plane angle.
var angle:=0.0

func _draw()->void:
	var font:=ThemeDB.fallback_font
	var center:=size*Vector2(0.5,0.46)
	var unit:=minf(size.x,size.y)*0.23
	var gold:=Color("e3ad64")
	var cyan:=Color("62dbd2")
	draw_rect(Rect2(Vector2(0,32),Vector2(size.x,size.y-32)),Color("101a28"))
	draw_string(font,Vector2(14,24),"XW PLANE · ONE SQUARE",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("dceaf4"))
	draw_line(center-Vector2(unit*1.62,0),center+Vector2(unit*1.62,0),cyan,2,true)
	draw_line(center-Vector2(0,unit*1.62),center+Vector2(0,unit*1.62),Color("e1b2ff"),1.5,true)
	draw_string(font,center+Vector2(unit*1.45,-8),"X",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("ff9c8c"))
	draw_string(font,center-Vector2(12,unit*1.65),"W",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e1b2ff"))
	var corners:=PackedVector2Array()
	var intersections:Array[float]=[]
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		corners.append(v.rotated(deg_to_rad(angle)))
	var screen:=PackedVector2Array()
	for v in corners: screen.append(center+Vector2(v.x,-v.y)*unit)
	draw_colored_polygon(screen,Color(0.86,0.65,0.36,0.25))
	screen.append(screen[0]); draw_polyline(screen,gold,3,true)
	draw_circle(screen[2],5,gold)
	for i in range(4):
		var a:=corners[i]; var b:=corners[(i+1)%4]
		if absf(a.y)<0.0001: intersections.append(a.x)
		elif a.y*b.y<0: intersections.append(lerpf(a.x,b.x,-a.y/(b.y-a.y)))
	if intersections.size()>=2:
		draw_line(center+Vector2(intersections.min()*unit,0),center+Vector2(intersections.max()*unit,0),cyan,6,true)
	draw_string(font,Vector2(12,size.y-42),"Cyan: part at W = 0",HORIZONTAL_ALIGNMENT_LEFT,-1,15,cyan)
	draw_string(font,Vector2(12,size.y-19),"Gold: whole square",HORIZONTAL_ALIGNMENT_LEFT,-1,15,gold)
