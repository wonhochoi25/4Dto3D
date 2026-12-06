extends RefCounted

const Space = preload("res://hybrid/imported/scripts/game/puzzle_world.gd")
const Builder = preload("res://hybrid/imported/scripts/campaign/chamber_builder.gd")
const Grab = preload("res://hybrid/object_interaction/grab_controller_4d.gd")
const Placement = Grab.Placement
const START := Vector4(-6.7, 0, -2.4, 0)
const SOURCE := Vector4(-3.6, 0, 0, 0)
const CRADLE := Vector4(4.4, 0, 0, 3)
const PLAYER_HALF := Vector4.ONE * 0.2
const LOW := Vector4(-8, -2, -4, -3)
const HIGH := Vector4(10, 2, 4, 6)
const CONTACTS := [-1.17, 1.22]

var player := START
var box := Grab.Box.new(SOURCE, Vector4.ONE)
var shape := Space.Box4D.new()
var pose := Space.Transform4D.new()
var grab := Grab.new(PLAYER_HALF)
var walls: Array[Dictionary] = []
var gate: Dictionary
var mode := 0
var docked := false
var angle := 0.0
var lamps := [false, false]
var powered := false
var complete := false
var message := ""
var rim_blocked := false

func _init(build_layout := true) -> void:
	box.max_scale = 1.55
	if not build_layout: return
	add_shell(LOW,HIGH)
	var glass := Builder.box(Vector4(-0.2,-2,-4,-3), Vector4(0.2,2,4,6))
	var passage := Builder.box(Vector4(-1,-0.65,-0.65,2.1), Vector4(1,0.65,0.65,3.9))
	for piece in Builder.carve(glass, [passage]):
		add_wall(piece.min, piece.max, "glass")
	add_wall(Vector4(-1.7,-1.1,1.65,-2), Vector4(-0.2,1.1,2,5), "recess")
	for side in [-1, 1]:
		var y: float = side * 1.125
		var center := CRADLE + Vector4(0,y,0,0)
		var half := Vector4(1.65,0.075,1.4,1.65)
		add_wall(center-half, center+half, "jaw")
	gate = add_wall(Vector4(7.8,-2,-4,-3), Vector4(8.0,2,4,6), "gate")

func add_shell(low: Vector4, high: Vector4) -> void:
	var outer_low := low - Vector4.ONE
	var outer_high := high + Vector4.ONE
	for axis in range(4):
		var end := outer_high
		end[axis] = low[axis]
		add_wall(outer_low,end,"shell")
		var begin := outer_low
		begin[axis] = high[axis]
		add_wall(begin,outer_high,"shell")

func add_wall(low: Vector4, high: Vector4, kind: String) -> Dictionary:
	var wall := {"low": low, "high": high, "kind": kind}
	walls.append(wall)
	return wall

func sync_pose() -> void:
	pose.position = box.position
	pose.scale = Vector4.ONE * box.scale
	pose.angles[2] = angle

func slice() -> PackedVector3Array:
	sync_pose()
	var normal := Vector4.ZERO
	var hidden: int = Space.MODES[mode].hidden
	normal[hidden] = 1
	return Space.Slice4D.intersect(pose.transform_vertices(shape.vertices), shape.edges,
		normal, player[hidden], Space.basis_rows(mode))

func slice_with_basis(rows: Array[Vector4], normal: Vector4) -> PackedVector3Array:
	sync_pose()
	var offset := normal.dot(player)
	return Space.Slice4D.intersect(pose.transform_vertices(shape.vertices), shape.edges,
		normal, offset, rows)

## Return the visible slice and each vertex's intrinsic 4D material coordinate.
## The material coordinates stay in the box's unrotated local frame.
func slice_material() -> Dictionary:
	var hidden: int = Space.MODES[mode].hidden
	var normal := Vector4.ZERO
	normal[hidden] = 1.0
	return slice_material_with_basis(Space.basis_rows(mode),normal)

func slice_material_with_basis(rows: Array[Vector4], normal: Vector4) -> Dictionary:
	sync_pose()
	var transformed := pose.transform_vertices(shape.vertices)
	var offset := normal.dot(player)
	var epsilon := 0.000001
	for vertex in transformed:
		epsilon = maxf(epsilon,vertex.distance_to(transformed[0])*0.000001)
	var world_points: Array[Vector4] = []
	var local_points: Array[Vector4] = []
	for i in range(transformed.size()):
		if absf(normal.dot(transformed[i])-offset) <= epsilon:
			append_material_point(world_points,local_points,transformed[i],shape.vertices[i],epsilon)
	for edge in shape.edges:
		var a: float = normal.dot(transformed[edge.x])-offset
		var b: float = normal.dot(transformed[edge.y])-offset
		if (a < -epsilon and b > epsilon) or (b < -epsilon and a > epsilon):
			var t := a/(a-b)
			append_material_point(world_points,local_points,
				transformed[edge.x].lerp(transformed[edge.y],t),
				shape.vertices[edge.x].lerp(shape.vertices[edge.y],t),epsilon)
	var points := PackedVector3Array()
	var coordinates := PackedVector4Array()
	for i in range(world_points.size()):
		var point := world_points[i]
		points.append(Vector3(rows[0].dot(point),rows[1].dot(point),rows[2].dot(point)))
		coordinates.append(local_points[i])
	return {"points":points,"coordinates":coordinates}

