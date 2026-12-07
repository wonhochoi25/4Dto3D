extends Control
## Cross-section is not full-volume clearance: display both plane and cargo interval.
var world:RefCounted
func _draw()->void:
	if world==null: return
	var font:=ThemeDB.fallback_font
	var bg:=StyleBoxFlat.new(); bg.bg_color=Color(0.025,0.06,0.1,0.94); draw_style_box(bg,Rect2(Vector2.ZERO,size))
	if world.transitioning:
		draw_string(font,Vector2(16,28),"ROTATING HYPERPLANE · see live normal with M",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("72ded4"))
		draw_string(font,Vector2(16,58),"Axis ruler resumes at the validated endpoint.",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("d4e6ef"))
		return
	var axis:int=world.frame.hidden()
	var limits:=Vector2(-3,9) if axis==3 else Vector2(-5,7) if axis==1 else Vector2(0,6) if axis==2 else Vector2(0,48)
	var name:String=world.Frame.AXIS_NAMES[axis]
	var low:float=0.85 if world.cell==0 else 0.4
	var high:float=5.15 if world.cell==0 else 5.6
	var y_band:=Vector2(-0.75,0.75) if world.cell==1 else Vector2(-2.6,2.6)
	if world.cell==2:
		var first:bool=world.player.x<29.0
		low=4.6 if first else 1.2; high=8.2 if first else 4.8
		y_band=Vector2(-4.3,-0.7) if first else Vector2(0.7,4.3)
	var opening:=Vector2(low,high) if axis==3 else y_band if axis==1 else Vector2(0,4.2) if axis==2 else Vector2(0,0)
	if world.has_method("ruler_data"):
		var data:Dictionary=world.ruler_data(); limits=data.limits; opening=data.opening
	var left:=18.0; var width:=size.x-36
	var y:=72.0
	draw_string(font,Vector2(16,25),"HIDDEN %s · cyan = slice · gold = full key extent" % name,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("d4e6ef"))
	draw_line(Vector2(left,y),Vector2(left+width,y),Color("6c899c"),2)
	if opening.x<opening.y:
		var a:=remap(opening.x,limits.x,limits.y,left,left+width); var b:=remap(opening.y,limits.x,limits.y,left,left+width)
		draw_rect(Rect2(a,y-14,b-a,28),Color(0.22,0.73,0.5,0.28))
		var half:float=world.box.half_extents()[axis]
		draw_string(font,Vector2(16,126),"Door band %.2f…%.2f · key center needs %.2f…%.2f" % [opening.x,opening.y,opening.x+half,opening.y-half],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("afc8d9"))
	else: draw_string(font,Vector2(16,126),"X is frozen in YZW; choose a frame containing X to advance.",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("afc8d9"))
	var center:float=world.box.position[axis]; var h:float=world.box.half_extents()[axis]
	var ka:=clampf(remap(center-h,limits.x,limits.y,left,left+width),left,left+width)
	var kb:=clampf(remap(center+h,limits.x,limits.y,left,left+width),left,left+width)
	draw_line(Vector2(ka,y+21),Vector2(kb,y+21),Color("efb66d"),5)
	var value:float=world.player[axis]
	var x:=clampf(remap(value,limits.x,limits.y,left,left+width),left,left+width)
	draw_line(Vector2(x,y-23),Vector2(x,y+30),Color("6af2e5"),3)
	draw_string(font,Vector2(16,48),"Slice %.2f · key center %.2f ± %.2f" % [value,center,h],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("d4e6ef"))
