extends PanelContainer
## Side-by-side view of one transformed tesseract. This display has no colliders.
const Shape=preload("res://scripts/core/geometry/generators/tesseract.gd")
const Slice=preload("res://hybrid/imported/scripts/core/math/slice_4d.gd")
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
func _ready()->void:
	var style:=StyleBoxFlat.new(); style.bg_color=Color("101e2d"); style.set_content_margin_all(20); add_theme_stylebox_override("panel",style)
	controls=VBoxContainer.new(); controls.add_theme_constant_override("separation",12); add_child(controls)
	var title:=Label.new(); title.text="ONE TESSERACT · TWO OPERATIONS     /     V or Close returns"; title.add_theme_font_size_override("font_size",24); controls.add_child(title)
	var row:=HBoxContainer.new(); row.size_flags_vertical=Control.SIZE_EXPAND_FILL; controls.add_child(row)
	for i in range(2):
		var column:=VBoxContainer.new(); column.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(column)
		var label:=Label.new(); label.text="SLICE · intersection with W = offset" if i==0 else "PROJECTION · all 16 vertices mapped to XYZ"; label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; column.add_child(label)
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
		if i==0: slice_hull=hull
		else: project_hull=hull
	info=Label.new(); info.add_theme_font_size_override("font_size",18); controls.add_child(info)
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
func refresh()->void:
	if slice_hull==null: return
	var pose:=Transform.new(); pose.angles[1]=20; pose.angles[4]=30; pose.angles[plane_index]=angle
	var vertices:=pose.transform_vertices(shape.vertices)
	var rows:Array[Vector4]=[Vector4(1,0,0,0),Vector4(0,1,0,0),Vector4(0,0,1,0)]
	var cut:=Slice.intersect(vertices,shape.edges,Vector4(0,0,0,1),offset,rows)
	slice_hull.visible=not cut.is_empty()
	if slice_hull.visible: slice_hull.render({"visible":true,"color":Color("62dbd2"),"show_edges":true},cut)
	var projected:=PackedVector3Array()
	for v in vertices: projected.append(Vector3(v.x,v.y,v.z))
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
	info.text="%s %.1f° · W plane %.2f · Slice: %d points · Projection: 16 source vertices / 32 source edges\nn · (v − p) = 0  versus  q = P v      /      shared 5×5 affine transform; no physics in this exhibit" % [PLANE_NAMES[plane_index],angle,offset,cut.size()]
	if matrix_label!=null:
		matrix_label.visible=matrix_visible
		var matrix:=pose.matrix()
		matrix_label.text="M = T(position) · R · S · T(−anchor)   /   column vectors\n"
		for row in range(5):
			for column in range(5): matrix_label.text+="%6.2f   " % matrix[row*5+column]
			matrix_label.text+="\n"
func _process(dt:float)->void:
	if visible and playing: angle_slider.value=fmod(angle+dt*22,180)
