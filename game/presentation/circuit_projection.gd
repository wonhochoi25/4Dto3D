extends Control
## X/W projection of the conductor's real transformed copper trace.
var world:RefCounted

func _draw()->void:
	if world==null: return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.055,0.08,0.93),true)
	draw_rect(Rect2(Vector2.ZERO,size),Color("6be2ca"),false,2)
	var font:=get_theme_default_font()
	draw_string(font,Vector2(14,25),"COPPER PATH · X/W PROJECTION",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("a8e4db"))
	var center:=Vector2(size.x*0.5,size.y*0.56)
	var left:=center+Vector2(-105,0)
	var right:=center+Vector2(105,0)
	for socket in [left,right]:
		draw_arc(socket,10,0,TAU,24,Color("8fffd0"),3,true)
	var pair:Array[Vector4]=world.trace_endpoints()
	var origin:Vector4=world.cube_receiver_position() if world.courier_started else world.cradle_position
	var a:=center+Vector2((pair[0].x-origin.x)*92,(pair[0].w-origin.w)*72)
	var b:=center+Vector2((pair[1].x-origin.x)*92,(pair[1].w-origin.w)*72)
	var live:bool=world.circuit_on or world.pulse_ready() if world.courier_started else world.projection_latched
	var color:=Color("aaffd2") if live else Color("f6b75e")
	draw_line(a,b,color,5,true)
	draw_circle(a,6,color); draw_circle(b,6,color)
	var caption:="CONNECTED · exit open" if world.circuit_on else "LIVE · click the moving conductor" if live and world.courier_started else "LIVE · partition open" if world.projection_latched and not world.courier_started else "Connect both copper ends" if not world.courier_started else "Wait for both ends to align"
	draw_string(font,Vector2(14,size.y-13),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("dcebf1"))
