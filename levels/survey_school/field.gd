extends "res://hybrid/missing_span/world.gd"

const ROOM_LOW := Vector4(-7,-1.8,-2.9,-1)
const ROOM_HIGH := Vector4(9,1.8,2.9,7.4)
const ENTRY_LIGHT := Vector4(-2.1,0,0,0)
const DOOR_LOW := Vector4(-0.28,-1.35,-2.22,2.15)
const DOOR_HIGH := Vector4(0.28,1.35,2.22,3.85)
const SLOT_LOW := Vector4(3.85,-0.64,-0.64,1.95)
const SLOT_HIGH := Vector4(4.15,0.64,0.64,4.05)
const BOARD := Vector4(SLOT_LOW.x-0.035,0,-1.6,3)
const WHEEL := Vector4(6.55,0,0,5.05)
const LANDING := Vector4(WHEEL.x,0,0,3)
const SHUTTER_W := 6.25
const MIN_SIZE := 0.52
const FIT_SIZE := 0.62
const PROBE := 0.72

enum Beat { MOVE, AXES, RESIZE, CARRY, ROTATE }

var progress := 0
var inspected := false
var walked_w := false
var cleared_slot := false
var carried_transfer := false

func _init() -> void:
	super(false)
	add_shell(ROOM_LOW,ROOM_HIGH)
	player = Vector4(-6,0,0,0)
	box.position = Vector4(2.77,0,BOARD.z,3)
	box.scale = 0.85
	box.min_scale = MIN_SIZE
	lamps = [false]
	partition(DOOR_LOW,DOOR_HIGH,"divider")
	partition(SLOT_LOW,SLOT_HIGH,"slot")
	for side in [-1,1]:
		var jaw := WHEEL + Vector4(0,side*0.73,0,0)
		var half := Vector4(0.99,0.06,0.78,1)
		add_wall(jaw-half,jaw+half,"jaw")
	var gate_low := Vector4(ROOM_LOW.x,ROOM_LOW.y,ROOM_LOW.z,SHUTTER_W)
	var gate_high := Vector4(ROOM_HIGH.x,ROOM_HIGH.y,ROOM_HIGH.z,SHUTTER_W+0.20)
	gate = add_wall(gate_low,gate_high,"gate")

func partition(low: Vector4, high: Vector4, kind: String) -> void:
	var panel := Builder.box(Vector4(low.x,ROOM_LOW.y,ROOM_LOW.z,ROOM_LOW.w),Vector4(high.x,ROOM_HIGH.y,ROOM_HIGH.z,ROOM_HIGH.w))
	for piece in Builder.carve(panel,[Builder.box(low,high)]):
		add_wall(piece.min,piece.max,kind)

func doorway_band() -> Vector2:
	var clearance := PLAYER_HALF.w + Placement.SKIN
	return Vector2(DOOR_LOW.w+clearance,DOOR_HIGH.w-clearance)

func at_axis_pad() -> bool:
	# The marker is the entry switch. In YZW, the same marked lane is usable
	# only when W is inside the doorway band. The later transfer uses its own
	# painted landing beside the receiver.
	if progress < Beat.RESIZE:
		if absf(player.x-ENTRY_LIGHT.x)>0.72 or absf(player.z-ENTRY_LIGHT.z)>0.72:
			return false
		if mode == 0:
			return absf(player.w-ENTRY_LIGHT.w)<0.72
		var band := doorway_band()
		return player.w>=band.x and player.w<=band.y
	if progress >= Beat.CARRY and cleared_slot:
		return absf(player.x-LANDING.x)<0.65 and absf(player.z-LANDING.z)<0.72 and absf(player.w-LANDING.w)<0.85
	return false

func inspect() -> void:
	if player.x < DOOR_LOW.x: inspected = true

func fits() -> bool:
	return box.scale <= FIT_SIZE + 0.001

func step(delta: Vector3, forward: Vector3, seconds: float) -> void:
	var before := box.position
	var already_finished := complete
	super(delta,forward,seconds)
	var requested := Space.to_world_delta(delta,mode)
	rim_blocked = grab.hold == Grab.Hold.CARRY and absf(box.position.x-SLOT_LOW.x) < box.scale+0.35 and requested.x>0.001 and box.position.x-before.x < requested.x-0.001
	if progress == Beat.MOVE and player.distance_to(ENTRY_LIGHT)<0.6: progress = Beat.AXES
	if mode == 1 and player.x < DOOR_LOW.x and absf(requested.w)>0.001:
		var band := doorway_band()
		walked_w = walked_w or (player.w >= band.x and player.w <= band.y)
	if progress == Beat.AXES and inspected and walked_w and mode == 0 and player.x > DOOR_HIGH.x+PLAYER_HALF.x:
		progress = Beat.RESIZE
	if progress >= Beat.CARRY and box.position.x-box.scale>SLOT_HIGH.x:
		cleared_slot = true
	complete = already_finished or (powered and player.w > SHUTTER_W+0.53)
	if complete: progress = Beat.ROTATE+1

func change_slice(next: int, forward: Vector3) -> void:
	var previous := mode
	super(next,forward)
	if previous == 0 and mode == 1 and cleared_slot and grab.hold == Grab.Hold.CARRY:
		if absf(player.x-LANDING.x)<0.45 and absf(player.z-LANDING.z)<0.55:
			carried_transfer = true

func interact(action: Grab.Hold, forward: Vector3) -> void:
	if docked: return
	if progress < Beat.RESIZE:
		message = "Reach the workshop first."
		return
	var resizing := grab.hold == Grab.Hold.RESIZE and action == Grab.Hold.RESIZE
	super(action,forward)
	if resizing and progress == Beat.RESIZE:
		if fits(): progress = Beat.CARRY
		else: message = "Aim at the sizing board and step closer until its frame turns green."

func try_dock() -> void:
	var offset := (box.position-WHEEL).abs()
	if offset.x>0.6 or offset.y>0.54 or offset.z>0.6 or offset.w>0.72: return
	if not carried_transfer:
		message = "Carry the tesseract through the slot and change views at the turquoise landing."
		return
	if not fits():
		message = "The cradle needs the same fit as the sizing board."
		return
	var path := walls.duplicate()
	path.append(Placement.bounds(player,PLAYER_HALF))
	var half := box.half_extents()
	var sweep := Vector4(sqrt(2.0),1,1,sqrt(2.0))*box.scale + PLAYER_HALF
	var gap := (player-WHEEL).abs()
	if (gap.x<=sweep.x and gap.y<=sweep.y and gap.z<=sweep.z and gap.w<=sweep.w) or Placement.safe_fraction(box.position,WHEEL,half,half,path)<1:
		message = "Step back and release into the cradle."
		return
	box.position = WHEEL
	docked = true
	progress = Beat.ROTATE
	turn(0)

func at_wheel() -> bool:
	return docked and player.distance_to(WHEEL)<3.6

func contact_origin() -> Vector4:
	return WHEEL

func contact_w(_index: int) -> float:
	return PROBE

func turn(degrees: float) -> void:
	# The shutter interlock holds the wheel at the first successful contact.
	if not powered: super(degrees)
