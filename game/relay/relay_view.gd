extends Node3D
const Hull = preload("res://scripts/rendering/solid_hull_renderer.gd")
const Shape = preload("res://scripts/core/geometry/generators/tesseract.gd")
const Slice = preload("res://hybrid/imported/scripts/core/math/slice_4d.gd")
const Transform = preload("res://scripts/core/math/transform_4d.gd")
var camera := Camera3D.new()
var geometry := Node3D.new()
var cargo := Hull.new()
var marker: MeshInstance3D
var yaw := -PI/2
var pitch := 0.0
var orbit_yaw := -0.8
var orbit_pitch := 0.55
var zoom := 27.0
var survey := false
var xray := true
var revision := ""
var materials := {}
var shape := Shape.new()
var conductor_material := ShaderMaterial.new()
const ConductorTexture = preload("res://hybrid/missing_span/conductor.gdshader")
const MachineTexture = preload("res://hybrid/wall_grid.gdshader")
func _ready() -> void:
	add_child(geometry); add_child(cargo); add_child(camera)
	conductor_material.shader=ConductorTexture
	camera.near=0.04; camera.far=110
	var e := WorldEnvironment.new(); var env := Environment.new()
	env.background_mode=Environment.BG_COLOR; env.background_color=Color("101a25")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color("bcd5e9"); env.ambient_light_energy=0.8
	e.environment=env; add_child(e)
	var light := DirectionalLight3D.new(); light.rotation_degrees=Vector3(-55,-25,0); light.light_energy=1.0; add_child(light)
	marker=box(self,Vector3.ZERO,Vector3(0.56,1.7,0.56),Color("66ddd9"),true)
func box(parent: Node, p: Vector3, size: Vector3, color: Color, glow := false, industrial := false) -> MeshInstance3D:
	var node := MeshInstance3D.new(); var mesh := BoxMesh.new(); mesh.size=size.max(Vector3.ONE*0.002); node.mesh=mesh; node.position=p
	var key := str(color)+str(glow)+str(survey and xray)+str(industrial)
	if not materials.has(key):
		if not glow and not (survey and xray):
			var mat := ShaderMaterial.new()
			mat.shader=MachineTexture if industrial else preload("res://game/relay/stone.gdshader")
			mat.set_shader_parameter("wall_color" if industrial else "tint",color)
			materials[key]=mat
		else:
			var mat := StandardMaterial3D.new(); mat.albedo_color=color; mat.roughness=0.8
			if glow: mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			elif survey and xray: mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color.a=0.15
			materials[key]=mat
	node.material_override=materials[key]; parent.add_child(node); return node
func visible(world: RefCounted, low: Vector4, high: Vector4) -> bool:
	var h: int=world.frame.hidden()
	return world.player[h]>=low[h] and world.player[h]<=high[h]
func box4(world: RefCounted, low: Vector4, high: Vector4, color: Color, glow := false, industrial := false) -> void:
	if not visible(world,low,high): return
	var a: Vector3=world.frame.to_view(low); var b: Vector3=world.frame.to_view(high)
	box(geometry,(a+b)*0.5,b-a,color,glow,industrial)
func sign4(world: RefCounted, text: String, point: Vector4, color: Color) -> void:
	if not visible(world,point-Vector4.ONE,point+Vector4.ONE): return
	var label := Label3D.new(); label.text=text; label.position=world.frame.to_view(point)
	label.font_size=26; label.pixel_size=0.008; label.outline_size=3; label.modulate=color; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	geometry.add_child(label)
