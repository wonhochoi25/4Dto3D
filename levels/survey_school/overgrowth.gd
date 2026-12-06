extends Node3D
# Batched foliage attached to fixed 4D locations, shared by all tutorial bays.
var last_key: Array = []
var batches: Array[MultiMeshInstance3D] = []
var patches: Array = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 78231
	for kind in range(2):
		var mesh: Mesh
		if kind == 0:
			var leaf := SphereMesh.new()
			leaf.radius = 1.0
			leaf.height = 2.0
			leaf.radial_segments = 8
			leaf.rings = 4
			mesh = leaf
		else:
			var blade := CylinderMesh.new()
			blade.top_radius = 0.0
			blade.bottom_radius = 0.035
			blade.height = 1.0
			blade.radial_segments = 3
			mesh = blade
		var specs: Array = []
		for w in [0.0,3.0,5.8]:
			for station in range(12):
				var x := -6.3+station*1.25
				for side in [-1,1]:
					for j in range((16 if w > 1.0 else 12) if kind == 0 else 78):
						var center := Vector4(x+rng.randf_range(-0.48,0.48),-1.68,(rng.randf_range(-2.65,2.65) if kind == 1 else side*rng.randf_range(1.6,2.65)),w+rng.randf_range(-0.35,0.35))
						# Broad patches with sparse gaps, plus short growth on the walked route.
						var density := 0.52 + 0.25*sin(center.x*1.7+center.z*2.3) + 0.20*sin(center.z*4.1-center.x*0.8)
						if kind == 1 and rng.randf() > density: continue
						var size := rng.randf_range(0.12,0.32) if kind == 0 else lerpf(0.06,0.65,pow(rng.randf(),1.8))
						if kind == 1 and absf(center.z) < 0.45: size *= 0.4
						center.y += size*(0.5 if kind == 1 else rng.randf_range(0.3,1.4))
						specs.append({"p":center,"size":size,"angle":rng.randf_range(-0.65,0.65),"yaw":rng.randf_range(-PI,PI),"width":rng.randf_range(0.3,1.2),"color":Color("#25442c").lerp(Color("#77944a"),rng.randf())})
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = specs.size()
		mm.visible_instance_count = 0
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mm
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.93
		material.albedo_color = Color("#7caa60")
		instance.material_override = material
		add_child(instance)
		batches.append(instance)
		patches.append(specs)

func present(basis: Dictionary, player: Vector4, blend: float, inspecting: bool, boundary: float) -> void:
	visible = not inspecting and blend < 0.995
	if not visible:
		last_key.clear()
		return
	var key := [basis.rows,basis.normal.dot(player),blend,boundary]
	if key == last_key: return
	last_key = key
	var scale_factor := 1.0-smoothstep(0.35,1.0,blend)
	var offset: float = basis.normal.dot(player)
	for kind in range(batches.size()):
		var count := 0
		for spec in patches[kind]:
			var p: Vector4 = spec.p
			if p.x > boundary: continue
			var distance := absf(basis.normal.dot(p)-offset)
			var fade := 1.0-smoothstep(0.45,1.65,distance)
			if fade < 0.02: continue
			var rows: Array = basis.rows
			var point := Vector3(rows[0].dot(p),rows[1].dot(p),rows[2].dot(p))
			var size: float = spec.size*fade*scale_factor
			var dimensions := Vector3(size,size*0.75,size) if kind == 0 else Vector3(fade*scale_factor*spec.width,size,fade*scale_factor*spec.width)
			var orientation := (Basis(Vector3.UP,float(spec.yaw))*Basis(Vector3.FORWARD,float(spec.angle))).scaled(dimensions)
			batches[kind].multimesh.set_instance_transform(count,Transform3D(orientation,point))
			batches[kind].multimesh.set_instance_color(count,spec.color)
			count += 1
		batches[kind].multimesh.visible_instance_count = count
