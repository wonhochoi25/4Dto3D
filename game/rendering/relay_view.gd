extends "res://game/runtime/slice_view.gd"
## Every room solid uses the same general hyperplane intersection as the key.
const FrameTween=preload("res://game/presentation/frame_tween.gd")
const Frame=preload("res://game/runtime/frame.gd")
const RelayRoutes=preload("res://game/levels/projected_relay/routes.gd")
var surfaces:Array=[]
var destination_ghost:=Hull.new()
var contact_hints:=true
var contact_labels:Array[Label3D]=[]
var contact_dots:Array[MeshInstance3D]=[]
var contact_leaders:=MeshInstance3D.new()
var surface_materials:Dictionary={}
const Surface=preload("res://game/rendering/materials/surface.gdshader")
const AxisGhost=preload("res://game/rendering/materials/axis_ghost.gdshader")
var material_blend:=1.0
var axis_object_material:=ShaderMaterial.new()
var axis_preview_material:=ShaderMaterial.new()
var preview_surface_materials:Array[ShaderMaterial]=[]
var labels:Array[Label3D]=[]
var local_lights:Array[OmniLight3D]=[]
var fixture_emitters:Array=[]
var doorway_echo:=MeshInstance3D.new()
var doorway_trail:=MeshInstance3D.new()
var doorway_pulse:=MeshInstance3D.new()
var doorway_echo_material:=StandardMaterial3D.new()
var doorway_trail_material:=StandardMaterial3D.new()
var doorway_pulse_material:=StandardMaterial3D.new()
var doorway_tag:=Label3D.new()
var slice_demo:=Hull.new()
var slice_demo_tag:=Label3D.new()
var gravity_marker_tag:=Label3D.new()
var preview_enabled:=false
var preview_target_mode:=-1
var preview_progress:=0.0
var preview_turn:=0.0
var preview_tween:=FrameTween.new()
var preview_surfaces:Array=[]
var preview_axis_nodes:Array[MeshInstance3D]=[]
var preview_axis_labels:Array[Label3D]=[]
var preview_axis_materials:Array[StandardMaterial3D]=[]
var gauge_target:=Hull.new()
var gauge_key:=Hull.new()
var power_trail:=MeshInstance3D.new()
var power_pulse:=MeshInstance3D.new()
var power_started_msec:=0
var power_was_on:=false
var courier_slice:=Hull.new()
var courier_projection:=Hull.new()
var courier_name:=Label3D.new()
var courier_path:=MeshInstance3D.new()
var courier_word_mesh:=MeshInstance3D.new()
var courier_word_source:Control
var courier_sign:=Label3D.new()
var courier_sign_board:=Hull.new()
var courier_preview_key:=Hull.new()
var courier_receiver:=Hull.new()
var courier_receiver_label:=Label3D.new()
var first_room_box_link:=MeshInstance3D.new()
var first_room_box_label:=Label3D.new()
var circuit_trace:=MeshInstance3D.new()
var circuit_sockets:=MeshInstance3D.new()
var route_copper:Array[MeshInstance3D]=[]
var route_oxide:Array[MeshInstance3D]=[]
var route_labels:Array[Label3D]=[]
var route_targets:Array[MeshInstance3D]=[]
var route_pulses:Array[MeshInstance3D]=[]
var route_outputs:Array[MeshInstance3D]=[]
var courier_preview_pads:Array[Hull]=[]
var courier_pad_labels:Array[Label3D]=[]
var slice_vertices:=0
var slice_triangles:=0
var last_cost_usec:=0
func _ready()->void:
	super()
	# Tutorial wayfinding: outline the doorway from its hidden W slice, then
	# show a path along W once that axis becomes visible.
	for material in [doorway_echo_material,doorway_trail_material,doorway_pulse_material]:
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test=true
		material.emission_enabled=true
		material.emission=Color("66e8dc")
		material.emission_energy_multiplier=0.7
	doorway_echo.mesh=ImmediateMesh.new(); doorway_echo.material_override=doorway_echo_material; doorway_echo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(doorway_echo)
	doorway_trail.mesh=ImmediateMesh.new(); doorway_trail.material_override=doorway_trail_material; doorway_trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(doorway_trail)
	doorway_pulse.mesh=ImmediateMesh.new(); doorway_pulse.material_override=doorway_pulse_material; doorway_pulse.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(doorway_pulse)
	doorway_pulse_material.albedo_color=Color("b4ffe1")
	doorway_pulse_material.emission_energy_multiplier=1.4
	doorway_tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED; doorway_tag.no_depth_test=true; doorway_tag.font_size=24; doorway_tag.pixel_size=0.0035; doorway_tag.outline_size=5; add_child(doorway_tag)
	add_child(slice_demo)
	slice_demo_tag.text="HOLOGRAM · W = 2"
	slice_demo_tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	slice_demo_tag.font_size=32; slice_demo_tag.pixel_size=0.004; slice_demo_tag.outline_size=5
	slice_demo_tag.modulate=Color("e1b2ff"); add_child(slice_demo_tag)
	gravity_marker_tag.text="GRAVITY PRACTICE"; gravity_marker_tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED; gravity_marker_tag.font_size=28; gravity_marker_tag.pixel_size=0.004; gravity_marker_tag.outline_size=5; gravity_marker_tag.modulate=Color("e1b2ff"); add_child(gravity_marker_tag)
	_create_preview_axes(preview_axis_nodes,preview_axis_labels,preview_axis_materials,Color("55e8e0"))
	for gauge in [gauge_target,gauge_key]:
		add_child(gauge)
		gauge.face_material.no_depth_test=true
		gauge.edge_material.no_depth_test=true
	for line in [power_trail,power_pulse]:
		line.mesh=ImmediateMesh.new()
		line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
	power_trail.material_override=_preview_line_material(Color(0.25,0.85,0.58,0.55))
	power_trail.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	power_pulse.material_override=_preview_line_material(Color(0.55,1.0,0.69,1.0))
	add_child(courier_slice); add_child(courier_projection)
	courier_name.text="COURIER"; courier_name.billboard=BaseMaterial3D.BILLBOARD_ENABLED; courier_name.font_size=30; courier_name.pixel_size=0.003; courier_name.outline_size=5; courier_name.modulate=Color("fff0b0"); add_child(courier_name)
	courier_projection.face_material.no_depth_test=true; courier_projection.edge_material.no_depth_test=true
	courier_path.mesh=ImmediateMesh.new(); courier_path.material_override=_preview_line_material(Color(1.0,0.76,0.37,0.65)); add_child(courier_path)
	circuit_trace.mesh=ImmediateMesh.new(); circuit_trace.material_override=_preview_line_material(Color(1.0,0.72,0.30,1.0)); add_child(circuit_trace)
	circuit_sockets.mesh=ImmediateMesh.new(); circuit_sockets.material_override=_preview_line_material(Color(0.58,1.0,0.77,1.0)); add_child(circuit_sockets)
	for index in range(3):
		var copper:=MeshInstance3D.new(); copper.mesh=ImmediateMesh.new(); copper.material_override=_preview_line_material(Color("ffca75")); add_child(copper); route_copper.append(copper)
		var oxide:=MeshInstance3D.new(); oxide.mesh=ImmediateMesh.new(); oxide.material_override=_preview_line_material(Color("9b4e3a")); add_child(oxide); route_oxide.append(oxide)
		var tag:=Label3D.new(); tag.text=["A","B","C"][index]; tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED; tag.no_depth_test=true; tag.font_size=90; tag.pixel_size=0.004; tag.outline_size=8; tag.modulate=Color("ffe0a8"); add_child(tag); route_labels.append(tag)
		for group in [route_targets,route_pulses,route_outputs]:
			var dot:=MeshInstance3D.new(); var sphere:=SphereMesh.new(); sphere.radius=0.23 if group==route_targets else 0.15; sphere.height=sphere.radius*2; dot.mesh=sphere
			dot.material_override=_preview_line_material(Color("ffca75")); dot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dot); group.append(dot)
	courier_word_mesh.mesh=ImmediateMesh.new(); courier_word_mesh.material_override=_preview_line_material(Color(1.0,0.88,0.53,1.0)); add_child(courier_word_mesh)
	add_child(courier_sign_board)
	courier_sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED; courier_sign.no_depth_test=true; courier_sign.font_size=68; courier_sign.pixel_size=0.005; courier_sign.outline_size=10; courier_sign.modulate=Color("ffe2a6"); courier_sign.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; add_child(courier_sign)
	add_child(courier_preview_key); courier_preview_key.face_material.no_depth_test=true; courier_preview_key.edge_material.no_depth_test=true
	add_child(courier_receiver); courier_receiver.face_material.no_depth_test=true; courier_receiver.edge_material.no_depth_test=true
	courier_receiver_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; courier_receiver_label.no_depth_test=true; courier_receiver_label.font_size=30; courier_receiver_label.pixel_size=0.004; courier_receiver_label.outline_size=6; courier_receiver_label.modulate=Color("8cd9ae"); courier_receiver_label.text="HIDDEN RECEIVER · Y = 3.1"; add_child(courier_receiver_label)
	first_room_box_link.mesh=ImmediateMesh.new(); first_room_box_link.material_override=_preview_line_material(Color("ffe6a9")); first_room_box_link.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(first_room_box_link)
	first_room_box_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; first_room_box_label.no_depth_test=true; first_room_box_label.font_size=31; first_room_box_label.pixel_size=0.0035; first_room_box_label.outline_size=6; first_room_box_label.modulate=Color("ffe6a9"); add_child(first_room_box_label)
	for n in range(2):
		var preview_pad:=Hull.new(); add_child(preview_pad); preview_pad.face_material.no_depth_test=true; preview_pad.edge_material.no_depth_test=true; courier_preview_pads.append(preview_pad)
		var pad_label:=Label3D.new(); pad_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; pad_label.no_depth_test=true; pad_label.font_size=46; pad_label.pixel_size=0.005; pad_label.outline_size=9; pad_label.modulate=Color("ffe2a6"); add_child(pad_label); courier_pad_labels.append(pad_label)
	add_child(destination_ghost)
	add_child(contact_leaders)
	var leader_material:=StandardMaterial3D.new(); leader_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; leader_material.albedo_color=Color("9adbd7"); leader_material.no_depth_test=true; contact_leaders.material_override=leader_material
	for i in range(2):
		var label:=Label3D.new(); label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; label.no_depth_test=true; label.font_size=24; label.pixel_size=0.0035; label.outline_size=6; add_child(label); contact_labels.append(label)
		var dot:=MeshInstance3D.new(); var sphere:=SphereMesh.new(); sphere.radius=0.045; sphere.height=0.09; dot.mesh=sphere
		var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test=true; dot.material_override=mat; add_child(dot); contact_dots.append(dot)
	conductor_material.shader=preload("res://game/rendering/materials/key.gdshader")
	axis_object_material.shader=Surface
	axis_object_material.set_shader_parameter("tint",Color("4a6775"))
	axis_object_material.set_shader_parameter("surface_kind",3.0)
	axis_object_material.set_shader_parameter("blend_amount",1.0)
	axis_object_material.set_shader_parameter("axis_theme",1.0)
	axis_preview_material.shader=AxisGhost
	axis_preview_material.set_shader_parameter("opacity",0.58)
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
	surface_materials[material_key].set_shader_parameter("axis_theme",1.0 if w.experience_id=="projected_relay" else 0.0)
	surface_materials[material_key].set_shader_parameter("axis_mix",axis_visibility(b.rows))
	node.surface.material_override=surface_materials[material_key] if not translucent else node.face_material
	slice_vertices+=data.points.size(); slice_triangles+=node.hull.get("triangles",[]).size()

