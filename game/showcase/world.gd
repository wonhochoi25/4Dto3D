extends "res://game/relay/relay_world.gd"
const ExhibitLayout=preload("res://game/showcase/layout.gd")
const TweenFrame=preload("res://game/showcase/frame_tween.gd")
var lights_4d:Array=ExhibitLayout.lights()
var transition:=TweenFrame.new()
var transitioning:=false
var transition_time:=0.0
var transition_duration:=0.9
var from_mode:=0
var to_mode:=0
var pending:Dictionary={}
var preset_used:=false
var small_slot_cleared:=false
const STATE_FIELDS=["player","velocity","grounded","box_gravity","box_velocity","plate_on","docked","circuit_on","lamps","angle","won","shifts","recoveries","section","cell","revision","message","elapsed","small_slot_cleared","preset_used"]
func _init()->void:
	super({"walls":ExhibitLayout.build(lights_4d),"player":Vector4(2,0,0.852,0),"key":Vector4(13,0,1.002,3),"cradle":ExhibitLayout.CRADLE})
	message="Restore the relay. V opens the slice/projection specimen; M shows the math."
func snapshot()->Dictionary:
	var result:Dictionary={}
	for field in STATE_FIELDS:
		var value=get(field); result[field]=value.duplicate() if value is Array else value
	result.mode=frame.mode; result.gravity=frame.gravity; result.key=box.position; result.scale=box.scale; result.hold=grip.hold
	return result
func restore(state:Dictionary)->void:
	for field in STATE_FIELDS: set(field,state[field])
	frame.mode=state.mode; frame.gravity=state.gravity; box.position=state.key; box.scale=state.scale
	grip.held=box if state.hold!=Grip.Hold.RELEASED else null; grip.hold=state.hold
	grip.player_half=frame.half_size(); grip.body_center=player
func request_frame(mode:int,forward:=Vector3.RIGHT)->bool:
	if transitioning or won: return false
	var before:=snapshot()
	if not switch_frame(mode,forward): return false
	pending=snapshot(); restore(before)
	from_mode=frame.mode; to_mode=mode; transition.setup(from_mode,to_mode)
	transition_time=0; transitioning=true
	message="Visual slice rotation · physics paused · endpoint clearance checked"
	return true
func advance_transition(dt:float)->void:
	if not transitioning: return
	transition_time=minf(1,transition_time+dt/maxf(transition_duration,0.001))
	if transition_time>=1:
		restore(pending); pending={}; transitioning=false; revision+=1
func cancel_transition()->void:
	if not transitioning: return
	transitioning=false; pending={}; transition_time=0; message="Transition cancelled at source frame."; revision+=1
func basis()->Dictionary:
	if transitioning: return transition.sample(smoothstep(0.0,1.0,transition_time))
	var rows:=TweenFrame.endpoint(frame.mode)
	var visible:Array[Vector4]=[rows[0],rows[1],rows[2]]
	return {"rows":visible,"normal":rows[3]}
func step(direction:Vector3,jump:bool,dt:float,forward:Vector3,sprint:=false)->void:
	if transitioning: return
	super(direction,jump,dt,forward,sprint)
func interact(action:int,forward:Vector3)->void:
	if transitioning: return
	super(action,forward)
func turn(degrees:float)->void:
	if not transitioning: super(degrees)
func _update_progress()->void:
	cell=0 if player.x<9 else 1 if player.x<22.5 else 2 if player.x<32 else 3
	if box.position.x-box.half_extents().x>22.2: small_slot_cleared=true
	if cell>section and grounded:
		section=cell; remember(); message="Station checkpoint saved. B recovers the player and key together."
	if player.z < -2 or player.x < -2 or player.w < -3.1 or player.y < -5.1: recover()
	won=circuit_on and player.x>45.5
func deliver()->void:
	if grip.held!=null: return
	if box.position.distance_to(cradle_position)>1.6: return
	super()
func recover()->void:
	cancel_transition(); super(); cell=section; grip.player_half=frame.half_size(); grip.body_center=player
func bookmark(station:int)->void:
	cancel_transition(); grip.release(); frame.mode=0; frame.gravity=2
	player=[Vector4(2,0,0.852,0),Vector4(10.7,0,0.852,3),Vector4(24,0,0.852,3),Vector4(33,0,0.852,3)][station]
	box.position=[Vector4(13,0,1.002,3),Vector4(13,0,1.002,3),Vector4(27,0,0.652,3),Vector4(35.3,0,0.652,3)][station]
	box.scale=0.65 if station>=2 else 1.0
	velocity=Vector4.ZERO; box_velocity=0; box_gravity=2; grounded=false
	docked=false; circuit_on=false; lamps=[false,false]; angle=0; won=false; section=station; cell=station
	small_slot_cleared=station>=2; preset_used=true; revision+=1; remember()
	message="PRESENTER PRESET %d · authored recovery state, not a played solution" % (station+1)
