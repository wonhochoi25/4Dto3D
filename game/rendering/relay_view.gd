extends "res://game/runtime/slice_view.gd"
## Every room solid uses the same general hyperplane intersection as the key.
const FrameTween=preload("res://game/presentation/frame_tween.gd")
var surfaces:Array=[]
var destination_ghost:=Hull.new()
var contact_hints:=true
var contact_labels:Array[Label3D]=[]
var contact_dots:Array[MeshInstance3D]=[]
var contact_leaders:=MeshInstance3D.new()
var surface_materials:Dictionary={}
const Surface=preload("res://game/rendering/materials/surface.gdshader")
var material_blend:=1.0
var labels:Array[Label3D]=[]
var local_lights:Array[OmniLight3D]=[]
var fixture_emitters:Array=[]
var slice_vertices:=0
var slice_triangles:=0
var last_cost_usec:=0
func _ready()->void:
	super()
	add_child(destination_ghost)
	add_child(contact_leaders)
	var leader_material:=StandardMaterial3D.new(); leader_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; leader_material.albedo_color=Color("9adbd7"); leader_material.no_depth_test=true; contact_leaders.material_override=leader_material
	for i in range(2):
		var label:=Label3D.new(); label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.no_depth_test=true; label.font_size=24; label.pixel_size=0.0035; label.outline_size=6; add_child(label); contact_labels.append(label)
		var dot:=MeshInstance3D.new(); var sphere:=SphereMesh.new(); sphere.radius=0.045; sphere.height=0.09; dot.mesh=sphere
		var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test=true; dot.material_override=mat; add_child(dot); contact_dots.append(dot)
	conductor_material.shader=preload("res://game/rendering/materials/key.gdshader")
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.ambient_light_energy=0.48
			child.environment.ambient_light_color=Color("9dbbcf")
			child.environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
		if child is DirectionalLight3D:
			remove_child(child); child.queue_free()
	zoom=25
	for i in range(4):
		var light:=OmniLight3D.new(); light.light_color=Color("ffcd91") if i%2 else Color("8bcce2"); light.light_energy=1.8; light.omni_range=14; light.omni_attenuation=0.8; light.shadow_enabled=i in [1,3]; add_child(light); local_lights.append(light)
	for text in ["01 / THE MOVING SLICE\nV · compare slice / projection", "02 / SIZING BENCH\nNear wall → smaller · distant wall → larger", "03 / FOLDED SERVICE LOOP\nW out → W back · C blends materials", "04 / CONTACT CROWN\nEnlarge → dock → rotate"]:
		var label:=Label3D.new(); label.text=text; label.font_size=28; label.pixel_size=0.004; label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.modulate=Color("78e2d5"); add_child(label); labels.append(label)
