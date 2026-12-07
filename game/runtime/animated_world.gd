extends "res://game/runtime/world.gd"
## One animated frame transaction and checkpoint model for every maintained level.
const TweenFrame=preload("res://game/presentation/frame_tween.gd")
var lights_4d:Array=[]
var transition:=TweenFrame.new()
var transitioning:=false
var transition_time:=0.0
var transition_duration:=0.9
var from_mode:=0
var to_mode:=0
var pending:Dictionary={}
var preset_used:=false
var small_slot_cleared:=false
var experience_id:="relay"
var title:="THE FOLDED RELAY"
var supports_presets:=false
var level_titles:Array=["THE MOVING SLICE","THE KEY AND THE SLOT","FOLDED SERVICE LOOP","THE CONTACT CROWN"]
var contact_offsets:Array=[-1.2,1.2]
var display:Dictionary={}
const STATE_FIELDS=["player","velocity","grounded","box_gravity","box_velocity","docked","circuit_on","lamps","angle","won","shifts","recoveries","section","cell","revision","message","elapsed","small_slot_cleared","preset_used"]
func _init(config:Dictionary)->void:
	super(config)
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
func recover()->void:
	cancel_transition()
	var count:=recoveries+1
	restore(checkpoint.duplicate(true)); recoveries=count; cell=section
	velocity=Vector4.ZERO; box_velocity=0; revision+=1
	message="Recovered the player, key and mechanism together."
func remember()->void:
	checkpoint=snapshot()
	if checkpoint.hold==Grip.Hold.RESIZE: checkpoint.hold=Grip.Hold.CARRY
