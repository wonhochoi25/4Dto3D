extends Control
## Camera-relative compass for the live frame, using the same walking basis as WASD.
var world:RefCounted
var view:Node3D
const AXIS_COLORS=[Color("ff9c8c"),Color("8cd9ae"),Color("8dbdfd"),Color("e1b2ff")]

func camera_direction(direction:Vector4)->Vector2:
	var projected:Vector3=world.frame.to_view(direction)
	return Vector2(projected.dot(view.movement(Vector3.RIGHT)),-projected.dot(view.movement(Vector3.FORWARD)))

func _draw()->void:
	if world==null or view==null: return
	var font:=ThemeDB.fallback_font
	var center:=Vector2(64,65)
	var radius:=25.0
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.035,0.07,0.11,0.88))
	draw_string(font,Vector2(12,16),"WALKING DIRECTIONS",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("dceaf4"))
	draw_arc(center,radius,0,TAU,48,Color("526d7c"),1,true)
	draw_circle(center,3,Color.WHITE)
	for axis in world.frame.axes():
		if axis==world.frame.gravity: continue
		var direction:=Vector4.ZERO; direction[axis]=1.0
		var relative:=camera_direction(direction).normalized()
		var color:Color=AXIS_COLORS[axis]
		for sign_value:int in [-1,1]:
			var tip:Vector2=center+relative*radius*sign_value
			draw_line(center+relative*9*sign_value,tip,color,2,true)
			var label:="+" if sign_value==1 else "−"
			draw_string(font,center+relative*(radius+12)*sign_value-Vector2(8,-5),label+world.Frame.AXIS_NAMES[axis],HORIZONTAL_ALIGNMENT_LEFT,-1,13,color)
	# The direction arrow is an orientation cue, so it continues to help if a
	# landmark is outside the camera or if the player chooses a different path.
	var focus:Dictionary=world.pip_focus_target()
	if focus.is_empty(): return
	var bearing:=camera_direction(focus.point-world.player)
	if bearing.length()<0.05: return
	var arrow_center:=Vector2(168,58)
	var d:=bearing.normalized()
	var tip:=arrow_center+d*19
	var side:=Vector2(-d.y,d.x)*6
	draw_line(arrow_center-d*10,tip,Color("fff0af"),3,true)
	draw_colored_polygon(PackedVector2Array([tip,tip-d*9+side,tip-d*9-side]),Color("fff0af"))
	draw_string(font,Vector2(110,28),"LOOK" if focus.look else "TOWARD",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("abcad8"))
	draw_string(font,Vector2(110,95),focus.label,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("fff0af"))