func render_solid(index:int,low:Vector4,high:Vector4,color:Color,w:RefCounted,b:Dictionary,material:bool=false,kind:int=0)->void:
	while surfaces.size()<=index:
		var hull:=Hull.new(); add_child(hull); surfaces.append(hull)
	var node=surfaces[index]
	var vertices:Array[Vector4]=[]
	var center:Vector4=(low+high)*0.5; var half:Vector4=(high-low)*0.5
	for v in shape.vertices: vertices.append(center+v*half)
	var data:=Slice.intersect_with_material(vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	node.visible=not data.points.is_empty()
	if not node.visible: return
	# The reused ship shader uses Y-up material coordinates; world movement is Z-up.
	# This fixed permutation retains source 4D coordinates through every slice.
	var coordinates:=PackedVector4Array()
	for p in data.coordinates: coordinates.append(Vector4(p.x,p.z,p.y,p.w))
	var translucent:=survey and xray and kind!=5
	node.render({"visible":true,"color":color,"show_edges":false,"opacity":0.12 if translucent else 1.0},data.points,coordinates)
	var material_key:=str(color)+"/"+str(kind)
	if not surface_materials.has(material_key):
		var mat:=ShaderMaterial.new(); mat.shader=Surface; mat.set_shader_parameter("tint",color); mat.set_shader_parameter("surface_kind",float(kind)); mat.set_shader_parameter("blend_amount",material_blend); surface_materials[material_key]=mat
	node.surface.material_override=surface_materials[material_key] if not translucent else node.face_material
	slice_vertices+=data.points.size(); slice_triangles+=node.hull.get("triangles",[]).size()
func sync(w:RefCounted)->void:
	var started:=Time.get_ticks_usec()
	var b:Dictionary=w.basis()
	var key:=str(w.player)+str(w.frame.mode)+str(w.revision)+str(survey)+str(xray)+str(material_blend)
	if w.transitioning: key+=str(w.transition_time)
	if key!=revision:
		revision=key; slice_vertices=0; slice_triangles=0
		for mat in surface_materials.values(): mat.set_shader_parameter("blend_amount",material_blend)
		var i:=0
		for wall in w.physical_walls():
			if wall.role=="light_housing": continue
			if survey and wall.role=="ceiling": continue
			var color:=Color("536c7b")
			if wall.role=="floor": color=Color("344753")
			if wall.role in ["fold_out","fold_back"]: color=Color("527e85")
			if wall.role=="slot": color=Color("3d8c8b")
			if wall.role=="final_gate": color=Color("c86a50")
			if wall.role=="gravity_wall": color=Color("a38c66")
			var kind:int=1 if wall.role=="floor" else 2 if wall.role=="ceiling" else 4 if wall.role=="gravity_wall" else 3 if wall.role in ["slot","final_gate"] else 0
			render_solid(i,wall.low,wall.high,color,w,b,true,kind); i+=1
		# Wayfinding and mechanical decoration are 4D geometry too.
		var decor:Array=[
			[Vector4(1,-0.1,0.02,-0.1),Vector4(7,0.1,0.055,0.1),Color("d7aa65")],
			[Vector4(5,-0.1,0.02,0),Vector4(5.2,0.1,0.055,3.1),Color("66dbc5")],
			[Vector4(8.2,-0.1,0.02,2.9),Vector4(38,0.1,0.055,3.1),Color("d7aa65")],
			[Vector4(21.7,-0.8,0,0.4),Vector4(21.8,-0.73,3.2,5.6),Color("6be1c8")],
			[Vector4(21.7,0.73,0,0.4),Vector4(21.8,0.8,3.2,5.6),Color("6be1c8")],
			[Vector4(21.65,1.6,0.8,1.7),Vector4(21.8,3.2,3.4,4.3),Color("65c6ce")],
			[w.cradle_position-Vector4(2.2,1.4,1.03,1.8),w.cradle_position+Vector4(2.2,1.4,-0.96,1.8),Color("d9ac65")]]
		# Slim fittings sit on existing surfaces; they add no gameplay obstruction.
		for side in [-1,1]:
			var y:float=-4.96 if side<0 else 6.90
			decor.append([Vector4(0,y,0.12,-3),Vector4(48,y+0.06,0.24,9),Color("456779")])
		if not w.display.is_empty():
			decor=w.display.decor.duplicate()
			# Pip is a 4D survey instrument at the current teaching landmark.
			# Blue body, paired copper sights, teal lens: adapted from the original model.
			var pip:Vector4=w.display.pip_positions[w.cell]
			decor.append([pip-Vector4(0.25,0.16,0.1,0.25),pip+Vector4(0.25,0.16,0.1,0.25),Color("466e82")])
			for side in [-1,1]:
				var center:Vector4=pip+Vector4(side*0.16,0,0,0)
				for height in [-1,1]:
					var sight:=center+Vector4(0,0,height*0.14,0)
					decor.append([sight-Vector4(0.025,0.2,0.025,0.3),sight+Vector4(0.025,0.2,0.025,0.3),Color("d7aa65")])
				for edge in [-1,1]:
					var sight:=center+Vector4(0,edge*0.2,0,0)
					decor.append([sight-Vector4(0.025,0.025,0.14,0.3),sight+Vector4(0.025,0.025,0.14,0.3),Color("d7aa65")])
			var lens:=pip+Vector4(0,0,0.16,0)
			decor.append([lens-Vector4(0.1,0.1,0.03,0.15),lens+Vector4(0.1,0.1,0.03,0.15),Color("66dbc5")])
		for n in range(decor.size()):
			var item=decor[n]
			var kind:int=4 if n==6 else 5 if n<6 else 3
			render_solid(i,item[0],item[1],item[2],w,b,true,kind); i+=1
		fixture_emitters.clear()
		for fixture in w.lights_4d:
			render_solid(i,fixture.housing_low(),fixture.housing_high(),Color("263943"),w,b,true,3); i+=1
			render_solid(i,fixture.emitter_low(),fixture.emitter_high(),fixture.color,w,b,true,5); fixture_emitters.append(surfaces[i]); i+=1
		# Aperture rims share the exact four-dimensional passage bands.
		for gate in w.display.get("rims",[{"x":28.5,"y":-2.5,"w":6.4},{"x":32.0,"y":2.5,"w":3.0}]):
			for side in [-1,1]:
				var p:=Vector4(gate.x-0.24,gate.y+side*1.8,2.1,gate.w)
				render_solid(i,p-Vector4(0.035,0.035,2.1,1.8),p+Vector4(0.035,0.035,2.1,1.8),Color("66dbc5"),w,b,true,5); i+=1
		for j in range(w.contact_probes().size()):
			var p:Vector4=w.cradle_position+Vector4(0,0,0,float(w.contact_probes()[j]))
			render_solid(i,p-Vector4.ONE*0.13,p+Vector4.ONE*0.13,Color("64efaa") if w.lamps[j] else Color("f5795e"),w,b,true,5); i+=1
		for j in range(i,surfaces.size()): surfaces[j].visible=false
	var pose:=Transform.new(); pose.position=w.box.position; pose.scale=Vector4.ONE*w.box.scale; pose.angles[2]=w.angle
	var points:=Slice.intersect(pose.transform_vertices(shape.vertices),shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	cargo.visible=not points.is_empty()
	if cargo.visible:
		cargo.render({"visible":true,"color":Color("e5ad68"),"show_edges":true},points)
		conductor_material.set_shader_parameter("center",FrameTween.project(w.box.position-w.player,b.rows))
		conductor_material.set_shader_parameter("size_factor",w.box.scale)
		cargo.surface.material_override=conductor_material
	destination_ghost.visible=w.transitioning and w.grip.held!=null and w.pending.get("hold",0)!=0
	if destination_ghost.visible:
		var target_vertices:=PackedVector3Array()
		for v in shape.vertices: target_vertices.append(FrameTween.project(w.pending.key+v*w.pending.scale-w.player,b.rows))
		destination_ghost.render({"visible":true,"color":Color("66e9ec"),"show_edges":true,"opacity":0.12},target_vertices)
	var anchors:Array[Vector4]=[Vector4(7.5,0,3.3,0),Vector4(17,0,3.7,3),Vector4(28,3,4,3),Vector4(39,0,4.2,3)]
	if not w.display.is_empty(): anchors.assign(w.display.anchors)
	for i in range(labels.size()):
		if not w.display.is_empty(): labels[i].text=w.display.texts[i]
		labels[i].position=FrameTween.project(anchors[i]-w.player,b.rows)
		labels[i].visible=not w.transitioning and absf(b.normal.dot(anchors[i]-w.player))<1.2
	for i in range(local_lights.size()):
		var fixture=w.lights_4d[i]
		var section:Dictionary=fixture.section(b.normal,w.player,b.rows)
		local_lights[i].position=section.position
		local_lights[i].visible=section.visible
		local_lights[i].light_color=fixture.color
		local_lights[i].omni_range=maxf(0.001,section.range)
		local_lights[i].light_energy=section.energy
		local_lights[i].shadow_enabled=i in [1,3] and not w.transitioning and not (survey and xray)
	marker.visible=survey; marker.position=Vector3.ZERO
	if survey:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL; camera.size=zoom
		camera.position=Vector3(sin(orbit_yaw)*cos(orbit_pitch),sin(orbit_pitch),cos(orbit_yaw)*cos(orbit_pitch))*35
		camera.look_at(Vector3.ZERO)
	else:
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE; camera.fov=80
		camera.position=Vector3(0,0.64,0); camera.rotation=Vector3(pitch,yaw,0)
	update_contact_hints(w,b)
	last_cost_usec=Time.get_ticks_usec()-started

func update_contact_hints(w:RefCounted,b:Dictionary)->void:
	var enabled:bool=contact_hints and w.cell==3 and not w.transitioning and w.player.distance_to(w.cradle_position)<9
	contact_leaders.visible=enabled
	for i in range(2): contact_labels[i].visible=enabled and i<w.contact_probes().size(); contact_dots[i].visible=enabled and i<w.contact_probes().size()
	if not enabled: return
	var mesh:=ImmediateMesh.new(); mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(w.contact_probes().size()):
		var offset:float=w.contact_probes()[i]
		var probe:Vector4=w.cradle_position+Vector4(0,0,0,offset)
		var point:=FrameTween.project(probe-w.player,b.rows)
		# Separate coincident XYZ projections with a leader; these are annotations,
		# not replacement physical contacts or extra collision objects.
		var end:=point+camera.global_basis.x*(-1.25 if i==0 else 1.25)+camera.global_basis.y*1.25
		contact_labels[i].position=end+camera.global_basis.y*0.19
		var outside:bool=absf(b.normal.dot(probe-w.player))>0.13
		contact_labels[i].text="CONTACT %s · %s\nW %+.1f · %s" % ["A" if i==0 else "B","ON" if w.lamps[i] else "off",offset,"projected / outside slice" if outside else "target in this slice"]
		var color:=Color("6aef9b") if w.lamps[i] else Color("ffaf80")
		contact_labels[i].modulate=color
		contact_dots[i].position=end
		contact_dots[i].material_override.albedo_color=color
		mesh.surface_add_vertex(point); mesh.surface_add_vertex(end)
	mesh.surface_end(); contact_leaders.mesh=mesh