static func append_material_point(world_points: Array[Vector4], local_points: Array[Vector4],
		world_point: Vector4, local_point: Vector4, epsilon: float) -> void:
	for existing in world_points:
		if world_point.distance_squared_to(existing) <= epsilon*epsilon:
			return
	world_points.append(world_point)
	local_points.append(local_point)

func change_slice(next: int, forward: Vector3) -> void:
	if next == mode: return
	match grab.try_switch_slice(player, Space.MODES[next], forward, walls):
		Grab.Result.OK:
			mode = next
			message = ""
		Grab.Result.RESIZING: message = "Release with G. Use T to carry between slices."
		_: message = "Transfer blocked. Step clear of the wall and try again."

func step(delta: Vector3, forward: Vector3, seconds: float) -> void:
	var bounds := walls
	if grab.held == null:
		bounds = walls.duplicate()
		var half := box.half_extents()
		# The cradle reserves the full sweep of the mounted wheel for safe operation.
		if docked:
			half.x *= sqrt(2.0)
			half.w *= sqrt(2.0)
		bounds.append(Placement.bounds(box.position, half))
	var requested := Space.to_world_delta(delta, mode)
	var before := box.position
	player = grab.move_player(player, requested, Space.MODES[mode].axes, bounds)
	grab.update(player, Space.MODES[mode], forward, seconds, walls)
	rim_blocked = grab.hold == Grab.Hold.CARRY and absf(box.position.x) < box.scale + 0.24 and (grab.carry_limited or absf((box.position-before).x-requested.x)>0.002)
	complete = powered and player.x > 8.35

func at_wheel() -> bool:
	return docked and player.distance_to(CRADLE) < 3.8 and player.x > 0.4

func interact(action: Grab.Hold, forward: Vector3) -> void:
	message = ""
	if grab.hold == action:
		grab.release()
		try_dock()
		return
	if docked:
		message = "Use U at the wheel to unseat the conductor."
		return
	match grab.pickup(box, action, player, Space.MODES[mode], forward, walls):
		Grab.Result.OK:
			docked = false
			angle = 0
			lamps.fill(false)
		Grab.Result.ALREADY_HOLDING: message = "Release the current grip first."
		_: message = "Aim at the conductor in reach."

func undock() -> void:
	if not at_wheel(): return
	# Return to the indexed orientation inside the reserved sweep volume.
	angle = 0
	docked = false
	lamps = [false,false]
	message = "Conductor unseated. G to resize, T to carry."

func try_dock() -> void:
	var offset := (box.position - CRADLE).abs()
	if offset.x > 1.0 or offset.y > 0.8 or offset.z > 1.0 or offset.w > 0.8: return
	if box.scale > 1.05:
		message = "The conductor exceeds the jaw height."
		return
	var half := box.half_extents()
	var path := walls.duplicate()
	path.append(Placement.bounds(player, PLAYER_HALF))
	if Placement.safe_fraction(box.position, CRADLE, half, half, path) < 1:
		message = "Clear the cradle center before releasing."
		return
	var sweep := Vector4(sqrt(2.0),1,1,sqrt(2.0))*box.scale + PLAYER_HALF
	var gap := (player-CRADLE).abs()
	if gap.x <= sweep.x and gap.y <= sweep.y and gap.z <= sweep.z and gap.w <= sweep.w:
		message = "Step back from the wheel, then place the conductor."
		return
	box.position = CRADLE
	docked = true
	turn(0)

func contact_w(index: int) -> float:
	return CONTACTS[index]

func contact_origin() -> Vector4:
	return CRADLE

func turn(degrees: float) -> void:
	if not at_wheel() and degrees != 0: return
	if not docked: return
	angle = clampf(angle + degrees, 0, 90)
	var a := deg_to_rad(angle)
	for i in range(lamps.size()):
		var w := contact_w(i)
		# Inverse XW rotation of each probe into the tesseract's local frame.
		lamps[i] = maxf(absf(w*sin(a)), absf(w*cos(a))) <= box.scale + 0.002
	if lamps.all(func(lit): return lit) and not powered:
		powered = true
		walls.erase(gate)
