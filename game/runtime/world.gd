extends RefCounted
const Frame = preload("res://game/runtime/frame.gd")
const Grip = preload("res://game/runtime/interaction/grip.gd")
const Placement = preload("res://game/runtime/interaction/placement.gd")
const SPEED := 4.5
const RUN_SPEED := 7.2
const GRAVITY := 18.0
const JUMP := 6.1
var cradle_position:=Vector4.ZERO
var frame := Frame.new()
var player := Vector4.ZERO
var velocity := Vector4.ZERO
var grip := Grip.new(frame.half_size())
var box := Grip.Box.new(Vector4.ZERO,Vector4.ONE)
var walls: Array[Dictionary] = []
var grounded := false
var docked := false
var circuit_on := false
var lamps := [false,false]
var angle := 0.0
var won := false
var shifts := 0
var recoveries := 0
var section := 0
var cell := 0
var revision := 0
var message := "Follow the copper route. Change frames anywhere with clearance."
var checkpoint: Dictionary = {}
var box_gravity := 2
var box_velocity := 0.0
var elapsed := 0.0
func _init(config: Dictionary) -> void:
	walls.assign(config.walls)
	player=config.player
	box.position=config.key
	cradle_position=config.cradle
	box.min_scale = 0.5; box.max_scale = 1.05
	grip.carry_reach = 3.0; grip.resize_reach = 3.0
	remember()
func slice() -> Dictionary:
	return {"axes":frame.axes(),"hidden":frame.hidden()}
func eye() -> Vector4:
	return player + frame.up()*0.64
func physical_walls() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for wall in walls:
		if wall.role == "final_gate" and circuit_on: continue
		result.append(wall)
	return result
func nearby_walls(center: Vector4, radius: float = 8.0) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for wall in physical_walls():
		if wall.high.x >= center.x-radius and wall.low.x <= center.x+radius: result.append(wall)
	return result
func blocked(p: Vector4, half: Vector4, extra_box := true) -> bool:
	var obstacles := nearby_walls(p)
	if extra_box and grip.held == null: obstacles.append(Placement.bounds(box.position,box.half_extents()))
	return Placement.safe_fraction(p,p,half,half,obstacles) < 1.0
func move_box(p: Vector4, d: Vector4, half: Vector4, axes: Array, obstacles: Array[Dictionary]) -> Vector4:
	for axis in axes:
		var delta := Vector4.ZERO; delta[axis] = d[axis]
		p += delta * Placement.safe_fraction(p,p+delta,half,half,obstacles)
	return p
func switch_frame(mode: int, forward: Vector3 = Vector3.FORWARD) -> bool:
	if mode < 0 or mode > 3 or mode == frame.mode: return false
	var old_mode := frame.mode; var old_g := frame.gravity
	var old_half := frame.half_size()
	var old_position := box.position
	var old_hold := grip.hold
	frame.mode = mode; frame.gravity = Frame.priority_axis(mode)
	if blocked(player,frame.half_size()):
		frame.mode=old_mode; frame.gravity=old_g
		message="Standing orientation blocked. Step clear of the wall."; return false
	grip.player_half=frame.half_size(); grip.body_center=player
	if grip.hold == Grip.Hold.RESIZE: grip.hold = Grip.Hold.CARRY
	var transfer := grip.try_switch_slice(eye(),slice(),forward,nearby_walls(player))
	if transfer == Grip.Result.PATH_BLOCKED:
		# A raised carry pose can clear a stair lip; the shared controller still
		# checks the complete 4D transfer, including the player body.
		transfer = grip.try_switch_slice(eye(),slice(),(forward+Vector3.UP*0.75).normalized(),nearby_walls(player))
	if transfer != Grip.Result.OK:
		frame.mode=old_mode; frame.gravity=old_g; grip.player_half=old_half
		box.position=old_position; grip.hold=old_hold
		message="Cargo transfer blocked (%d). Step into the wider gallery." % transfer; return false
	velocity[frame.hidden()] = 0.0
	grounded = false
	if grip.held!=null: box_gravity=frame.gravity
	shifts+=1; revision+=1
	message="%s · down −%s · player coordinates unchanged" % [Frame.MODES[mode].name,Frame.AXIS_NAMES[frame.gravity]]
	return true
