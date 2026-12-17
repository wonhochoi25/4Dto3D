extends PanelContainer
## Side-by-side view of one transformed tesseract. This display has no colliders.
const Shape=preload("res://scripts/core/geometry/generators/tesseract.gd")
const Slice=preload("res://scripts/core/math/slice_4d.gd")
const Hull=preload("res://scripts/rendering/solid_hull_renderer.gd")
const Transform=preload("res://scripts/core/math/transform_4d.gd")
var shape:=Shape.new()
const PLANE_NAMES=["XY","XZ","XW","YZ","YW","ZW"]
var plane_index:=2
var angle:=25.0
var matrix_label:Label
var matrix_visible:=false
var offset:=0.0
var playing:=false
var slice_hull
var project_hull
var viewport_list:Array[SubViewport]=[]
var info:Label
var angle_slider:HSlider
var offset_slider:HSlider
var controls:VBoxContainer
signal practice_finished
var practice_mode:=false
var practice_stage:=0
var practice_angles:=PackedFloat64Array([0,0,0,0,0,0])
var practice_world:RefCounted
var practice_diagram:Control
var practice_views:HBoxContainer
var practice_instruction:Label
var practice_picker:OptionButton
var practice_next:Button
var practice_reset:Button
var practice_angle_label:Label
var practice_left:Button
var practice_right:Button
var practice_columns:Array[VBoxContainer]=[]
var practice_view_titles:Array[Label]=[]
var practice_axis_labels:Array[Label3D]=[]
var practice_depth_materials:Array[StandardMaterial3D]=[]
var practice_plane:Control
var practice_contact:MeshInstance3D
var practice_contact_label:Label3D
var practice_corner:MeshInstance3D
var practice_compare:Button
var practice_compare_first:=false
var practice_compared:=false
var practice_reset_plane:Button
const VIEW_ROWS:Array[Vector4]=[Vector4(1,0,0,0),Vector4(0,0,1,0),Vector4(0,1,0,0)]
const CONTACT_ROWS:Array[Vector4]=[Vector4(1,0,0,0),Vector4(0,0,1,0),Vector4(0,0,0,1)]
func _ready()->void:
	var style:=StyleBoxFlat.new(); style.bg_color=Color("101e2d"); style.set_content_margin_all(20); add_theme_stylebox_override("panel",style)
	controls=VBoxContainer.new(); controls.add_theme_constant_override("separation",12); add_child(controls)
	var title:=Label.new(); title.text="ONE TESSERACT · TWO OPERATIONS     /     V or Close returns"; title.add_theme_font_size_override("font_size",24); controls.add_child(title)
	var row:=HBoxContainer.new(); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; controls.add_child(row)
	for i in range(2):
		var column:=VBoxContainer.new(); column.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(column)
		var label:=Label.new(); label.text=("SLICE · our XYZ view at W = 0" if i==0 else "PROJECTION · the entire tesseract, including hidden corners") if practice_mode else "SLICE · intersection with W = offset" if i==0 else "PROJECTION · all 16 vertices mapped to XYZ"; label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; column.add_child(label)
		if practice_mode:
			practice_columns.append(column); practice_view_titles.append(label)
			label.text="XYZ SLICE · W = 0" if i==0 else "WHOLE OBJECT · PROJECTION"
		var container:=SubViewportContainer.new(); container.stretch=true; container.size_flags_vertical=Control.SIZE_EXPAND_FILL; container.size_flags_horizontal=Control.SIZE_EXPAND_FILL; column.add_child(container)
		var vp:=SubViewport.new(); vp.own_world_3d=true; vp.size=Vector2i(580,350); vp.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE; container.add_child(vp); viewport_list.append(vp)
		var stage:=Node3D.new(); vp.add_child(stage)
		var env:=WorldEnvironment.new(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color("0b1420"); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color.WHITE; e.ambient_light_energy=0.55; e.ambient_light_color=Color("c3dbea"); e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; env.environment=e; stage.add_child(env)
		var light:=DirectionalLight3D.new(); light.rotation_degrees=Vector3(-40,-20,0); light.light_color=Color("ffe5c4"); light.light_energy=1.15; stage.add_child(light)
		var rim:=DirectionalLight3D.new(); rim.rotation_degrees=Vector3(25,145,0); rim.light_color=Color("83bbdf"); rim.light_energy=0.65; stage.add_child(rim)
		var pedestal:=MeshInstance3D.new(); var cylinder:=CylinderMesh.new(); cylinder.top_radius=1.6; cylinder.bottom_radius=1.65; cylinder.height=0.1; pedestal.mesh=cylinder; pedestal.position.y=-1.72
		var metal:=StandardMaterial3D.new(); metal.albedo_color=Color("233b4b"); metal.metallic=0.45; metal.roughness=0.4; pedestal.material_override=metal; stage.add_child(pedestal)
		var accent:=MeshInstance3D.new(); var ring:=TorusMesh.new(); ring.inner_radius=1.52; ring.outer_radius=1.56; accent.mesh=ring; accent.position.y=-1.65
		var glow:=StandardMaterial3D.new(); glow.albedo_color=Color("69d6d3") if i==0 else Color("dfb374"); glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; accent.material_override=glow; stage.add_child(accent)
		var camera:=Camera3D.new(); stage.add_child(camera); camera.position=Vector3(4,3,5); camera.look_at(Vector3.ZERO); camera.projection=Camera3D.PROJECTION_ORTHOGONAL; camera.size=4.8
		var hull:=Hull.new(); stage.add_child(hull); hull.face_material.metallic=0.18; hull.face_material.roughness=0.38
		if practice_mode:
			add_practice_axes(stage)
			if i==1:
				practice_contact=practice_dot(stage,Color("6aef9b"),0.11)
				practice_contact_label=Label3D.new(); stage.add_child(practice_contact_label); practice_contact_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED; practice_contact_label.font_size=32; practice_contact_label.pixel_size=0.008; practice_contact_label.no_depth_test=true; practice_contact_label.text="W contact"; practice_contact_label.hide()
				practice_corner=practice_dot(stage,Color("ff9c8c"),0.08)
		if i==0: slice_hull=hull
		else: project_hull=hull
	info=Label.new(); info.add_theme_font_size_override("font_size",18); controls.add_child(info)
	if practice_mode:
		title.text="PIP · ROTATION WORKSHOP"
		practice_views=row
		setup_practice()
		return
	var plane_row:=HBoxContainer.new(); controls.add_child(plane_row)
	var plane_caption:=Label.new(); plane_caption.text="Rotation plane (all six available):"; plane_row.add_child(plane_caption)
	var picker:=OptionButton.new(); plane_row.add_child(picker)
	for name in PLANE_NAMES: picker.add_item(name)
	picker.selected=plane_index; picker.item_selected.connect(func(i:int): plane_index=i; refresh())
	var label:=Label.new(); label.text="Angle: same transform on both sides (base pose XZ 20°, YW 30°; selected plane overrides)"; controls.add_child(label)
	angle_slider=HSlider.new(); angle_slider.min_value=0; angle_slider.max_value=180; angle_slider.value=angle; controls.add_child(angle_slider); angle_slider.value_changed.connect(func(v:float): angle=v; refresh())
	label=Label.new(); label.text="Slice offset W: move the plane; projection stays unchanged"; controls.add_child(label)
	offset_slider=HSlider.new(); offset_slider.min_value=-1.8; offset_slider.max_value=1.8; offset_slider.step=0.01; controls.add_child(offset_slider); offset_slider.value_changed.connect(func(v:float): offset=v; refresh())
	var button_row:=HBoxContainer.new(); controls.add_child(button_row)
	var play:=Button.new(); play.text="Play / pause rotation"; button_row.add_child(play); play.pressed.connect(func(): playing=not playing)
	var math_button:=Button.new(); math_button.text="Show / hide 5×5 affine matrix"; button_row.add_child(math_button); math_button.pressed.connect(func(): matrix_visible=not matrix_visible; refresh())
	matrix_label=Label.new(); controls.add_child(matrix_label); matrix_label.add_theme_font_size_override("font_size",15); matrix_label.hide()
	var mono:=SystemFont.new(); mono.font_names=PackedStringArray(["Menlo","DejaVu Sans Mono","monospace"]); matrix_label.add_theme_font_override("font",mono)
	var reset:=Button.new(); reset.text="Reset specimen"; button_row.add_child(reset); reset.pressed.connect(func(): playing=false; plane_index=2; picker.selected=2; angle_slider.value=25; offset_slider.value=0; refresh())
	refresh()

func practice_dot(stage:Node3D,color:Color,radius:float)->MeshInstance3D:
	var dot:=MeshInstance3D.new(); stage.add_child(dot)
	var sphere:=SphereMesh.new(); sphere.radius=radius; sphere.height=radius*2.0; dot.mesh=sphere
	var mat:=StandardMaterial3D.new(); mat.albedo_color=color; mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test=true; dot.material_override=mat
	dot.hide(); return dot

func add_practice_axes(stage:Node3D)->void:
	var origin:=Vector3(-1.12,-1.48,1.12)
	var vectors:=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	var names:=["X","Z","Y"]
	var colors:=[Color("ff9c8c"),Color("8dbdfd"),Color("8cd9ae")]
	for i in range(3):
		var line:=MeshInstance3D.new(); stage.add_child(line)
		var mesh:=ImmediateMesh.new(); mesh.surface_begin(Mesh.PRIMITIVE_LINES)
		mesh.surface_add_vertex(origin); mesh.surface_add_vertex(origin+vectors[i]*0.55); mesh.surface_end(); line.mesh=mesh
		var mat:=StandardMaterial3D.new(); mat.albedo_color=colors[i]; mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.no_depth_test=true; line.material_override=mat
		var tag:=Label3D.new(); stage.add_child(tag); tag.text=names[i]; tag.position=origin+vectors[i]*0.7; tag.modulate=colors[i]; tag.font_size=30; tag.pixel_size=0.007; tag.no_depth_test=true; tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		if i==2: practice_axis_labels.append(tag); practice_depth_materials.append(mat)
func refresh()->void:
	if slice_hull==null: return
	var pose:=Transform.new()
	if practice_mode:
		pose.angles=practice_angles.duplicate()
		if practice_stage==4: pose.angles[2]=practice_world.angle
		elif practice_compare_first:
			pose.angles.fill(0); pose.angles[2]=practice_angles[2]
	else:
		pose.angles[1]=20; pose.angles[4]=30; pose.angles[plane_index]=angle
	var vertices:=pose.transform_vertices(shape.vertices)
	var rows:Array[Vector4]=VIEW_ROWS
	var cut:=Slice.intersect(vertices,shape.edges,Vector4(0,0,0,1),offset,rows)
	slice_hull.visible=not cut.is_empty()
	if slice_hull.visible: slice_hull.render({"visible":true,"color":Color("62dbd2"),"show_edges":true},cut)
	var projected:=PackedVector3Array()
	for v in vertices: projected.append(Vector3(v.x,v.z,v.y))
	project_hull.render({"visible":true,"color":Color("e3ad64"),"show_edges":true,"opacity":0.38},projected)
	# Draw the original 32 edges as well: the convex hull alone hides internal
	# projected structure and can misleadingly resemble a slice.
	var mesh:=ImmediateMesh.new(); mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for edge in shape.edges:
		mesh.surface_add_vertex(projected[edge.x]); mesh.surface_add_vertex(projected[edge.y])
	mesh.surface_end()
	var wire=project_hull.get_node_or_null("SourceEdges")
	if wire==null:
		wire=MeshInstance3D.new(); wire.name="SourceEdges"; project_hull.add_child(wire)
		var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color=Color("ffe3ac"); mat.no_depth_test=true; wire.material_override=mat
	wire.mesh=mesh
	wire.visible=not (practice_mode and practice_stage==4)
	if practice_mode:
		practice_corner.visible=practice_stage in [1,2,3]
		practice_corner.position=projected[0]
		practice_contact.visible=practice_stage==4
		practice_contact_label.visible=practice_stage==4
		practice_axis_labels[1].text="W" if practice_stage==4 else "Y"
		practice_axis_labels[1].modulate=Color("e1b2ff") if practice_stage==4 else Color("8cd9ae")
		practice_depth_materials[1].albedo_color=practice_axis_labels[1].modulate
		if practice_stage==4:
			var contact_cut:=Slice.intersect(vertices,shape.edges,Vector4(0,1,0,0),0.0,CONTACT_ROWS)
			project_hull.render({"visible":true,"color":Color("e3ad64"),"show_edges":true},contact_cut)
			practice_contact.position=Vector3(0,0,float(practice_world.contact_probes()[0]))
			practice_contact_label.position=practice_contact.position+Vector3(0,0.35,0.1)
			practice_contact.material_override.albedo_color=Color("6aef9b") if practice_world.circuit_on else Color("ff805d")
		if practice_stage==2: practice_plane.angle=practice_angles[2]; practice_plane.queue_redraw()
		var active:=PackedStringArray()
		for i in range(6):
			if absf(practice_angles[i])>0.01: active.append("%s %.0f°" % [PLANE_NAMES[i],practice_angles[i]])
		info.text="Centre fixed · Size 1.00 · "+("XW only (comparison)" if practice_compare_first else "Applied order: "+(" → ".join(active) if not active.is_empty() else "none"))
	else: info.text="%s %.1f° · W plane %.2f · Slice: %d points · Projection: 16 source vertices / 32 source edges\nn · (v − p) = 0  versus  q = P v      /      shared 5×5 affine transform; no physics in this exhibit" % [PLANE_NAMES[plane_index],angle,offset,cut.size()]
	if matrix_label!=null:
		matrix_label.visible=matrix_visible
		var matrix:=pose.matrix()
		matrix_label.text="M = T(position) · R · S · T(−anchor)   /   column vectors\n"
		for row in range(5):
			for column in range(5): matrix_label.text+="%6.2f   " % matrix[row*5+column]
			matrix_label.text+="\n"
func _process(dt:float)->void:
	if visible and playing: angle_slider.value=fmod(angle+dt*22,180)
	if visible and practice_mode and practice_stage==4:
		var direction:=float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
		if direction!=0: practice_turn(direction*45*dt)

func setup_practice()->void:
	practice_instruction=Label.new(); practice_instruction.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	practice_instruction.add_theme_font_size_override("font_size",21)
	controls.add_child(practice_instruction); controls.move_child(practice_instruction,1)
	practice_diagram=preload("res://game/presentation/contact_diagram.gd").new()
	practice_diagram.custom_minimum_size=Vector2(440,270)
	practice_diagram.practice_display=true
	practice_diagram.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	practice_diagram.size_flags_vertical=Control.SIZE_EXPAND_FILL
	practice_views.add_child(practice_diagram); practice_views.move_child(practice_diagram,0)
	practice_plane=preload("res://game/presentation/pip_rotation_plane.gd").new()
	practice_plane.custom_minimum_size=Vector2(228,260); practice_plane.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	practice_views.add_child(practice_plane); practice_views.move_child(practice_plane,1)
	var row:=HBoxContainer.new(); controls.add_child(row)
	practice_picker=OptionButton.new(); row.add_child(practice_picker)
	for name in PLANE_NAMES: practice_picker.add_item(name)
	practice_picker.item_selected.connect(func(i:int): plane_index=i; angle_slider.set_value_no_signal(practice_angles[i]); practice_compare_first=false; update_practice())
	practice_angle_label=Label.new(); row.add_child(practice_angle_label)
	angle_slider=HSlider.new(); angle_slider.min_value=0; angle_slider.max_value=90; angle_slider.step=1
	angle_slider.custom_minimum_size.y=30; controls.add_child(angle_slider)
	angle_slider.value_changed.connect(func(v:float):
		if practice_stage==0: practice_turn(v-practice_world.angle)
		elif practice_stage!=4: practice_angles[plane_index]=v; practice_compare_first=false; practice_compared=false; update_practice())
	var actions:=HBoxContainer.new(); controls.add_child(actions)
	practice_reset=Button.new(); practice_reset.text="Reset angles"; actions.add_child(practice_reset)
	practice_reset.pressed.connect(func(): practice_angles.fill(0); reset_practice_stage(practice_stage))
	practice_reset_plane=Button.new(); practice_reset_plane.text="Reset selected"; actions.add_child(practice_reset_plane)
	practice_reset_plane.pressed.connect(func(): practice_angles[plane_index]=0; angle_slider.set_value_no_signal(0); practice_compare_first=false; practice_compared=false; update_practice())
	practice_compare=Button.new(); practice_compare.text="Compare XW only"; actions.add_child(practice_compare)
	practice_compare.pressed.connect(func():
		practice_compare_first=not practice_compare_first
		if practice_compare_first: practice_compared=true
		update_practice())
	practice_left=Button.new(); practice_left.text="← Rotate"; actions.add_child(practice_left); practice_left.pressed.connect(func(): practice_turn(-5))
	practice_right=Button.new(); practice_right.text="Rotate →"; actions.add_child(practice_right); practice_right.pressed.connect(func(): practice_turn(5))
	practice_next=Button.new(); practice_next.size_flags_horizontal=Control.SIZE_EXPAND_FILL; actions.add_child(practice_next)
	practice_next.pressed.connect(func():
		if practice_stage==4: practice_finished.emit()
		else: reset_practice_stage(practice_stage+1))
	reset_practice_stage(0)

func reset_practice_stage(stage:int)->void:
	practice_stage=stage
	practice_compare_first=false
	practice_compared=false
	if stage!=3: practice_angles.fill(0)
	if stage==0 or stage==4:
		practice_world=preload("res://game/levels/missing_span/world.gd").new()
		practice_world.player=practice_world.cradle_position+Vector4(-2.0,0,0,0)
		practice_world.box.position=practice_world.cradle_position
		practice_world.contact_offsets=[1.22]; practice_world.lamps=[false]; practice_world.docked=true
		practice_diagram.world=practice_world
		practice_diagram.practice_square=stage==0
		practice_diagram.queue_redraw()
	plane_index=0 if stage==1 or stage==3 else 2
	practice_picker.select(plane_index)
	angle_slider.set_value_no_signal(practice_angles[plane_index])
	update_practice()

func practice_turn(degrees:float)->void:
	if practice_stage not in [0,4]: return
	practice_world.turn(degrees)
	practice_diagram.queue_redraw()
	if practice_stage==0: angle_slider.set_value_no_signal(practice_world.angle)
	update_practice()

func update_practice()->void:
	var contact_stage:=practice_stage in [0,4]
	practice_views.visible=true; practice_diagram.visible=contact_stage
	practice_views.alignment=BoxContainer.ALIGNMENT_CENTER if practice_stage==0 else BoxContainer.ALIGNMENT_BEGIN
	practice_diagram.size_flags_horizontal=Control.SIZE_SHRINK_CENTER if practice_stage==0 else Control.SIZE_EXPAND_FILL
	practice_diagram.custom_minimum_size.x=440 if practice_stage==0 else 310
	practice_columns[0].visible=not contact_stage
	practice_columns[1].visible=practice_stage!=0
	practice_view_titles[1].text="XZW SLICE · THE MOUNTED KEY" if practice_stage==4 else "WHOLE OBJECT · PROJECTION"
	practice_plane.visible=practice_stage==2
	practice_picker.visible=not contact_stage; practice_picker.disabled=practice_stage!=3
	practice_reset_plane.visible=practice_stage==3; practice_compare.visible=practice_stage==3
	practice_compare.text="Show both turns" if practice_compare_first else "Compare XW only"
	practice_left.visible=practice_stage==4; practice_right.visible=practice_stage==4
	angle_slider.visible=practice_stage!=4
	practice_angle_label.text="Square angle %.0f°" % practice_world.angle if contact_stage else "%s angle %.0f°" % [PLANE_NAMES[plane_index],practice_angles[plane_index]]
	practice_instruction.text=["Turn the square until it touches the dot. Its centre and side lengths stay fixed.","Rotate in XY, the floor plane. Z and W stay fixed. Cyan shows our slice; gold is like the whole object's shadow onto XYZ, flattening W. Follow its red corner.","Turn in XW. The square shows how W = 0 cuts it. The cyan cut changes width as you turn, while the real square and tesseract stay the same size.","Keep XW and add another turn (try XY). The angles combine in the order shown below, regardless of when you set them. Compare XW alone to see the difference. Combined turns can help line up several contacts.","Hold → or tap Rotate → until the mounted key reaches its W contact. XZW reveals W. Turning reaches the contact and closes a circuit without resizing. Later, several contacts may need to be reached together."][practice_stage]
	if contact_stage:
		if practice_stage==4: refresh()
		info.text="Fixed size 1.00 · "+("Contact reached!" if practice_world.circuit_on else "Contact out of reach")
		practice_next.disabled=not practice_world.circuit_on
	else:
		refresh()
		var count:=0
		for value in practice_angles:
			if absf(value)>=15: count+=1
		if practice_stage==3:
			var combined:bool=count>=2 and absf(practice_angles[2])>=15
			practice_compare.disabled=not combined
			practice_next.disabled=not combined or not practice_compared
			if absf(practice_angles[2])<15: practice_instruction.text="Select XW and set an angle of at least 15°. Then add another turn, so you can compare their combined effect with XW alone."
		else: practice_next.disabled=count<1
	practice_next.text=["Next: rotate in XY","Next: rotate in XW","Next: combine planes","Next: real contact","Return to your route"][practice_stage]