func axis_visibility(rows:Array[Vector4])->Vector4:
	var result:=Vector4.ZERO
	for axis in range(4):
		for row in rows: result[axis]+=absf(row[axis])
	return result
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
			if wall.role in ["final_gate","phase_gate","projection_gate"]: color=Color("c86a50")
			if wall.role=="gravity_wall": color=Color("a38c66")
			var kind:int=1 if wall.role=="floor" else 2 if wall.role=="ceiling" else 4 if wall.role=="gravity_wall" else 3 if wall.role in ["slot","final_gate","phase_gate","projection_gate"] else 0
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
			if w.experience_id=="pip":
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
			var kind:int=5 if w.experience_id=="pip" and n==6 else 4 if n==6 else 5 if n<6 else 3
			if w.experience_id=="pip" and item[2] in [Color("c7a4ef"),Color("66dbc5"),Color("7af0d7")]: kind=5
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
			if w.experience_id in ["pip","projected_relay"]: continue
			var p:Vector4=w.cradle_position+Vector4(0,0,0,float(w.contact_probes()[j]))
			render_solid(i,p-Vector4.ONE*0.13,p+Vector4.ONE*0.13,Color("64efaa") if w.lamps[j] else Color("f5795e"),w,b,true,5); i+=1
		for j in range(i,surfaces.size()): surfaces[j].visible=false
	var pose:=Transform.new(); pose.position=w.box.position; pose.scale=Vector4.ONE*w.box.scale; pose.angles[2]=w.angle
	var source_vertices:=pose.transform_vertices(shape.vertices)
	var points:=Slice.intersect(source_vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	var object_coordinates:=PackedVector4Array()
	if w.experience_id=="projected_relay":
		var source_data:=Slice.intersect_with_material(source_vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
		points=source_data.points
		var a:=deg_to_rad(w.angle); var c:=cos(a); var s:=sin(a)
		for point in source_data.coordinates:
			var relative:Vector4=(point-w.box.position)/w.box.scale
			var local:=Vector4(relative.x*c+relative.w*s,relative.y,relative.z,-relative.x*s+relative.w*c)
			object_coordinates.append(Vector4(local.x,local.z,local.y,local.w))
	cargo.visible=not points.is_empty()
	if cargo.visible:
		if w.experience_id=="pip":
			var teaching_outline:bool=w.experience_id=="pip" and w.grip.held!=null and not survey
			var observing_courier:bool=teaching_outline and w.cell==3 and (not w.pip_courier_examined or preview_enabled)
			cargo.render({"visible":true,"color":Color("e5ad68"),"show_edges":true,"opacity":0.035 if observing_courier else 0.18 if teaching_outline else 1.0},points)
			conductor_material.set_shader_parameter("center",FrameTween.project(w.box.position-w.player,b.rows))
			conductor_material.set_shader_parameter("size_factor",w.box.scale)
			cargo.surface.material_override=cargo.face_material if teaching_outline else conductor_material
			if teaching_outline: cargo.edge_material.albedo_color=Color("ffd499")
		else:
			cargo.render({"visible":true,"color":Color("e5ad68"),"show_edges":true},points,object_coordinates)
			if w.experience_id=="projected_relay":
				axis_object_material.set_shader_parameter("axis_mix",axis_visibility(b.rows))
				cargo.surface.material_override=axis_object_material
			else:
				conductor_material.set_shader_parameter("center",FrameTween.project(w.box.position-w.player,b.rows))
				conductor_material.set_shader_parameter("size_factor",w.box.scale)
				conductor_material.set_shader_parameter("oxidized",0.0)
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
		if w.experience_id=="pip" and i==3 and w.cell>=3: labels[i].hide()
	while local_lights.size()<w.lights_4d.size():
		var light:=OmniLight3D.new(); light.light_energy=1.8; light.omni_range=14; light.omni_attenuation=0.8; add_child(light); local_lights.append(light)
	for i in range(local_lights.size()):
		if i>=w.lights_4d.size(): local_lights[i].hide(); continue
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
	update_doorway_guide(w,b)
	update_slice_demo(w,b)
	update_frame_preview(w)
	update_sizing_gauge(w,b)
	update_power_circuit(w,b)
	update_courier(w,b)
	update_projected_trace(w,b)
	update_routes(w,b)
	last_cost_usec=Time.get_ticks_usec()-started

func update_slice_demo(w:RefCounted,b:Dictionary)->void:
	slice_demo.hide()
	slice_demo_tag.hide()
	gravity_marker_tag.hide()
	if w.experience_id=="pip" and w.pip_frame_lesson() and w.frame.mode==0 and not w.transitioning and absf(w.player.w-6.0)<1.6:
		gravity_marker_tag.position=FrameTween.project(Vector4(2.3,-3.5,0.65,6.0)-w.player,b.rows)
		gravity_marker_tag.visible=true
	if w.experience_id!="pip" or w.cell!=0: return
	var center:Vector4=w.display.slice_demo
	var vertices:Array[Vector4]=[]
	for vertex in shape.vertices: vertices.append(center+vertex*0.5)
	var points:=Slice.intersect(vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	if points.is_empty(): return
	slice_demo.render({"visible":true,"color":Color("c7a4ef"),"show_edges":true,"opacity":0.4},points)
	slice_demo.show()
	slice_demo_tag.position=FrameTween.project(center+Vector4(0,0,0.8,0)-w.player,b.rows)
	slice_demo_tag.show()

func update_pip_courier(w:RefCounted,b:Dictionary)->void:
	var active:bool=w.experience_id=="pip" and w.cell==3 and not w.transitioning
	courier_slice.visible=active; courier_projection.visible=active and preview_enabled; courier_path.visible=active and preview_enabled; courier_sign.visible=active; courier_sign_board.visible=active
	for pad in courier_preview_pads: pad.visible=false
	courier_receiver.hide(); courier_receiver_label.hide()
	courier_name.hide()
	for tag in courier_pad_labels: tag.visible=active
	if not active: return
	var center:Vector4=w.courier_position()
	var half:Vector4=w.COURIER_HALF
	var vertices:Array[Vector4]=[]
	for vertex in shape.vertices: vertices.append(center+vertex*half)
	var cut:=Slice.intersect(vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	courier_slice.visible=not cut.is_empty()
	if courier_slice.visible:
		# The courier can pass around the player in 4D. Keep its shape readable
		# if a player walks into its visible demonstration volume.
		var eye_offset:Vector4=(w.eye()-center).abs()
		var inside:bool=eye_offset.x<half.x and eye_offset.y<half.y and eye_offset.z<half.z and eye_offset.w<half.w
		courier_slice.render({"visible":true,"color":Color("ffd178"),"show_edges":true,"opacity":0.12 if inside else 1.0},cut)
		courier_name.position=FrameTween.project(center+Vector4(0,0,0.62,0)-w.player,b.rows)
		courier_name.show()
	# The projected object and route remain continuous while the solid leaves
	# this slice. They are revealed only in Q, preserving the first teleport.
	if preview_enabled and preview_target_mode>=0:
		var candidate:Dictionary=_preview_basis(w)
		var rows:Array[Vector4]=candidate.rows
		var projected:=PackedVector3Array()
		for vertex in vertices: projected.append(FrameTween.project(vertex-w.player,rows))
		courier_projection.render({"visible":true,"color":Color("ffb84d"),"show_edges":true,"opacity":0.28},projected)
		courier_projection.edge_material.albedo_color=Color("ffb84d")
		courier_name.position=FrameTween.project(center+Vector4(0,0,0.62,0)-w.player,rows)
		courier_name.show()
		var path:=PackedVector3Array()
		for i in range(40):
			var a:Vector4=w.courier_position_at(float(i)*w.COURIER_PERIOD/40.0)
			var z:Vector4=w.courier_position_at(float(i+1)*w.COURIER_PERIOD/40.0)
			path.append(FrameTween.project(a-w.player,rows))
			path.append(FrameTween.project(z-w.player,rows))
		_update_line_mesh(courier_path,path)
		for n in range(2):
			var pad_center:Vector4=w.courier_pad_position(n)+Vector4(0,0,0.04,0)
			var pad_projection:=PackedVector3Array()
			for vertex in shape.vertices: pad_projection.append(FrameTween.project(pad_center+vertex*Vector4(0.72,1.2,0.08,0.8)-w.player,rows))
			courier_preview_pads[n].visible=true
			courier_preview_pads[n].render({"visible":true,"color":Color("88f4e2"),"show_edges":true,"opacity":0.08},pad_projection)
			courier_preview_pads[n].edge_material.albedo_color=Color("88f4e2")
		if preview_target_mode==0 and preview_progress>0.35:
			var receiver_center:=Vector4(w.cradle_position.x,w.COURIER_HIDDEN_Y,0.18,w.cradle_position.w)
			var receiver_points:=PackedVector3Array()
			for vertex in shape.vertices: receiver_points.append(FrameTween.project(receiver_center+vertex*Vector4(0.7,0.6,0.08,0.7)-w.player,rows))
			courier_receiver.show()
			courier_receiver.render({"visible":true,"color":Color("8cd9ae"),"show_edges":true,"opacity":0.15},receiver_points)
			courier_receiver.edge_material.albedo_color=Color("8cd9ae")
			courier_receiver_label.position=FrameTween.project(receiver_center+Vector4(0,0,0.9,0)-w.player,rows)
			courier_receiver_label.show()
	var board_center:=Vector4(17.1,0,3.9,w.cradle_position.w+0.9)
	var board_vertices:Array[Vector4]=[]
	for vertex in shape.vertices: board_vertices.append(board_center+vertex*Vector4(0.04,1.3,0.55,2.4))
	var board_points:=Slice.intersect(board_vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)
	courier_sign_board.visible=not board_points.is_empty() and not preview_enabled
	if courier_sign_board.visible: courier_sign_board.render({"visible":true,"color":Color("122935"),"show_edges":true},board_points)
	courier_sign.text=w.courier_words()
	courier_sign.position=FrameTween.project(board_center-Vector4(0.1,0,0,0)-w.player,b.rows)
	courier_sign.visible=courier_sign_board.visible
	for n in range(2):
		var pad_position:Vector4=w.courier_pad_position(n)+Vector4(0,0,0.25+0.25*n,0)
		courier_pad_labels[n].text="PAD A · NEAR" if n==0 else "PAD B · FAR"
		courier_pad_labels[n].pixel_size=0.0026 if n==0 else 0.0034
		var label_rows:Array[Vector4]=_preview_basis(w).rows if preview_enabled and preview_target_mode>=0 else b.rows
		courier_pad_labels[n].position=FrameTween.project(pad_position-w.player,label_rows)+Vector3(0,0,-0.45 if n==0 else 0.45)
		courier_pad_labels[n].visible=absf(b.normal.dot(pad_position-w.player))<1.3

func update_courier(w:RefCounted,b:Dictionary)->void:
	if w.experience_id=="pip":
		courier_word_mesh.hide()
		update_pip_courier(w,b)
		return
	var active:bool=w.experience_id=="projected_relay" and w.courier_started and not w.transitioning
	courier_slice.visible=false
	courier_sign.visible=false
	courier_sign_board.visible=false
	courier_word_mesh.visible=active and courier_word_source!=null and courier_word_source.loaded
	if courier_word_mesh.visible: update_courier_word(w,b)
	courier_path.visible=active and preview_enabled and preview_target_mode>=0
	courier_projection.visible=courier_path.visible and (w.experience_id=="pip" or w.courier_final)
	for pad in courier_preview_pads: pad.visible=false
	for tag in courier_pad_labels: tag.visible=false
	if not courier_path.visible: return
	var rows:Array[Vector4]=_preview_basis(w).rows
	var target:Vector4=w.cube_receiver_position()
	var marker:=PackedVector3Array()
	if courier_projection.visible:
		for vertex in shape.vertices:
			marker.append(FrameTween.project(target+vertex*Vector4.ONE*w.box.scale-w.player,rows))
		courier_projection.render({"visible":true,"color":Color("a7ffbb") if w.pulse_ready() else Color("84f4d4"),"show_edges":true,"opacity":0.30},marker)
	var path:=PackedVector3Array()
	var period:float=w.PERIOD if w.experience_id=="projected_relay" else w.COURIER_PERIOD
	for i in range(40):
		var a:Vector4=w.courier_position_at(float(i)*period/40.0)
		var z:Vector4=w.courier_position_at(float(i+1)*period/40.0)
		path.append(FrameTween.project(a-w.player,rows))
		path.append(FrameTween.project(z-w.player,rows))
	_update_line_mesh(courier_path,path)

func update_courier_word(w:RefCounted,b:Dictionary)->void:
	courier_word_source.set_phase(w.courier_phase())
	var projected:Array[Vector2]=courier_word_source.projected_points()
	if projected.is_empty(): return
	var center:=Vector2.ZERO
	for point in projected: center+=point
	center/=projected.size()
	var word_anchor:=Vector4(48 if w.courier_final else 39,0,3.0,3) if w.experience_id=="projected_relay" else Vector4(16.7,0,3.0,10.1)
	var anchor:=FrameTween.project(word_anchor-w.player,b.rows)
	var horizontal:Vector3=camera.global_basis.x
	var vertical:Vector3=camera.global_basis.y
	var segments:=PackedVector3Array()
	for edge in courier_word_source.edges:
		if edge.x>=projected.size() or edge.y>=projected.size(): continue
		var a:Vector2=(projected[edge.x]-center)*0.38
		var z:Vector2=(projected[edge.y]-center)*0.38
		segments.append(anchor+horizontal*a.x-vertical*a.y)
		segments.append(anchor+horizontal*z.x-vertical*z.y)
	_update_line_mesh(courier_word_mesh,segments)

func update_projected_trace(w:RefCounted,b:Dictionary)->void:
	circuit_trace.visible=w.experience_id=="projected_relay" and w.courier_final and not w.transitioning
	circuit_sockets.visible=circuit_trace.visible
	if not circuit_trace.visible: return
	var pair:Array[Vector4]=w.trace_endpoints()
	var basis:Dictionary=_preview_basis(w) if preview_enabled and preview_target_mode>=0 else b
	var target_center:Vector4=w.cube_receiver_position() if w.courier_started else w.cradle_position
	var offset:Vector4=target_center-Vector4(27,0,1,3)
	var socket_lines:=PackedVector3Array()
	for target in [w.TARGET_LEFT+offset,w.TARGET_RIGHT+offset]:
		socket_lines.append(FrameTween.project(target+Vector4(0,0,-0.12,0)-w.player,basis.rows))
		socket_lines.append(FrameTween.project(target+Vector4(0,0,0.12,0)-w.player,basis.rows))
		socket_lines.append(FrameTween.project(target+Vector4(-0.12,0,0,0)-w.player,basis.rows))
		socket_lines.append(FrameTween.project(target+Vector4(0.12,0,0,0)-w.player,basis.rows))
	_update_line_mesh(circuit_sockets,socket_lines)
	var show:bool=preview_enabled or (absf(b.normal.dot(pair[0]-w.player))<0.35 and absf(b.normal.dot(pair[1]-w.player))<0.35)
	if not show:
		_update_line_mesh(circuit_trace,PackedVector3Array())
		return
	var line:=PackedVector3Array([FrameTween.project(pair[0]-w.player,basis.rows),FrameTween.project(pair[1]-w.player,basis.rows)])
	_update_line_mesh(circuit_trace,line)

func update_routes(w:RefCounted,b:Dictionary)->void:
	var active:bool=w.experience_id=="projected_relay" and w.player.x<32 and not w.transitioning
	var q:bool=preview_enabled and preview_target_mode==1
	var basis:Dictionary=_preview_basis(w) if q else b
	for index in range(3):
		route_copper[index].visible=active
		route_oxide[index].visible=active and q
		route_labels[index].visible=active
		route_targets[index].visible=active
		route_pulses[index].visible=active and q and not w.projection_latched
		route_outputs[index].visible=active
		if not active: continue
		var route_color:=Color("9bffc8") if w.projection_latched and index==w.selected_route else Color("fa7057") if index==w.selected_route else Color("ffca75")
		(route_copper[index].material_override as StandardMaterial3D).albedo_color=route_color
		(route_copper[index].material_override as StandardMaterial3D).emission=route_color
		route_labels[index].modulate=route_color
		(route_targets[index].material_override as StandardMaterial3D).albedo_color=route_color
		(route_targets[index].material_override as StandardMaterial3D).emission=route_color
		var points:=PackedVector3Array()
		var segments:Array[Dictionary]=RelayRoutes.segments(index)
		for segment in segments:
			points.append(FrameTween.project(segment.a-w.player,basis.rows))
			points.append(FrameTween.project(segment.b-w.player,basis.rows))
		_update_line_mesh(route_copper[index],points)
		var gap:=PackedVector3Array()
		if index!=RelayRoutes.CORRECT:
			# Short red ends emphasize that the path stops; a line across the gap
			# would wrongly suggest a connection.
			gap.append(FrameTween.project(segments[0].b+Vector4(-0.16,0,0,0)-w.player,basis.rows))
			gap.append(FrameTween.project(segments[0].b-w.player,basis.rows))
			gap.append(FrameTween.project(segments[1].a-w.player,basis.rows))
			gap.append(FrameTween.project(segments[1].a+Vector4(0.16,0,0,0)-w.player,basis.rows))
		_update_line_mesh(route_oxide[index],gap)
		var anchor:Vector4=RelayRoutes.anchor(index)
		route_targets[index].position=FrameTween.project(anchor-w.player,basis.rows)
		route_labels[index].position=FrameTween.project(anchor+Vector4(-0.45,0,0.37,0)-w.player,basis.rows)
		var end:Vector4=segments[-1].b
		route_outputs[index].position=FrameTween.project(end-w.player,basis.rows)
		var phase:float=fposmod(w.elapsed+float(index)*0.65,3.0)/3.0
		var live:bool=index==RelayRoutes.CORRECT
		var output_color:=Color("a7ffd0") if w.projection_latched and index==w.selected_route or q and live and phase>0.82 else Color("ac5b45") if q and not live and phase>0.55 else Color("6b7380")
		(route_outputs[index].material_override as StandardMaterial3D).albedo_color=output_color
		(route_outputs[index].material_override as StandardMaterial3D).emission=output_color
		if q and not w.projection_latched:
			var pulse_position:Vector4
			if live:
				var span:float=phase*float(segments.size())
				var segment_index:int=mini(int(span),segments.size()-1)
				pulse_position=segments[segment_index].a.lerp(segments[segment_index].b,span-float(segment_index))
			else:
				pulse_position=segments[0].a.lerp(segments[0].b,minf(phase*1.8,1.0))
			route_pulses[index].position=FrameTween.project(pulse_position-w.player,basis.rows)
			var pulse_color:=Color("a7ffd0") if live else Color("ff6f56") if phase>0.55 else Color("ffdb8c")
			(route_pulses[index].material_override as StandardMaterial3D).albedo_color=pulse_color
			(route_pulses[index].material_override as StandardMaterial3D).emission=pulse_color

func route_hit(w:RefCounted)->int:
	if not preview_enabled or preview_target_mode!=1 or w.projection_latched: return -1
	var rows:Array[Vector4]=_preview_basis(w).rows
	var direction:Vector3=forward().normalized()
	var best:float=0.22
	var chosen:=-1
	for index in range(3):
		var anchor:Vector4=RelayRoutes.anchor(index)
		for aim_point in [anchor,anchor+Vector4(-0.45,0,0.37,0)]:
			var center:Vector3=FrameTween.project(aim_point-w.player,rows)
			var offset:Vector3=center-camera.position
			var distance:float=offset.dot(direction)
			if distance<0.5 or distance>12: continue
			var angular_miss:float=(offset-direction*distance).length()/distance
			if angular_miss<best: best=angular_miss; chosen=index
	if chosen>=0: return chosen
	best=0.10
	for index in range(3):
		for segment in RelayRoutes.segments(index):
			var a:Vector3=FrameTween.project(segment.a-w.player,rows)
			var b:Vector3=FrameTween.project(segment.b-w.player,rows)
			for sample in range(7):
				var point:Vector3=a.lerp(b,float(sample)/6.0)
				var offset:Vector3=point-camera.position
				var distance:float=offset.dot(direction)
				if distance<0.5 or distance>10: continue
				var miss:float=(offset-direction*distance).length()/distance
				if miss<best: best=miss; chosen=index
	return chosen

func phase_pulse_hit(w:RefCounted)->bool:
	if not preview_enabled or preview_target_mode<0 or not w.courier_started: return false
	var center:Vector3=FrameTween.project(w.box.position-w.player,_preview_basis(w).rows)
	var direction:Vector3=forward().normalized()
	var offset:Vector3=center-camera.position
	var distance:float=offset.dot(direction)
	if distance<0.3 or distance>28.0: return false
	return (offset-direction*distance).length()<maxf(0.75,distance*0.055)

func _preview_line_material(color:Color)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA; mat.albedo_color=color; mat.no_depth_test=true; mat.emission_enabled=true; mat.emission=color; mat.emission_energy_multiplier=0.8
	return mat

func _create_preview_axes(nodes:Array[MeshInstance3D],labels:Array[Label3D],materials:Array[StandardMaterial3D],color:Color)->void:
	for axis in range(4):
		var axis_node:=MeshInstance3D.new(); axis_node.mesh=ImmediateMesh.new(); var axis_material:=_preview_line_material(color); axis_node.material_override=axis_material; axis_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(axis_node); nodes.append(axis_node); materials.append(axis_material)
		var axis_label:=Label3D.new(); axis_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; axis_label.no_depth_test=true; axis_label.font_size=30; axis_label.pixel_size=0.0035; axis_label.outline_size=5; axis_label.modulate=color; add_child(axis_label); labels.append(axis_label)

func update_frame_preview(w:RefCounted)->void:
	var active:bool=preview_enabled and preview_target_mode>=0 and w.experience_id in ["pip","projected_relay"] and not w.transitioning
	if not active:
		_hide_preview_layer(preview_surfaces,preview_axis_nodes,preview_axis_labels)
		courier_preview_key.visible=false
		first_room_box_link.visible=false; first_room_box_label.visible=false
		return
	var candidate_walls:Array[Dictionary]=w.nearby_walls(w.player,9.0)
	if w.experience_id=="projected_relay" and not w.projection_latched:
		candidate_walls.append_array(RelayRoutes.carriers())
	var candidate:Dictionary=_preview_basis(w)
	_render_preview_layer(w,candidate_walls,candidate,preview_progress,preview_surfaces,preview_axis_nodes,preview_axis_labels,preview_axis_materials,Color("55e8e0"))
	if w.experience_id=="pip" and w.cell==0:
		# The key is unrelated to the doorway experiment, so keep the Echo focused.
		courier_preview_key.visible=false
		return
	if w.experience_id=="pip" and w.grip.held!=null and cargo.visible:
		courier_preview_key.visible=false
		return
	# Show the entire physical cube, including parts outside the selected slice.
	var key_pose:=Transform.new(); key_pose.position=w.box.position; key_pose.scale=Vector4.ONE*w.box.scale; key_pose.angles[2]=w.angle
	var key_projection:=PackedVector3Array()
	var key_coordinates:=PackedVector4Array()
	var transformed:=key_pose.transform_vertices(shape.vertices)
	for index in range(transformed.size()):
		key_projection.append(FrameTween.project(transformed[index]-w.player,candidate.rows))
		key_coordinates.append(shape.vertices[index])
	courier_preview_key.visible=true
	if w.experience_id=="pip":
		courier_preview_key.render({"visible":true,"color":Color("ffe6a9"),"show_edges":true,"opacity":0.12},key_projection)
		courier_preview_key.edge_material.albedo_color=Color("ffe6a9")
	else:
		var first_room_box:bool=w.experience_id=="projected_relay" and not w.projection_latched and preview_target_mode==1
		courier_preview_key.render({"visible":true,"color":Color("ffe6a9"),"show_edges":true,"opacity":0.27 if first_room_box else 0.48},key_projection,key_coordinates if w.experience_id=="projected_relay" else PackedVector4Array())
		first_room_box_link.visible=first_room_box
		first_room_box_label.visible=first_room_box
		if first_room_box:
			var source:Vector3=FrameTween.project(w.box.position-w.player,w.basis().rows)
			var ghost:Vector3=FrameTween.project(w.box.position-w.player,candidate.rows)
			_update_line_mesh(first_room_box_link,PackedVector3Array([source,ghost]))
			first_room_box_label.position=ghost+Vector3(0,0.55,0)
			first_room_box_label.text="BOX PROJECTION · Y offset %+.1f" % (w.box.position.y-w.player.y)
		if w.experience_id=="projected_relay":
			axis_preview_material.set_shader_parameter("axis_mix",axis_visibility(candidate.rows))
			axis_preview_material.set_shader_parameter("opacity",0.22 if first_room_box else 0.58)
			courier_preview_key.surface.material_override=axis_preview_material
		else: courier_preview_key.surface.material_override=courier_preview_key.face_material

func _preview_basis(w:RefCounted)->Dictionary:
	var candidate:Dictionary=preview_tween.sample(smoothstep(0.0,1.0,preview_progress))
	var direction:=Vector4.ZERO
	direction[Frame.MODES[preview_target_mode].hidden]=1.0
	candidate.turn_direction=direction
	candidate.hidden=w.frame.hidden()
	return candidate

func begin_frame_preview(w:RefCounted,mode:int)->void:
	if mode==w.frame.mode: mode=(mode+1)%4
	preview_target_mode=mode
	preview_progress=0.0 if w.experience_id=="projected_relay" else 1.0
	preview_turn=preview_progress
	preview_tween.setup(w.frame.mode,mode)

func turn_frame_preview(horizontal_motion:float,projected:=false)->void:
	# Hold the selected angle so the player can read the ghost. Mouse right
	# moves toward the source slice, mouse left toward the target.
	preview_turn=clampf(preview_turn-horizontal_motion*0.004,-1.0 if projected else 0.0,1.0)
	preview_progress=absf(preview_turn)

func advance_frame_preview(dt:float)->void:
	preview_turn=move_toward(preview_turn,0.0,dt*0.18)
	preview_progress=absf(preview_turn)

func preview_direction_name(w:RefCounted)->String:
	return Frame.MODES[preview_target_mode].name if preview_target_mode>=0 else "CHOOSE 1–4"

func _hide_preview_layer(surfaces:Array,axis_nodes:Array[MeshInstance3D],axis_labels:Array[Label3D])->void:
	for node in surfaces: node.visible=false
	for node in axis_nodes: node.visible=false
	for label in axis_labels: label.visible=false

func _render_preview_layer(w:RefCounted,walls:Array[Dictionary],candidate:Dictionary,amount:float,surfaces:Array,axis_nodes:Array[MeshInstance3D],axis_labels:Array[Label3D],axis_materials:Array[StandardMaterial3D],tint:Color)->void:
	var strength:=clampf(amount,0.0,1.0)
	if strength<=0.01:
		_hide_preview_layer(surfaces,axis_nodes,axis_labels); return
	var fade:=smoothstep(0.0,0.15,strength)
	var opacity:=fade*(0.12 if w.experience_id=="projected_relay" and not w.projection_latched else 0.34)
	var doorway_focus:bool=w.experience_id=="pip" and w.cell==0 and preview_target_mode==1
	var index:=0
	for wall in walls:
		if wall.role=="light_housing" or w.cell==3 or (doorway_focus and wall.role!="bulkhead"): continue
		while surfaces.size()<=index:
			var hull:=Hull.new(); add_child(hull); hull.face_material.no_depth_test=true; hull.edge_material.no_depth_test=true; surfaces.append(hull)
			var material:=ShaderMaterial.new(); material.shader=AxisGhost; preview_surface_materials.append(material)
		var vertices:Array[Vector4]=[]
		var center:Vector4=(wall.low+wall.high)*0.5; var half:Vector4=(wall.high-wall.low)*0.5
		for vertex in shape.vertices: vertices.append(center+vertex*half)
		var source_data:=Slice.intersect_with_material(vertices,shape.edges,candidate.normal,candidate.normal.dot(w.player),candidate.rows,w.player)
		var points:PackedVector3Array=source_data.points
		var ghost=surfaces[index]
		ghost.visible=not points.is_empty()
		if ghost.visible:
			var is_doorway:bool=doorway_focus and wall.role=="bulkhead" and absf(center.x)<0.5
			var ghost_color:=Color("9affd9") if is_doorway else tint
			var ghost_opacity:=fade*0.16 if is_doorway else fade*0.09 if doorway_focus else opacity
			ghost.render({"visible":true,"color":ghost_color,"show_edges":true,"opacity":ghost_opacity},points,source_data.coordinates if w.experience_id=="projected_relay" else PackedVector4Array())
			if w.experience_id=="projected_relay":
				var mat:ShaderMaterial=preview_surface_materials[index]
				mat.set_shader_parameter("axis_mix",axis_visibility(candidate.rows))
				mat.set_shader_parameter("opacity",ghost_opacity*0.95)
				ghost.surface.material_override=mat
			else: ghost.surface.material_override=ghost.face_material
		index+=1
	for i in range(index,surfaces.size()): surfaces[i].visible=false
	var turn_vector:Vector4=candidate.turn_direction
	for axis in range(4):
		var contribution:float=absf(turn_vector[axis])
		if axis==candidate.hidden: contribution=1.0
		var enabled:bool=contribution>0.08
		axis_nodes[axis].visible=enabled
		axis_labels[axis].visible=enabled
		if not enabled: continue
		axis_materials[axis].albedo_color=Color(tint.r,tint.g,tint.b,fade*contribution)
		axis_labels[axis].modulate=Color(tint.r,tint.g,tint.b,fade*contribution)
		var unit:=Vector4.ZERO; unit[axis]=1.0
		var axis_direction:Vector3=FrameTween.project(unit,candidate.rows)
		var endpoint:=axis_direction*1.55
		var mesh:=axis_nodes[axis].mesh as ImmediateMesh; mesh.clear_surfaces()
		if axis_direction.length()>0.08:
			mesh.surface_begin(Mesh.PRIMITIVE_LINES)
			mesh.surface_add_vertex(Vector3.ZERO); mesh.surface_add_vertex(endpoint)
			var side:=axis_direction.normalized().cross(Vector3.UP)
			if side.length_squared()<0.01: side=axis_direction.normalized().cross(Vector3.RIGHT)
			side=side.normalized()*0.10
			var back:=endpoint-axis_direction.normalized()*0.25
			mesh.surface_add_vertex(endpoint); mesh.surface_add_vertex(back+side)
			mesh.surface_add_vertex(endpoint); mesh.surface_add_vertex(back-side)
			mesh.surface_end()
			axis_labels[axis].text=Frame.AXIS_NAMES[axis]
			axis_labels[axis].position=endpoint*1.14
		else:
			axis_labels[axis].text=Frame.AXIS_NAMES[axis]+" · normal"
			axis_labels[axis].position=Vector3(0.25,0.24,0.0)

func update_doorway_guide(w:RefCounted,b:Dictionary)->void:
	# Keep the cue local to the doorway lesson. It appears after Pip's first
	# marker, before the player crosses the wall at X=0.
	var in_lesson:bool=w.experience_id=="pip" and w.cell==0 and w.player.x>=-5.5 and w.player.x<0.5 and not w.transitioning
	var outside_band:bool=w.experience_id=="pip" and not w.doorway_w_clear()
	var q_doorway:bool=preview_enabled and preview_target_mode==1 and preview_progress>0.05
	var show_start_pulse:bool=w.experience_id=="pip" and w.cell==0 and w.player.x<-5.5 and w.frame.mode==0 and not w.transitioning
	var show_echo:bool=in_lesson and outside_band and w.frame.hidden()==3 and not q_doorway and (w.pip_demo_returned or preview_enabled)
	var show_trail:bool=w.experience_id=="pip" and w.cell==0 and outside_band and not w.transitioning and (w.frame.hidden()==1 or q_doorway)
	var echo_lines:=PackedVector3Array()
	var trail_lines:=PackedVector3Array()
	var moving_pulse:=PackedVector3Array()
	doorway_tag.visible=false
	if show_start_pulse:
		var along:float=fmod(Time.get_ticks_msec()*0.0022,7.8)
		if along<7.0:
			var start:=Vector4(-12.0+along,0,0.09,0)
			var end:=Vector4(minf(start.x+0.55,-5.0),0,0.09,0)
			moving_pulse.append(FrameTween.project(start-w.player,b.rows))
			moving_pulse.append(FrameTween.project(end-w.player,b.rows))
	elif show_echo:
		# This is the aperture in the W=6 slice, projected with the player's
		# current XYZ basis over the solid wall in the current slice.
		var center_w:float=w.Layout.PIP_DOOR_W
		var y_radius:float=w.Layout.PIP_DOOR_Y_RADIUS
		var top:float=w.Layout.PIP_OPENING_HEIGHT
		var corners:Array[Vector4]=[
			Vector4(-0.205,-y_radius,0,center_w),Vector4(-0.205,y_radius,0,center_w),
			Vector4(-0.205,y_radius,top,center_w),Vector4(-0.205,-y_radius,top,center_w)]
		for edge in [[0,1],[1,2],[2,3],[3,0]]:
			echo_lines.append(FrameTween.project(corners[edge[0]]-w.player,b.rows))
			echo_lines.append(FrameTween.project(corners[edge[1]]-w.player,b.rows))
		var distance_to_band:=maxf(0.0,absf(w.player.w-center_w)-w.Layout.PIP_DOOR_W_RADIUS)
		var alpha:=lerpf(0.10,0.88,smoothstep(0.0,4.0,distance_to_band))
		doorway_echo_material.albedo_color=Color(0.35,0.98,0.88,alpha)
		doorway_tag.text="ECHO · OPEN AT W 6"
		doorway_tag.position=FrameTween.project(Vector4(-0.205,0,top+0.35,center_w)-w.player,b.rows)
		doorway_tag.modulate=Color(0.55,1.0,0.9,alpha)
		doorway_tag.visible=true
	elif show_trail:
		# In XZW, W is a rendered direction. Follow the floor trail when
		# nearby, or show the same W direction beside an off-route player.
		var trail_rows:Array[Vector4]=b.rows
		if q_doorway: trail_rows=_preview_basis(w).rows
		var start_w:float=float(w.player.w)
		var target_w:float=w.Layout.PIP_DOOR_W if q_doorway else w.doorway_target_w()
		var trail_x:float=-4.9 if absf(w.player.x+4.9)<1.0 else minf(w.player.x+0.8,-0.35)
		var trail_y:float=w.player.y
		var delta_w:float=target_w-start_w
		var direction:float=1.0 if delta_w>=0 else -1.0
		var length:float=absf(delta_w)
		var t:float=0.0
		while t<length:
			var end_t:=minf(t+0.24,length)
			var a:=Vector4(trail_x,trail_y,0.075,start_w+direction*t)
			var z:=Vector4(trail_x,trail_y,0.075,start_w+direction*end_t)
			trail_lines.append(FrameTween.project(a-w.player,trail_rows))
			trail_lines.append(FrameTween.project(z-w.player,trail_rows))
			t+=0.46
		if length>0.15:
			var pulse_t:float=fmod(Time.get_ticks_msec()*0.0025,length+0.7)
			if pulse_t<length:
				var pulse_a:=Vector4(trail_x,trail_y,0.09,start_w+direction*pulse_t)
				var pulse_b:=Vector4(trail_x,trail_y,0.09,start_w+direction*minf(pulse_t+0.40,length))
				moving_pulse.append(FrameTween.project(pulse_a-w.player,trail_rows))
				moving_pulse.append(FrameTween.project(pulse_b-w.player,trail_rows))
		var pulse:=0.72+0.22*sin(Time.get_ticks_msec()*0.004)
		doorway_trail_material.albedo_color=Color(0.88,0.70,1.0,pulse) if target_w==2.0 else Color(0.34,1.0,0.84,pulse)
		var tag_point:=FrameTween.project(Vector4(trail_x,trail_y,0.075,target_w)-w.player,trail_rows)
		doorway_tag.text="TRY W → 2" if target_w==2.0 else "FOLLOW W → 6"
		doorway_tag.position=tag_point+Vector3(0,0.38,0)
		doorway_tag.modulate=Color(0.88,0.70,1.0,pulse) if target_w==2.0 else Color(0.55,1.0,0.88,pulse)
		doorway_tag.visible=true
	_update_line_mesh(doorway_echo,echo_lines)
	_update_line_mesh(doorway_trail,trail_lines)
	_update_line_mesh(doorway_pulse,moving_pulse)
	doorway_pulse_material.albedo_color=Color("ffdfa0") if show_start_pulse else Color("e2c4ff") if show_trail and not q_doorway and w.doorway_target_w()==2.0 else Color("b4ffe1")
	doorway_echo.visible=show_echo
	doorway_trail.visible=show_trail
	doorway_pulse.visible=show_trail or show_start_pulse

func _gauge_slice(center:Vector4,half:Vector4,w:RefCounted,b:Dictionary)->PackedVector3Array:
	var vertices:Array[Vector4]=[]
	for vertex in shape.vertices: vertices.append(center+vertex*half)
	return Slice.intersect(vertices,shape.edges,b.normal,b.normal.dot(w.player),b.rows,w.player)

func update_sizing_gauge(w:RefCounted,b:Dictionary)->void:
	var active:bool=w.experience_id=="pip" and w.cell==1 and not w.pip_frame_lesson() and w.grip.held==null and not w.transitioning and w.player.distance_to(Vector4(6.0,-2.5,0.85,6.0))<7.5
	gauge_target.visible=false
	gauge_key.visible=false
	if not active: return
	# The board repeats the slot's limiting Y width and W band. Its live key
	# silhouette uses the real scale; both are centered here so this station
	# teaches size independently from later slot alignment.
	var center:=Vector4(w.Layout.PIP_SLOT_X-0.45,w.Layout.PIP_BOARD_Y,2.1,w.Layout.PIP_DOOR_W)
	var aperture:=_gauge_slice(center,Vector4(0.025,w.Layout.PIP_SLOT_Y_RADIUS,1.25,w.Layout.PIP_SLOT_W_RADIUS),w,b)
	var key_half:Vector4=w.box.half_extents()
	var silhouette:=_gauge_slice(center+Vector4(-0.06,0,0,0),Vector4(0.025,key_half.y,key_half.z,key_half.w),w,b)
	gauge_target.visible=not aperture.is_empty()
	gauge_key.visible=not silhouette.is_empty()
	if gauge_target.visible:
		gauge_target.render({"visible":true,"color":Color("83e9df"),"show_edges":true,"opacity":0.65},aperture)
		gauge_target.surface.visible=false
	if gauge_key.visible:
		var fits:bool=w.pip_size_ready()
		var color:=Color("72f5a3") if fits else Color("ffad69")
		gauge_key.render({"visible":true,"color":color,"show_edges":true,"opacity":0.9},silhouette)
		gauge_key.surface.visible=false

func update_power_circuit(w:RefCounted,b:Dictionary)->void:
	var powered:bool=w.experience_id in ["pip","projected_relay"] and w.circuit_on
	if powered and not power_was_on: power_started_msec=Time.get_ticks_msec()
	power_was_on=powered
	power_trail.visible=powered and w.cell==3 and (w.experience_id=="projected_relay" or w.frame.mode==1) and not w.transitioning
	power_pulse.visible=power_trail.visible
	if not power_trail.visible: return
	var elapsed:float=float(Time.get_ticks_msec()-power_started_msec)*0.001
	if w.experience_id=="projected_relay":
		var start:=FrameTween.project(Vector4(46,0,0.12,3)-w.player,b.rows)
		var finish:=FrameTween.project(Vector4(53,0,0.12,3)-w.player,b.rows)
		_update_line_mesh(power_trail,PackedVector3Array([start,finish]))
		var head:float=46+fmod(elapsed*4.0,7.0)
		_update_line_mesh(power_pulse,PackedVector3Array([FrameTween.project(Vector4(head,0,0.14,3)-w.player,b.rows),FrameTween.project(Vector4(minf(head+0.7,53),0,0.14,3)-w.player,b.rows)]))
		return
	var end_w:float=13.6
	var trail_x:float=minf(w.player.x+0.5,w.bounds_high.x-0.5)
	var start_w:float=minf(w.player.w,end_w)
	var start:=FrameTween.project(Vector4(trail_x,w.player.y,0.10,start_w)-w.player,b.rows)
	var end:=FrameTween.project(Vector4(trail_x,w.player.y,0.10,end_w)-w.player,b.rows)
	var top:=FrameTween.project(Vector4(trail_x,w.player.y,2.6,end_w)-w.player,b.rows)
	var width:=FrameTween.project(Vector4(0.09,0,0,0),b.rows)
	var mesh:=power_trail.mesh as ImmediateMesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for vertex in [start-width,end-width,end+width,start-width,end+width,start+width,end-width,top-width,top+width,end-width,top+width,end+width]:
		mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	var pulse_w:float=start_w+fmod(elapsed*2.4,maxf(0.4,end_w-start_w))
	var pulse:=PackedVector3Array()
	if pulse_w<13.6:
		pulse.append(FrameTween.project(Vector4(trail_x,w.player.y,0.12,pulse_w)-w.player,b.rows))
		pulse.append(FrameTween.project(Vector4(trail_x,w.player.y,0.12,minf(pulse_w+0.38,13.6))-w.player,b.rows))
	_update_line_mesh(power_pulse,pulse)

func _update_line_mesh(instance:MeshInstance3D,vertices:PackedVector3Array)->void:
	var mesh:=instance.mesh as ImmediateMesh
	mesh.clear_surfaces()
	if vertices.is_empty(): return
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for vertex in vertices: mesh.surface_add_vertex(vertex)
	mesh.surface_end()

func update_contact_hints(w:RefCounted,b:Dictionary)->void:
	var enabled:bool=contact_hints and w.experience_id!="projected_relay" and w.cell==3 and not w.transitioning and w.player.distance_to(w.cradle_position)<9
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
