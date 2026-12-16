extends Control
## The laboratory's HI → 4D wire shape, projected from 4D geometry.
var vertices:Array[Vector4]=[]
var edges:Array[Vector2i]=[]
var phase:=0.0
var loaded:=false
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var source:=FileAccess.get_file_as_string("res://data/custom_shapes/hi_4d.json")
	# The lab asset contains a few trailing commas; normalize those before parsing.
	var comma:=RegEx.new(); comma.compile(",\\s*([\\]\\}])")
	source=comma.sub(source,"$1",true)
	var data=JSON.parse_string(source)
	if not data is Dictionary: return
	for point in data.vertices:
		if point.size()<3: return
		vertices.append(Vector4(point[0],point[1],point[2],point[3] if point.size()>3 else 0.0))
	for edge in data.edges: edges.append(Vector2i(edge[0],edge[1]))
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