func step(direction: Vector3, jump: bool, dt: float, forward: Vector3, sprint := false) -> void:
	if won: return
	elapsed+=dt
	var obstacles := nearby_walls(player)
	if grip.held == null:
		var half := box.half_extents()
		if docked: half *= Vector4(sqrt(2.0),1,1,sqrt(2.0))
		obstacles.append(Placement.bounds(box.position,half))
	var half := frame.half_size()
	var down := -frame.up()*0.035
	grounded = Placement.safe_fraction(player,player+down,half,half,obstacles)<1.0
	if jump and grounded: velocity[frame.gravity]=JUMP
	velocity[frame.gravity]=maxf(-22,velocity[frame.gravity]-GRAVITY*dt)
	velocity[frame.hidden()]=0.0
	var planar := frame.to_world(Vector3(direction.x,0,direction.z).limit_length(1.0))*(RUN_SPEED if sprint else SPEED)
	var delta := (planar+velocity)*dt
	var before := player
	grip.body_center=player; grip.player_half=half
	if grip.held != null:
		if grip.hold == Grip.Hold.CARRY:
			var obstacles_pair := nearby_walls(player)
			for axis in frame.axes():
				var axis_delta := Vector4.ZERO; axis_delta[axis]=delta[axis]
				var f_player := Placement.safe_fraction(player,player+axis_delta,half,half,obstacles_pair)
				var f_box := Placement.safe_fraction(box.position,box.position+axis_delta,box.half_extents(),box.half_extents(),obstacles_pair)
				if axis==frame.gravity:
					# Cargo resting on a higher stair must not suspend the player.
					if delta[axis]>0:
						var accepted:=axis_delta*minf(f_player,f_box)
						player+=accepted; box.position+=accepted
					else: player+=axis_delta*f_player
				else:
					var accepted := axis_delta*minf(f_player,f_box)
					player+=accepted; box.position+=accepted
		else:
			player=grip.move_player(player,delta,frame.axes(),nearby_walls(player))
	else:
		player=move_box(player,delta,half,frame.axes(),obstacles)
	for axis in frame.axes():
		if absf(player[axis]-before[axis]-delta[axis])>0.0001: velocity[axis]=0
	# Dampen surviving non-gravity momentum without resetting fall on a switch.
	for axis in frame.axes():
		if axis!=frame.gravity: velocity[axis]=move_toward(velocity[axis],0,dt*12)
	grip.body_center=player; grip.player_half=half
	grip.update(eye(),slice(),forward,dt,nearby_walls(player))
	if grip.held != null: box_gravity=frame.gravity; box_velocity=0
	elif not docked:
		box_velocity=maxf(-22,box_velocity-GRAVITY*dt)
		var fall := Vector4.ZERO; fall[box_gravity]=box_velocity*dt
		var old := box.position
		var falling_obstacles:=nearby_walls(box.position)
		falling_obstacles.append(Placement.bounds(player,frame.half_size()))
		box.position=move_box(box.position,fall,box.half_extents(),[box_gravity],falling_obstacles)
		if absf(box.position[box_gravity]-old[box_gravity]-fall[box_gravity])>0.0001: box_velocity=0
	_update_progress()

func _update_progress() -> void:
	pass # Level owns checkpoints and completion.
func interact(action: int, forward: Vector3) -> void:
	if won: return
	grip.body_center=player; grip.player_half=frame.half_size()
	if grip.hold == action:
		grip.release(); box_velocity=0; box_gravity=frame.gravity
		deliver(); revision+=1; return
	if docked:
		message="U removes the conductor from the cradle."; return
	if grip.held!=null:
		message="Press T to put the key down before G resizes it." if grip.hold==Grip.Hold.CARRY else "Press G to commit the size, then aim at the key and T to carry."
		return
	var result := grip.pickup(box,action,eye(),slice(),forward,nearby_walls(player))
	message="Key picked up at fixed size. T puts it down; changing frames keeps its size." if action==Grip.Hold.CARRY else "Resize grip: near wall + walk closer = smaller; distant wall = larger. G commits."
	if result!=Grip.Result.OK: message="Aim at the conductor within three units; release the other grip first."
# The painted pad is a capture region, not a point target. A nearby key is
# centered and a roughly correct size is fitted, with a swept 4D safety check.
const DOCK_HALF=Vector4(2.2,1.4,1.6,1.8)
func docking_scale()->float:
	return 1.0 if box.scale>=0.78 else box.scale
func receiver_hint()->String:
	if docked or player.distance_to(cradle_position)>6: return ""
	return "RECEIVER · Release roughly over the gold pad. It centers the key and fits a roughly large size (0.78–1.05)."
func deliver() -> void:
	if grip.held!=null: return
	if player.distance_to(cradle_position)>6.0: return
	var offset:Vector4=(box.position-cradle_position).abs()
	for axis in range(4):
		if offset[axis]>DOCK_HALF[axis]: return
	var fitted_scale:=docking_scale()
	var path := nearby_walls(cradle_position)
	path.append(Placement.bounds(player,frame.half_size()))
	if Placement.safe_fraction(box.position,cradle_position,box.half_extents(),Vector4.ONE*fitted_scale,path)<1:
		message="Docking path blocked. Put the key over the gold pad with a clear path."; return
	var reserved := Vector4(sqrt(2.0),1,1,sqrt(2.0))*fitted_scale+frame.half_size()+Vector4.ONE*0.02
	for axis in range(4):
		if absf(player[axis]-cradle_position[axis])>reserved[axis]:
			box.position=cradle_position; box.scale=fitted_scale; docked=true; box_velocity=0; turn(0)
			message="Key centered in receiver. Arrow keys rotate the wheel; U unseats an undersized key."; return
	message="Take a small step back to leave room for the wheel."
func turn(degrees: float) -> void:
	if not docked or player.distance_to(cradle_position)>6.0 or circuit_on: return
	angle=clampf(angle+degrees,0,90)
	var a := deg_to_rad(angle)
	var probes:Array=contact_probes()
	for i in range(probes.size()):
		var w:float=probes[i]
		lamps[i]=maxf(absf(w*sin(a)),absf(w*cos(a)))<=box.scale+0.025
	if lamps.all(func(lit): return lit): circuit_on=true; message="CONTACTS LIVE. Follow the green route to the exit."
	revision+=1
func contact_probes()->Array:
	return [-1.2,1.2]
func unseat() -> void:
	if player.distance_to(cradle_position)>6.0 or not docked or circuit_on: return
	docked=false; angle=0; lamps.fill(false); revision+=1
func remember() -> void:
	pass # Concrete level owns its snapshot schema.
func recover() -> void:
	pass
