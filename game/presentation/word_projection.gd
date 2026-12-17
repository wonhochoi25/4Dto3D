extends Control
## Two legible letterforms are the endpoints of one honest 4D wire projection.
var vertices:Array[Vector4]=[]
var edges:Array[Vector2i]=[]
var phase:=0.0
var loaded:=false
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	# At zero angle the XY coordinates spell HI. At 90° the negative ZW
	# coordinates spell 4D. Pairing strokes makes every intermediate image an
	# actual projection of the same fixed 4D vertices.
	var source:Array=[
		[Vector2(-2.1,-1),Vector2(-2.1,0)],
		[Vector2(-2.1,0),Vector2(-2.1,1)],
		[Vector2(-2.1,0),Vector2(-0.9,0)],
		[Vector2(-0.9,-1),Vector2(-0.9,0)],
		[Vector2(-0.9,0),Vector2(-0.9,1)],
		[Vector2(0.55,-1),Vector2(2.1,-1)],
		[Vector2(1.32,-1),Vector2(1.32,0)],
		[Vector2(1.32,0),Vector2(1.32,1)],
		[Vector2(0.55,1),Vector2(1.32,1)],
		[Vector2(1.32,1),Vector2(2.1,1)],
		[Vector2(1.32,-1),Vector2(1.32,1)]]
	var target:Array=[
		[Vector2(-1.05,-1),Vector2(-2.15,0.2)],
		[Vector2(-2.15,0.2),Vector2(-1.35,0.2)],
		[Vector2(-1.35,0.2),Vector2(-0.55,0.2)],
		[Vector2(-0.55,-1),Vector2(-0.55,0)],
		[Vector2(-0.55,0),Vector2(-0.55,1)],
		[Vector2(0.55,-1),Vector2(1.65,-1)],
		[Vector2(1.65,-1),Vector2(2.12,-0.55)],
		[Vector2(2.12,-0.55),Vector2(2.12,0.55)],
		[Vector2(2.12,0.55),Vector2(1.65,1)],
		[Vector2(1.65,1),Vector2(0.55,1)],
		[Vector2(0.55,-1),Vector2(0.55,1)]]
	for i in range(source.size()):
		for endpoint in range(2):
			var start:Vector2=source[i][endpoint]
			var finish:Vector2=target[i][endpoint]
			vertices.append(Vector4(start.x,start.y,-finish.x,-finish.y))
		edges.append(Vector2i(i*2,i*2+1))
	loaded=true
	queue_redraw()
func set_phase(value:float)->void:
	phase=value
	queue_redraw()
func projected_points()->Array[Vector2]:
	var result:Array[Vector2]=[]
	var angle:=deg_to_rad(45.0*(1.0-cos(TAU*phase/10.0)))
	var c:=cos(angle); var s:=sin(angle)
	for v in vertices:
		var x:=v.x*c-v.z*s
		var y:=v.y*c-v.w*s
		result.append(Vector2(x,y))
	return result
func _draw()->void:
	if not loaded: return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.025,0.055,0.08,0.88),true)
	draw_rect(Rect2(Vector2.ZERO,size),Color("64dec6"),false,2.0)
	draw_string(get_theme_default_font(),Vector2(12,21),"4D PROJECTION",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("7eccc1"))
	var points:=projected_points()
	var center:=Vector2.ZERO
	for p in points: center+=p
	center/=maxi(points.size(),1)
	var extent:=Vector2(0.1,0.1)
	for p in points: extent=extent.max((p-center).abs())
	var scale_factor:=minf((size.x-44.0)/(2.0*extent.x),(size.y-55.0)/(2.0*extent.y))
	var color:=Color("b0ffe0") if absf(phase-5.0)<0.65 else Color("ffdda0")
	for e in edges:
		if e.x<0 or e.y<0 or e.x>=points.size() or e.y>=points.size(): continue
		draw_line(size*0.5+Vector2(0,13)+(points[e.x]-center)*scale_factor,size*0.5+Vector2(0,13)+(points[e.y]-center)*scale_factor,color,2.5,true)