func rebuild(world: RefCounted) -> void:
	for child in geometry.get_children(): geometry.remove_child(child); child.queue_free()
	for wall in world.physical_walls():
		if wall.high.x<world.player.x-22 or wall.low.x>world.player.x+26: continue
		if survey and wall.role=="ceiling": continue
		var colors := [Color("425f76"),Color("487a7c"),Color("a37f49"),Color("7986a0")]
		var section: int=world.section if wall.cell<0 else clampi(int(wall.cell/3),0,3)
		var color: Color=colors[section]
		if wall.role.ends_with("gate"): color=Color("c76c59")
		if wall.role=="floor": color=color.darkened(0.15)
		box4(world,wall.low,wall.high,color,false,wall.role=="machine" or wall.role.ends_with("gate"))
	for i in range(maxi(0,world.cell-1),mini(12,world.cell+2)):
		var end: Vector4=world.Layout.anchor(i+1)
		var start: Vector4=world.Layout.anchor(i)
		var route := start+Vector4(2,0,0.035,0)
		var next := route; next.y=end.y; cable(world,route,next); route=next
		next.w=end.w; cable(world,route,next); route=next
		if i in [2,5,8]:
			next[3 if i==2 else 1]=-2.4; cable(world,route,next); route=next
		# Copper traces climb each stair in world coordinates and turn around
		# service machinery. They do not participate in collision or switching.
		for j in range(8):
			var x0: float=start.x+(0.0 if j==0 else 4.0+(j-1)*1.35)
			var x1: float=start.x+(4.0+j*1.35 if j<7 else world.Layout.LENGTH)
			var h: float=lerpf(start.z,end.z,clampf(float(j)/6.0,0,1))+0.035
			var r0:=Vector4(maxf(start.x+2,x0),route.y,h,route.w)
			var r1:=Vector4(minf(start.x+13.2,x1),route.y,h,route.w)
			if r1.x>r0.x: cable(world,r0,r1)
		var finish:=Vector4(start.x+13.2,route.y,end.z+0.035,route.w)
		var aligned:=Vector4(start.x+13.2,end.y,end.z+0.035,end.w)
		cable(world,finish,aligned); cable(world,aligned,end+Vector4(0,0,0.035,0))
		var color := Color("64dcd1")
		# Aperture rails are physical-coordinate landmarks, never switch authorization.
		for side in [-1,1]:
			var radius:float=0.75 if i==4 else world.Layout.DOOR_RADIUS
			var p := end+Vector4(-0.24,side*radius,1.65,0)
			box4(world,p-Vector4(0.035,0.035,1.65,world.Layout.DOOR_RADIUS),p+Vector4(0.035,0.035,1.65,world.Layout.DOOR_RADIUS),color,true)
		sign4(world,"%02d / %s\nY %.0f · W %.0f" % [i+1,world.Layout.BEATS[i],end.y,end.w],end+Vector4(-0.28,0,3.7,0),color)
	sign4(world,"COPPER KEY\nAim + T: carry / put down\nAim + G: resize / commit",Vector4(57,4,7.0,4),Color("e9b66c"))
	for item in [{"p":world.PLATE,"name":"SERVICE PLATE · REUSABLE","color":Color("6ce6a3") if world.plate_on else Color("b48ee8")},{"p":world.CRADLE,"name":"XW CONTACT WHEEL","color":Color("e9b66c")}]:
		var p: Vector4=item.p
		box4(world,p-Vector4(1.4,1.3,0.95,1.3),p+Vector4(1.4,1.3,-0.88,1.3),item.color,true)
		sign4(world,item.name,p+Vector4(0,0,2.3,0),item.color)
	for j in range(2):
		var p: Vector4=world.CRADLE+Vector4(0,0,0,-1.2 if j==0 else 1.2)
		box4(world,p-Vector4.ONE*0.1,p+Vector4.ONE*0.1,Color("6aef9b") if world.lamps[j] else Color("ff805d"),true)
func cable(world: RefCounted, a: Vector4, b: Vector4) -> void:
	var width:=Vector4(0.12,0.12,0.018,0.12)
	box4(world,a.min(b)-width,a.max(b)+width,Color("d39b57"),true)
func sync(world: RefCounted) -> void:
	var key := "%d/%d/%d/%s/%s" % [world.cell,world.frame.mode,world.revision,str(survey),str(xray)] + str(world.player[world.frame.hidden()])
	if key!=revision: revision=key; rebuild(world)
	var pose := Transform.new(); pose.position=world.box.position; pose.scale=Vector4.ONE*world.box.scale; pose.angles[2]=world.angle
	var normal := Vector4.ZERO; normal[world.frame.hidden()]=1
	var rows: Array[Vector4]=[]
	for axis in world.frame.axes():
		var row := Vector4.ZERO; row[axis]=1; rows.append(row)
	var points:=Slice.intersect(pose.transform_vertices(shape.vertices),shape.edges,normal,world.player[world.frame.hidden()],rows)
	cargo.visible=not points.is_empty()
	if cargo.visible:
		cargo.render({"visible":true,"color":Color("e5a75d"),"show_edges":true},points)
		conductor_material.set_shader_parameter("center",world.frame.to_view(world.box.position))
		conductor_material.set_shader_parameter("size_factor",maxf(world.box.scale,0.001))
		cargo.surface.material_override=conductor_material
	marker.visible=survey; marker.position=world.frame.to_view(world.player)
	if survey:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL; camera.size=zoom
		var center: Vector3=world.frame.to_view(world.player)
		camera.position=center+Vector3(sin(orbit_yaw)*cos(orbit_pitch),sin(orbit_pitch),cos(orbit_yaw)*cos(orbit_pitch))*35
		camera.look_at(center)
	else:
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE; camera.fov=80
		camera.position=world.frame.to_view(world.eye()); camera.rotation=Vector3(pitch,yaw,0)
func forward() -> Vector3: return Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
func movement(local: Vector3) -> Vector3: return Basis(Vector3.UP,yaw)*local
func look(delta: Vector2) -> void:
	yaw=wrapf(yaw-delta.x*0.0022,-PI,PI); pitch=clampf(pitch-delta.y*0.0022,-1.45,1.45)
