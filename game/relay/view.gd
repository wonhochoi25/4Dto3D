extends "res://game/view.gd"
func mesh_box(parent: Node3D, center: Vector3, size: Vector3, color: Color, glow: bool = false) -> MeshInstance3D:
	var node := super.mesh_box(parent, center, size, color, glow)
	if parent == geometry and not glow and minf(size.x, minf(size.y, size.z)) > 0.1:
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://game/relay/stone.gdshader")
		surface.set_shader_parameter("tint", color)
		node.material_override = surface
	return node
