extends RefCounted
const Frame = preload("res://game/frame.gd")
const Layout = preload("res://game/relay/layout.gd")
const Grip = preload("res://game/relay/grip.gd")
const Placement = preload("res://hybrid/object_interaction/box_placement_4d.gd")
const SPEED := 4.5
const RUN_SPEED := 7.2
const GRAVITY := 18.0
const JUMP := 6.1
const PLATE := Vector4(140,0,1.0,0)
const CRADLE := Vector4(194,4,4.652,4)
var plate_position:=PLATE
var cradle_position:=CRADLE
var frame := Frame.new()
var player := Vector4(2,0,0.852,0)
var velocity := Vector4.ZERO
var grip := Grip.new(frame.half_size())
var box := Grip.Box.new(Vector4(57,4,4.602,4),Vector4.ONE)
var walls: Array[Dictionary] = []
var grounded := false
var plate_on := false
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
func _init(config: Dictionary = {}) -> void:
	walls.assign(config.get("walls",Layout.build()))
	player=config.get("player",player)
	box.position=config.get("key",box.position)
	cradle_position=config.get("cradle",CRADLE)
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
		if wall.role == "service_gate" and plate_on: continue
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
	cell=clampi(int(player.x/Layout.LENGTH),0,11)
	if int(cell/3)>section and grounded:
		section=int(cell/3); remember(); message="Section checkpoint saved, including conductor and circuit state."
	if player.z < -3 or player.x < -3 or player.w < -5 or player.y < -5: recover()
	won=circuit_on and player.x>217 and player.distance_to(Vector4(218,0,0.85,0))<2.0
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
func deliver() -> void:
	if grip.held!=null: return
	var difference := (box.position-plate_position).abs()
	if difference.x<1.2 and difference.y<1.2 and difference.z<1.0 and difference.w<1.2:
		plate_on=true; message="SERVICE CIRCUIT LATCHED. Pick the conductor up again with T."
	if player.distance_to(cradle_position)>5 or box.position.distance_to(cradle_position)>1.6: return
	if box.scale>1.05: message="Too large for the cradle."; return
	var path := nearby_walls(cradle_position)
	path.append(Placement.bounds(player,frame.half_size()))
	if Placement.safe_fraction(box.position,cradle_position,box.half_extents(),box.half_extents(),path)<1:
		message="Docking path blocked. Pick up with T, stand back and aim toward the gold pad."; return
	var reserved := Vector4(1.6,1.15,1.15,1.6)+frame.half_size()
	for axis in range(4):
		if absf(player[axis]-cradle_position[axis])>reserved[axis]:
			box.position=cradle_position; docked=true; box_velocity=0; turn(0); message="Arrow keys rotate the XW wheel. U unseats if too small."; return
	message="Step back from the cradle before releasing."
func turn(degrees: float) -> void:
	if not docked or player.distance_to(cradle_position)>4.8 or circuit_on: return
	angle=clampf(angle+degrees,0,90)
	var a := deg_to_rad(angle)
	for i in range(2):
		var w := -1.2 if i==0 else 1.2
		lamps[i]=maxf(absf(w*sin(a)),absf(w*cos(a)))<=box.scale+0.025
	if lamps[0] and lamps[1]: circuit_on=true; message="BOTH CONTACTS LIVE. Follow the final fold to the exit."
	revision+=1
func unseat() -> void:
	if player.distance_to(cradle_position)>4.8 or not docked or circuit_on: return
	docked=false; angle=0; lamps=[false,false]; revision+=1
func remember() -> void:
	checkpoint={"player":player,"mode":frame.mode,"gravity":frame.gravity,"box":box.position,"scale":box.scale,"box_gravity":box_gravity,"hold":grip.hold,"plate":plate_on,"docked":docked,"angle":angle,"circuit":circuit_on,"lamps":lamps.duplicate(),"section":section}
func recover() -> void:
	grip.release(); player=checkpoint.player; frame.mode=checkpoint.mode; frame.gravity=checkpoint.gravity
	box.position=checkpoint.box; box.scale=checkpoint.scale; box_gravity=checkpoint.box_gravity
	plate_on=checkpoint.plate; docked=checkpoint.docked; angle=checkpoint.angle; circuit_on=checkpoint.circuit; lamps=checkpoint.lamps.duplicate(); section=checkpoint.section
	if checkpoint.hold!=Grip.Hold.RELEASED: grip.held=box; grip.hold=Grip.Hold.CARRY
	velocity=Vector4.ZERO; box_velocity=0; recoveries+=1; revision+=1
	message="Restored the full section snapshot."
