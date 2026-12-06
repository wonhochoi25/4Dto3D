extends "res://scripts/rendering/face_renderer.gd"
## Opaque exterior of the projected convex solid. Cache unchanged point clouds.
const Hull = preload("res://scripts/rendering/projected_hull_3d.gd")
var last_points := PackedVector3Array()
var last_material_coords := PackedVector4Array()
var hull: Dictionary = {}
var description := ""
func update_style(object) -> void:
	super.update_style(object)
	var opacity := 1.0
	if object is Dictionary:
		opacity = float(object.get("opacity",1.0))
	face_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if opacity < 0.999 else BaseMaterial3D.TRANSPARENCY_DISABLED
	face_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED if opacity < 0.999 else BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	face_material.albedo_color = Color(object.color.r,object.color.g,object.color.b,opacity)
	if object is Dictionary and object.has("opacity"):
		original_edge_color = Color(object.color.r,object.color.g,object.color.b,0.7*opacity)
		edge_material.albedo_color = original_edge_color
	if hull.get("dimension",3)<2: edges.visible=true

func render(object, points: PackedVector3Array, material_coords: PackedVector4Array = PackedVector4Array()) -> void:
	if points == last_points and material_coords == last_material_coords and not hull.is_empty():
		update_style(object)
		return
	last_points=points.duplicate()
	last_material_coords=material_coords.duplicate()
	hull=Hull.build(points)
	description=["Projected point (no 3D volume)","Projected line (no 3D volume)","Projected plane (no 3D volume)","Projected 3D convex solid"][hull.dimension]
	var hull_material_coords := PackedVector4Array()
	if material_coords.size() == points.size():
		for hull_vertex in hull.vertices:
			var nearest := 0
			var nearest_distance := INF
			for i in range(points.size()):
				var distance: float = hull_vertex.distance_squared_to(points[i])
				if distance < nearest_distance:
					nearest_distance = distance
					nearest = i
			hull_material_coords.append(material_coords[nearest])
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var custom_data := PackedFloat32Array()
	var facet_data := PackedFloat32Array()
	for tri in hull.triangles:
		var a: Vector3=hull.vertices[tri[0]]
		var b: Vector3=hull.vertices[tri[1]]
		var c: Vector3=hull.vertices[tri[2]]
		var n := (b-a).cross(c-a).normalized()
		vertices.append_array(PackedVector3Array([a,c,b]))
		normals.append_array(PackedVector3Array([n,n,n]))
		if hull_material_coords.size() == hull.vertices.size():
			var facet_axis := facet_axis_for_triangle(hull_material_coords[tri[0]],hull_material_coords[tri[1]],hull_material_coords[tri[2]])
			for index in [tri[0],tri[2],tri[1]]:
				var coordinate: Vector4 = hull_material_coords[index]
				custom_data.append_array(PackedFloat32Array([coordinate.x,coordinate.y,coordinate.z,coordinate.w]))
				facet_data.append(float(facet_axis))
	surface.mesh=null
	if not vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=vertices
		arrays[Mesh.ARRAY_NORMAL]=normals
		var format_flags := 0
		if custom_data.size() == vertices.size()*4:
			arrays[Mesh.ARRAY_CUSTOM0]=custom_data
			arrays[Mesh.ARRAY_CUSTOM1]=facet_data
			format_flags = (RenderingServer.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (RenderingServer.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},format_flags)
		surface.mesh=mesh
	var lines := PackedVector3Array()
	for edge in hull.edges: lines.append_array(PackedVector3Array([hull.vertices[edge[0]],hull.vertices[edge[1]]]))
	if hull.dimension==0 and not hull.vertices.is_empty():
		var p: Vector3=hull.vertices[0]
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]: lines.append_array(PackedVector3Array([p-axis*0.025,p+axis*0.025]))
	edges.mesh=null
	if not lines.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=lines
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
		edges.mesh=mesh
	update_style(object)

func facet_axis_for_triangle(a: Vector4, b: Vector4, c: Vector4) -> int:
	for axis in range(4):
		var value := a[axis]
		if absf(absf(value)-1.0) < 0.0001 and absf(b[axis]-value) < 0.0001 and absf(c[axis]-value) < 0.0001:
			return axis
	return -1

func set_selected(value: bool) -> void:
	super.set_selected(value)
	if hull.get("dimension",3)<2: edges.visible=true
