extends Control
## A view of the two coordinates that change during the actual courier route.
var world:RefCounted

func point(x:float,y:float)->Vector2:
	return Vector2(42+remap(x,11.5,15.8,0,size.x-84),size.y-49-remap(y,-1.2,4.2,0,size.y-105))

func _draw()->void:
	if world==null: return
	var font:=ThemeDB.fallback_font
	var gold:=Color("ffc773")
	var green:=Color("8cd9ae")
	var pale:=Color("e0edf4")
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.04,0.09,0.15,0.94))
	draw_string(font,Vector2(14,25),"COURIER ROUTE · X AND Y",HORIZONTAL_ALIGNMENT_LEFT,-1,16,pale)
	# World X is horizontal and hidden Y is vertical on this map.
	var axis_color:=Color("93acbd")
	var axis_bottom:=size.y-32.0
	draw_line(Vector2(20,axis_bottom),Vector2(size.x-24,axis_bottom),axis_color,1.0,true)
	draw_line(Vector2(20,axis_bottom),Vector2(20,57),axis_color,1.0,true)
	draw_line(Vector2(20,57),Vector2(16,64),axis_color,1.0,true)
	draw_line(Vector2(20,57),Vector2(24,64),axis_color,1.0,true)
	draw_line(Vector2(size.x-24,axis_bottom),Vector2(size.x-31,axis_bottom-4),axis_color,1.0,true)
	draw_line(Vector2(size.x-24,axis_bottom),Vector2(size.x-31,axis_bottom+4),axis_color,1.0,true)
	draw_string(font,Vector2(7,65),"Y",HORIZONTAL_ALIGNMENT_LEFT,-1,13,green)
	draw_string(font,Vector2(size.x-19,axis_bottom+4),"X",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("ff9c8c"))
	for y:float in [0.0,world.COURIER_HIDDEN_Y]:
		var tick:=point(11.5,y).y
		draw_line(Vector2(16,tick),Vector2(24,tick),axis_color,1.0,true)
		draw_string(font,Vector2(26,tick+4),"0" if y==0.0 else "%.1f" % y,HORIZONTAL_ALIGNMENT_LEFT,-1,12,axis_color)
	var band_y:float=clampf(world.player.y,-1.2,4.2)
	var slice_left:=point(11.7,band_y)
	var slice_right:=point(15.6,band_y)
	draw_line(slice_left,slice_right,green,2.5,true)
	var samples:int=60 if world.pip_courier_examined else mini(60,int(world.courier_time/world.COURIER_PERIOD*60.0))
	for i in range(samples):
		var a:Vector4=world.courier_position_at(float(i)*world.COURIER_PERIOD/60.0)
		var b:Vector4=world.courier_position_at(float(i+1)*world.COURIER_PERIOD/60.0)
		draw_line(point(a.x,a.y),point(b.x,b.y),Color(0.95,0.70,0.35,0.8),3,true)
	for i in range(2):
		var pad:Vector4=world.courier_pad_position(i)
		var p:=point(pad.x,0)
		draw_circle(p,5,green if i==1 and world.pip_courier_arrived() else Color("bc9f75"))
		draw_string(font,p+Vector2(-15,20),"PAD A" if i==0 else "PAD B",HORIZONTAL_ALIGNMENT_LEFT,-1,14,pale)
	if world.pip_courier_examined:
		var receiver:=point(world.cradle_position.x,world.COURIER_HIDDEN_Y)
		draw_rect(Rect2(receiver-Vector2(5,5),Vector2(10,10)),green,false,2)
		draw_string(font,receiver+Vector2(-115,19),"Hidden receiver",HORIZONTAL_ALIGNMENT_LEFT,-1,14,green)
	var courier:Vector4=world.courier_position()
	var marker:=point(courier.x,courier.y)
	var in_slice:bool=absf(courier.y-world.player.y)<world.COURIER_HALF.y
	var top_left:=point(courier.x-world.COURIER_HALF.x,courier.y+world.COURIER_HALF.y)
	var bottom_right:=point(courier.x+world.COURIER_HALF.x,courier.y-world.COURIER_HALF.y)
	var body:=Rect2(top_left,bottom_right-top_left)
	draw_rect(body,Color(1.0,0.78,0.45,0.12))
	draw_rect(body,gold,false,1.5)
	if in_slice: draw_circle(marker,8,gold,true,-1,true)
	else: draw_arc(marker,8,0,TAU,32,gold,2.5,true)
	draw_string(font,Vector2(14,46),"Green line = your fixed Y position",HORIZONTAL_ALIGNMENT_LEFT,-1,14,green)
	draw_string(font,Vector2(14,size.y-9),"Your slice Y %.1f  ·  Courier Y %.1f  ·  %s" % [world.player.y,courier.y,"VISIBLE" if in_slice else "OUTSIDE"],HORIZONTAL_ALIGNMENT_LEFT,-1,14,pale)
