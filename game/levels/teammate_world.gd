extends "res://game/runtime/animated_world.gd"
## Ports the teammate routes onto the same standing motor, grip and slice tween.
const Layout=preload("res://game/levels/teammate_layout.gd")
var tutorial:=true
var bounds_low:=Vector4.ZERO
var bounds_high:=Vector4.ZERO
const COURIER_PERIOD:=10.0
const COURIER_FIRST_ARRIVAL:=5.0
const COURIER_START_X:=Layout.PIP_TRANSFER_X
const COURIER_SPAWN_X:=12.1
const COURIER_HIDDEN_Y:=3.1
const COURIER_HALF:=Vector4(0.48,1.05,0.48,0.48)
var courier_started:=false
var courier_time:=0.0
var courier_miss_until:=0.0
var handoff_started:=false
var handoff_start_time:=0.0
var handoff_origin:=Vector4.ZERO
var pip_demo_returned:=false
var pip_frame_step:=0
var pip_frame_walked:=0
var pip_frame_anchor:=Vector4.ZERO
var pip_carry_step:=0
var pip_resize_step:=0
var pip_rotation_done:=false
var pip_key_carried:=false
var pip_courier_examined:=false
func _init(is_tutorial:=true)->void:
	tutorial=is_tutorial
	var config:=Layout.build(tutorial)
	lights_4d=config.lights; display=config.display; bounds_low=config.low; bounds_high=config.high
	experience_id="pip" if tutorial else "missing_span"
	title="LEARN WITH PIP" if tutorial else "THE MISSING SPAN"
	level_titles=["FOLLOW THE LIGHT","RESIZE THE TESSERACT","CARRY TO THE RECEIVER","WATCH THE COURIER","YOUR TURN"] if tutorial else ["THE SERVICE OPENING","SHAPE THE CONDUCTOR","THE INSTRUMENT BAY","THE MISSING SPAN"]
	contact_offsets=[0.72] if tutorial else [-1.17,1.22]
	lamps=[false] if tutorial else [false,false]
	super(config)
	message="I'm Pip. Follow my light; H offers a practical hint."
func snapshot()->Dictionary:
	var state:Dictionary=super()
	state.courier_started=courier_started
	state.courier_time=courier_time
	state.courier_miss_until=courier_miss_until
	state.handoff_started=handoff_started
	state.handoff_start_time=handoff_start_time
	state.handoff_origin=handoff_origin
	if tutorial:
		state.pip_demo_returned=pip_demo_returned
		state.pip_frame_step=pip_frame_step
		state.pip_frame_walked=pip_frame_walked
		state.pip_frame_anchor=pip_frame_anchor
		state.pip_carry_step=pip_carry_step
		state.pip_resize_step=pip_resize_step
		state.pip_rotation_done=pip_rotation_done
		state.pip_key_carried=pip_key_carried
		state.pip_courier_examined=pip_courier_examined
	return state

func upgrade_save_state(state:Dictionary)->void:
	if not tutorial: return
	# Older saves already contain the physical route, but lack teaching history.
	# Infer only missing progress, leaving the normal save validation in place.
	var old_cell=state.get("cell",0)
	if not old_cell is int: old_cell=0
	var old_shifts=state.get("shifts",0)
	var old_scale=state.get("scale",1.0)
	if not old_scale is float and not old_scale is int: old_scale=1.0
	if not state.has("pip_demo_returned"):
		state.pip_demo_returned=(old_cell is int and old_cell>0) or (old_shifts is int and old_shifts>=2)
	if not state.has("pip_frame_step"): state.pip_frame_step=3 if old_cell>0 else 0
	if not state.has("pip_frame_walked"):
		# A route saved before the movement exercise may already have collected the key.
		if state.get("pip_key_carried",false): state.pip_frame_step=3
		state.pip_frame_walked=3 if state.pip_frame_step>=3 else 1 if state.pip_frame_step>=2 else 0
		state.pip_frame_anchor=state.get("player",Vector4.ZERO)
	if not state.has("pip_carry_step"): state.pip_carry_step=5 if old_cell>1 or old_scale<0.9 else 0
	if not state.has("pip_resize_step"): state.pip_resize_step=3 if old_cell>1 or old_scale<0.9 else 0
	if not state.has("pip_rotation_done"): state.pip_rotation_done=old_cell>=3
	if not state.has("pip_key_carried"):
		var key=state.get("key",Vector4.ZERO)
		var key_moved:bool=key is Vector4 and (absf(key.x-5.0)>0.1 or absf(key.y+2.5)>0.1 or absf(key.w-6.0)>0.1)
		state.pip_key_carried=state.get("hold",0)!=Grip.Hold.RELEASED or (old_scale is float and old_scale<1.0) or (old_cell is int and old_cell>1) or key_moved
	if not state.has("pip_courier_examined"):
		state.pip_courier_examined=state.get("docked",false) or state.get("circuit_on",false)
	# Older courier trips could advance beyond the new observation stop.
	var saved_courier_time=state.get("courier_time",0.0)
	if (saved_courier_time is float or saved_courier_time is int) and saved_courier_time>2.5:
		state.pip_courier_examined=true
func restore(state:Dictionary)->void:
	super(state)
	courier_started=state.get("courier_started",false)
	courier_time=state.get("courier_time",0.0)
	courier_miss_until=state.get("courier_miss_until",0.0)
	handoff_started=state.get("handoff_started",false)
	handoff_start_time=state.get("handoff_start_time",0.0)
	handoff_origin=state.get("handoff_origin",Vector4.ZERO)
	pip_demo_returned=state.get("pip_demo_returned",false)
	pip_frame_step=state.get("pip_frame_step",0)
	pip_frame_walked=state.get("pip_frame_walked",0)
	pip_frame_anchor=state.get("pip_frame_anchor",player)
	pip_carry_step=state.get("pip_carry_step",0)
	pip_resize_step=state.get("pip_resize_step",0)
	pip_rotation_done=state.get("pip_rotation_done",false)
	pip_key_carried=state.get("pip_key_carried",false)
	pip_courier_examined=state.get("pip_courier_examined",false)
func step(direction:Vector3,jump:bool,dt:float,forward:Vector3,sprint:=false)->void:
	if tutorial and courier_started and not circuit_on and not transitioning and not won:
		# Pause the first trip outside the slice until the player examines it with Q.
		if not pip_courier_examined: courier_time=minf(courier_time+dt,2.5)
		# Hold the first visible return while the player is still observing from the start plate.
		elif courier_time<=COURIER_FIRST_ARRIVAL and not docked and pip_at_courier_plate():
			courier_time=minf(courier_time+dt,COURIER_FIRST_ARRIVAL)
		else: courier_time+=dt
	super(direction,jump,dt,forward,sprint)
func request_frame(mode:int,forward:=Vector3.RIGHT)->bool:
	# The tutorial teaches the two frames used by its doorway, slot and W route.
	# Q may still preview every frame; only committing an unrelated one is blocked.
	if tutorial and not transitioning and not won and mode in [2,3] and not ((pip_frame_zone() or frame.mode in [2,3]) and grip.held==null and cell==1):
		message="Try 3 and 4 at the violet gravity marker once you cross the first door." if cell==0 or cell==1 else "This route uses XZW (2) and XYZ (1)."
		return false
	if tutorial and pip_frame_lesson() and mode==3 and (pip_frame_walked&1)==0 and frame.mode==2:
		message="Walk a little along W first. Watch your W coordinate change."
		return false
	if tutorial and pip_frame_lesson() and mode==0 and frame.mode==3 and (pip_frame_walked&2)==0 and pip_frame_zone():
		message="Try walking along W in YZW before returning to XYZ."
		return false
	return super(mode,forward)

func advance_transition(dt:float)->void:
	var was_turning:=transitioning
	super(dt)
	if tutorial and was_turning and not transitioning and frame.mode==0 and from_mode==1 and absf(player.w-2.0)<=0.5:
		pip_demo_returned=true
	if tutorial and was_turning and not transitioning and frame.mode==0 and pip_frame_step==2:
		if (pip_frame_walked&3)==3: pip_frame_step=3; remember()
	if tutorial and was_turning and not transitioning and frame.mode in [2,3] and pip_frame_lesson(): pip_frame_anchor=player
	if tutorial and was_turning and not transitioning and cell==1 and grip.hold==Grip.Hold.CARRY:
		if frame.mode==1 and pip_carry_step==3: pip_carry_step=4
		elif frame.mode==0 and pip_carry_step==4: pip_carry_step=5

func pip_frame_zone()->bool:
	return player.x>0.9 and player.x<3.6 and player.y<-3.0 and absf(player.w-Layout.PIP_DOOR_W)<1.6

func pip_frame_lesson()->bool:
	return cell==1 and pip_frame_step<3

func pip_frame_walk_target()->float:
	return pip_frame_anchor.w+(-0.6 if pip_frame_anchor.w>6.1 else 0.6)

func pip_frame_text()->String:
	if frame.mode==2:
		if not grounded: return "Z is hidden. Gravity now pulls along −X, toward the wall. Let yourself settle."
		if (pip_frame_walked&1)==0: return "The wall is your floor! Walk along the compass arrow until W changes. Z stays fixed."
		return "You've moved along W on a new floor. Press 4 for YZW to bring back Z gravity and hide X."
	if frame.mode==3:
		if pip_frame_step<1: return "In YZW, X is hidden. Press 3 to try XYW and watch how gravity changes when Z disappears."
		if pip_frame_step==1: return "Z is vertical again. Let yourself settle on the ordinary floor."
		if (pip_frame_walked&2)==0: return "Walk along the arrow. W changes, X stays fixed, and Z is up again."
		return "Press 1 for XYZ. Changing which way is down can let you reach a wall or bypass obstacles."
	if absf(player.w-Layout.PIP_DOOR_W)>=1.6: return "The gravity practice marker is at W = 6. Press 2 for XZW and move toward W = 6, then return to XYZ." if frame.mode==0 else "Move toward W = 6, then press 1 for XYZ to reach the gravity practice marker."
	if frame.mode==1: return "Press 1 for XYZ so we can reach the violet gravity practice marker beside the divider."
	if not pip_frame_zone(): return "Follow the compass to the violet gravity marker beside the divider. We'll try the other two frames safely there."
	return "Press 3 for XYW. The game normally chooses Z for gravity. Hide Z and gravity uses X instead. Watch the wall become the floor."

func interact(action:int,forward:Vector3)->void:
	if tutorial and cell==1 and grip.held==null and pip_frame_lesson():
		message="Try the violet gravity marker first. Then we'll pick up the cube."
		return
	if tutorial and cell==1 and grip.held==null and action==Grip.Hold.RESIZE and pip_carry_step<5:
		message="Pick up with T and finish the 2 then 1 carry exercise before resizing."
		return
	if tutorial and cell==1 and grip.hold==Grip.Hold.RESIZE and action==Grip.Hold.RESIZE and pip_resize_step==1:
		message="Keep G active and step away to grow the cube before committing its size."
		return
	var previous_hold:=grip.hold
	var previous_message:=message
	super(action,forward)
	if not tutorial or transitioning or won: return
	if grip.hold==Grip.Hold.CARRY:
		pip_key_carried=true
		if cell==1 and pip_carry_step==0: pip_carry_step=1
		elif cell==1 and pip_carry_step==2: pip_carry_step=3
		if previous_hold!=Grip.Hold.CARRY: courier_miss_until=0.0
	if cell==1 and previous_hold==Grip.Hold.CARRY and grip.hold==Grip.Hold.RELEASED and pip_carry_step==1 and pip_at_board(): pip_carry_step=2
	if previous_hold!=Grip.Hold.RELEASED and grip.hold==Grip.Hold.RELEASED and not docked and message==previous_message:
		message="Size kept. Aim at the tesseract and press T to carry it." if previous_hold==Grip.Hold.RESIZE else "Tesseract released."

func doorway_w_clear()->bool:
	return absf(player.w-Layout.PIP_DOOR_W)+frame.half_size().w<=Layout.PIP_DOOR_W_RADIUS-Placement.SKIN

func doorway_y_clear()->bool:
	return absf(player.y)+frame.half_size().y<=Layout.PIP_DOOR_Y_RADIUS-Placement.SKIN

func doorway_target_w()->float:
	return 2.0 if not pip_demo_returned and player.w<Layout.PIP_DOOR_W-Layout.PIP_DOOR_W_RADIUS else Layout.PIP_DOOR_W

func pip_size_ready()->bool:
	# Leave centering room on either side of the 1.5-wide slot.
	return box.half_extents().y<=Layout.PIP_SLOT_Y_RADIUS-0.10

func pip_slot_y_clear()->bool:
	return absf(box.position.y)+box.half_extents().y<=Layout.PIP_SLOT_Y_RADIUS-Placement.SKIN

func pip_slot_w_clear()->bool:
	return absf(box.position.w-Layout.PIP_DOOR_W)+box.half_extents().w<=Layout.PIP_SLOT_W_RADIUS-Placement.SKIN

func pip_at_board()->bool:
	return absf(player.x-Layout.PIP_BOARD_STAND_X)<=0.65 and absf(player.y-Layout.PIP_BOARD_Y)<=0.65 and absf(player.w-Layout.PIP_DOOR_W)<0.8

func pip_clear_slot()->bool:
	return player.x-frame.half_size().x>Layout.PIP_SLOT_X+0.2 and box.position.x-box.half_extents().x>Layout.PIP_SLOT_X+0.2
func contact_probes()->Array:
	return contact_offsets
func _update_progress()->void:
	if tutorial:
		if cell==4: return
		if circuit_on and player.w>13.25:
			cell=4; section=4; docked=false; grip.release()
			box.position=Layout.PIP_FINAL_KEY; box.scale=1.0; box_velocity=0; box_gravity=2; angle=0
			message="One last puzzle. Use the skills you've learned."; revision+=1; remember()
			return
		if cell==1 and grip.hold==Grip.Hold.RESIZE:
			if pip_resize_step==0 and pip_size_ready(): pip_resize_step=1
			elif pip_resize_step==1 and box.scale>=0.82: pip_resize_step=2
			elif pip_resize_step==2 and pip_size_ready(): pip_resize_step=3
		if pip_frame_zone() and grounded:
			if frame.mode==2 and pip_frame_step==0: pip_frame_step=1
			if frame.mode==3 and pip_frame_step==1: pip_frame_step=2
			if absf(player.w-pip_frame_anchor.w)>=0.45:
				if frame.mode==2 and pip_frame_step==1: pip_frame_walked|=1
				if frame.mode==3 and pip_frame_step==2: pip_frame_walked|=2
		if pip_clear_slot(): small_slot_cleared=true
		cell=0 if player.x<0.5 else 1 if not small_slot_cleared or player.x-frame.half_size().x<=Layout.PIP_SLOT_X+0.2 else 2 if player.w<8.5 and not docked else 3
		if docked and not circuit_on and courier_started:
			if not handoff_started and courier_at_receiver():
				handoff_started=true; handoff_start_time=courier_time; handoff_origin=box.position
				message="Watch the cube: the courier is taking it into hidden Y. Q shows the whole trip."
			if handoff_started:
				var handoff_age:float=courier_time-handoff_start_time
				var lift:float=smoothstep(0.0,1.0,handoff_age)
				var shift:float=smoothstep(1.0,2.0,handoff_age)
				box.position=handoff_origin.lerp(Vector4(cradle_position.x,0,1.45,cradle_position.w),lift)
				box.position.y=lerpf(box.position.y,COURIER_HIDDEN_Y,shift)
				if handoff_age>=2.0:
					lamps[0]=true; circuit_on=true; revision+=1
					message="The cube went into hidden Y with the courier. Follow the green exit rail."
	else:
		cell=0 if player.w<1 and player.x<0 else 1 if not small_slot_cleared else 2 if player.x<5 and not docked else 3
		if box.position.x-box.half_extents().x>0.2: small_slot_cleared=true
		won=circuit_on and player.x>17
	if cell>section and grounded:
		section=cell; remember(); message="Checkpoint saved. B restores player, key and receiver together."
func deliver()->void:
	if tutorial and cell==4:
		var issue:=pip_final_delivery_issue()
		if grip.held==null and issue.is_empty():
			docked=true; won=true; box_velocity=0; revision+=1; message="Tutorial complete!"
		elif player.w>Layout.PIP_FINAL_SLOT+0.5:
			message=issue+" Aim at the cube and press T to try again."
		return
	if tutorial and box.position.x>10.5 and box.position.w>8.5:
		if box.scale>0.8:
			message="The delivery pads need the small cube you carried through the slot."; return
		if absf(box.position.x-cradle_position.x)>0.75 or absf(box.position.w-cradle_position.w)>0.85 or absf(box.position.y)>1.2:
			if absf(box.position.w-cradle_position.w)>0.85 or absf(box.position.x-courier_pad_position(0).x)>1.0: return
			courier_miss_until=courier_time+3.0
			message="No handoff at this pad. Use Q to follow the courier to the other pad; T picks the cube up again."
			return
		# The pad holds the cube where it was released. The courier performs
		# the subsequent movement, so the cube never snaps across the room.
		docked=true; box_velocity=0.0
		courier_miss_until=0.0
		message="Cube placed. Watch the courier come to this pad."
		return
	super()
func courier_phase()->float:
	return fposmod(courier_time,COURIER_PERIOD) if courier_started else 0.0
func pip_courier_arrived()->bool:
	return courier_started and courier_time>=COURIER_FIRST_ARRIVAL
func pip_at_courier_plate()->bool:
	return tutorial and cell==3 and frame.mode==1 and absf(player.x-COURIER_START_X)<0.7 and absf(player.w-cradle_position.w)<0.75 and absf(player.y)<0.65

func start_courier()->bool:
	if courier_started or not pip_at_courier_plate() or transitioning: return false
	courier_started=true; courier_time=0.0; revision+=1
	message="Watch the courier leave the green slice line."
	return true
func courier_start_plate()->Vector4:
	return Vector4(COURIER_START_X,0,0.04,cradle_position.w)
func courier_pad_position(index:int)->Vector4:
	return cradle_position+Vector4(-2.8 if index==0 else 0.0,0,0,0)
func courier_position_at(time:float)->Vector4:
	var t:=fposmod(time,COURIER_PERIOD)
	var x:=COURIER_SPAWN_X
	var y:=0.0
	if t<1.0: pass
	elif t<2.0: y=lerpf(0.0,COURIER_HIDDEN_Y,smoothstep(0.0,1.0,t-1.0))
	elif t<4.0: x=lerpf(COURIER_SPAWN_X,cradle_position.x,smoothstep(0.0,1.0,(t-2.0)/2.0)); y=COURIER_HIDDEN_Y
	elif t<5.0: x=cradle_position.x; y=lerpf(COURIER_HIDDEN_Y,0.0,smoothstep(0.0,1.0,t-4.0))
	elif t<7.5: x=cradle_position.x
	elif t<8.5: x=cradle_position.x; y=lerpf(0.0,COURIER_HIDDEN_Y,smoothstep(0.0,1.0,t-7.5))
	elif t<9.5: x=lerpf(cradle_position.x,COURIER_SPAWN_X,smoothstep(0.0,1.0,t-8.5)); y=COURIER_HIDDEN_Y
	else: y=lerpf(COURIER_HIDDEN_Y,0.0,smoothstep(0.0,1.0,(t-9.5)/0.5))
	return Vector4(x,y,1.75,cradle_position.w)
func courier_position()->Vector4:
	if handoff_started:
		var shift:float=smoothstep(1.0,2.0,courier_time-handoff_start_time)
		return Vector4(cradle_position.x,COURIER_HIDDEN_Y*shift,1.75,cradle_position.w)
	return courier_position_at(courier_phase())
func courier_at_receiver()->bool:
	var phase:=courier_phase()
	return courier_started and phase>=5.0 and phase<7.5
func courier_words()->String:
	if circuit_on: return "DELIVERED\nFOLLOW THE RAIL"
	if handoff_started: return "WATCH THE CUBE\nQ SHOWS HIDDEN Y"
	if courier_miss_until>courier_time: return "NO HANDOFF HERE\nCHECK THE Q PATH"
	if not courier_started: return "ENTER TO START\nWATCH THE COURIER" if pip_at_courier_plate() else "STEP ON THE LIGHT\nWATCH THE COURIER"
	if docked: return "CUBE READY\nWAIT FOR THE COURIER"
	var phase:=courier_phase()
	if phase<1.0: return "WATCH THE COURIER"
	if pip_courier_examined and not pip_courier_arrived(): return "WATCH PAD B\nY RETURNS TO 0"
	if pip_courier_examined and phase>=5.0 and phase<7.5: return "BACK AT Y = 0\nPAD B"
	if phase<4.0: return "GONE?\nQ REVEALS THE PATH"
	if phase<7.5: return "STILL HERE\nWHICH PAD?"
	return "WATCH IT RETURN"
func turn(degrees:float)->void:
	if tutorial: return # The final lesson is the courier handoff, not a contact wheel.
	super(degrees)
func docking_scale()->float:
	if tutorial: return 0.6
	return super()
func receiver_hint()->String:
	if not tutorial: return super()
	if cell==4: return "FINAL RECEIVER · X 13.2 / Y 2.5 / W 19"
	if not courier_started or docked or player.distance_to(cradle_position)>6: return ""
	return "DELIVERY · Q shows which pad the courier reaches. Release the small cube there with T."
func goal()->String:
	if tutorial: return pip_text(0)
	if won: return "Delivery complete. Continue to The Missing Span from the menu." if tutorial else "Observatory circuit restored. The shutter is open."
	if circuit_on: return "Leave the key mounted and follow the green exit rail."
	if docked: return "Watch the courier lift the cube into hidden Y. Q shows the motion." if tutorial else "Bridge both contacts with the rotating conductor."
	return "Shrink the conductor and find the opening along W." if not small_slot_cleared else "Restore the conductor's size and deliver it to the two-contact cradle."
func pip_text(depth:int)->String:
	if transitioning: return "Your position stays fixed while your slice turns."
	if tutorial:
		if won: return "You solved the puzzle! Ready for The Missing Span?"
		if cell==4: return pip_final_text(depth)
		if circuit_on:
			if frame.mode!=1: return "The cube went into hidden Y with the courier and powered the exit. Press 2 for XZW so you can walk out along W."
			return "Hidden delivery complete! Follow the green trail toward W = 13.4 for your final challenge."
		if docked:
			if not courier_started:
				return "Return to the cyan start plate in XZW and press Enter to call the courier." if not pip_at_courier_plate() else "Press Enter to watch the courier leave and return to Pad B."
			if not pip_courier_examined: return pip_courier_text()
			return "Both the cube and courier leave our Y = 0 slice. Q shows them reaching the hidden receiver at Y = 3.1." if handoff_started else "Pad B accepted the cube. Step back and watch the courier collect it."
		if cell==0: return intro_text(depth)
		if cell==1: return pip_frame_text() if pip_frame_lesson() or frame.mode in [2,3] else pip_key_text(depth)
		if cell==2: return pip_transfer_text()
		return pip_courier_text()
	if won: return "Two contacts, one conductor. You restored the missing span using size and real XW rotation."
	if circuit_on:
		return "Both contacts are green. Leave the conductor here and go around it to the shutter." if depth<2 else "In 1 / XYZ, move Y toward −2.5, walk to X13, return Y toward 0, then walk past X17 with W near 3."
	if docked:
		if box.scale<0.84: return "The corners cannot span the gap. U unseats it; aim G toward a distant wall and commit near size 1.0, then dock again."
		return "Hold Right and watch the XW outline. Rotation changes corner reach while size stays fixed." if depth<2 else "Hold Right toward 45°. Both contacts must reach the actual conductor."
	if grip.hold==Grip.Hold.RESIZE:
		return "G keeps apparent size: approach the board to shrink; aim toward a distant surface to enlarge. G again commits, then T carries." if depth<2 else "For the slot, commit at 0.55–0.62. Missing Span needs enlargement afterward to 0.78–1.05."
	if not small_slot_cleared:
		return ["A service opening hides along W. This conductor must be small enough to travel with you.","T carries without changing size; G resizes against a nearby surface. The turquoise board beside the opening is your gauge.","Carry from X−9 to X−4 / Y−2.5. T down → aim + G → approach the divider at X0 → G commit near 0.6, then T carry.","Back away to X−4 and Y0. Press 2 and move W toward 3; press 1 and carry through the opening at X0. Keep facing +X while moving along W."][depth]
	return "The slot needed a small conductor; the missing span needs its reach back. Enlarge in the deep instrument bay." if depth<2 else "Around X3 / Y0 / W3: T down → aim + G → aim slightly up toward a distant wall → G commit near 1.0 → T carry. Stand near X6.2, aim slightly down at the gold cradle X8.8, then T release."

func pip_final_delivery_issue()->String:
	var offset:Vector4=(box.position-Layout.PIP_FINAL_RECEIVER).abs()
	if player.w<=Layout.PIP_FINAL_SLOT+0.5: return "Carry the cube through the slot first."
	if box.scale>0.75: return "The receiver needs a smaller cube."
	if offset.w>=0.85: return "The cube missed the pad along hidden W."
	if offset.x>=0.85 or offset.y>=0.85: return "The cube landed beside the gold pad."
	if offset.z>=1.2: return "Release the cube lower over the pad."
	return ""

func pip_final_text(depth:int)->String:
	if player.w>Layout.PIP_FINAL_SLOT+0.5 and grip.hold==Grip.Hold.RELEASED:
		var find:=pip_find_cube()
		if not find.is_empty(): return find
		var issue:=pip_final_delivery_issue()
		return (issue if not issue.is_empty() else "The cube is down.")+" Aim at the cube and press T to try again."
	if depth==0: return "Bring the new cube through the W slot to the gold receiver at X = 13.2, Y = 2.5, W = 19. H offers help."
	if grip.hold==Grip.Hold.RELEASED and (frame.mode!=1 or absf(player.y-box.position.y)>=box.half_extents().y):
		var find:=pip_find_cube()
		if not find.is_empty(): return find
	if player.w<Layout.PIP_FINAL_SLOT+0.5:
		if frame.mode!=1: return "The opening is ahead along W. Center Y near zero, then press 2 for XZW to make W visible."
		if absf(player.y)>0.65: return "The slot needs the cube in the Y = 0 band. Press 1, center Y near zero, then press 2 again."
		if grip.hold==Grip.Hold.RELEASED and box.scale>0.65: return "The cyan sizing board is beside the opening at X = 15.6. Aim at the new cube and press G. Approach the board to shrink, then press G to keep the size."
		if grip.hold==Grip.Hold.RESIZE: return "The width fits. Press G to keep this size, then T to carry." if pip_size_ready() else "Keep aiming at the cyan board and move closer until the width bar turns green."
		if grip.hold==Grip.Hold.RELEASED: return "Aim at the small cube and press T to carry it."
		if box.scale>0.65: return "Put it down with T. Aim at it and press G, shrink against the board, then G to commit and T to carry."
		if frame.mode!=1: return "Press 2 for XZW and follow the cyan rail along W through the opening. Keep Y near zero."
		return "Center the cube near X = 13.2 and hidden Y = 0. Follow the cyan rail through the narrow opening along W."
	if frame.mode==1 and absf(player.w-Layout.PIP_FINAL_RECEIVER.w)>0.5: return "Follow the cyan rail to the transfer marker at W = 19."
	if frame.mode==1: return "The receiver is along hidden Y. Press 1 for XYZ. Carry toward the gold pad at Y = 2.5 and release with T."
	if absf(player.w-Layout.PIP_FINAL_RECEIVER.w)>0.85: return "Press 2 and reach W = 19 before returning to XYZ."
	return "Aim slightly down at the gold receiver and press T to release the cube onto it."

func pip_key_text(depth:int)->String:
	if grip.hold==Grip.Hold.RESIZE:
		if pip_resize_step==1: return "Green! Back away while aiming at the board. A farther object must grow to keep its apparent size. Watch the width."
		if pip_resize_step==2 and not pip_size_ready(): return "It grew. Bigger keys can reach distant contacts. Approach the board again to turn the gauge green, then keep that size with G."
		if pip_size_ready(): return "Green! The cube fits the slot's width. Press G again to keep this size."
		return "Aim at the cyan board and move closer. G keeps apparent size steady by shrinking the real cube. Stop when its width bar turns green."
	if grip.hold==Grip.Hold.RELEASED:
		var find:=pip_find_cube()
		if not find.is_empty(): return find
		if pip_size_ready(): return "The smaller size is fixed. Aim at the cube and press T to carry it."
		if pip_carry_step==2: return "T releases the cube at the same size. Pick it up again with T for a frame-change experiment."
		if pip_carry_step==3 or pip_carry_step==4: return "Aim at the cube and press T to finish the frame-change experiment."
		if pip_key_carried and (pip_at_board() or box.position.x>=6.0):
			return "Farther objects look smaller. Press G while aiming at the cube, then approach the cyan board. G holds apparent size steady by changing real size."
		if pip_key_carried:
			return "The cube is down. To resize it against the board, aim at it and press T again, then carry it to the cyan floor marker by the board."
		return "This is a four-dimensional cube, a tesseract. Aim at it within three units and press T to carry it at fixed size." if depth<2 else "The cube starts at X5, Y−2.5, W6. In XYZ, move toward it, aim at the copper face and press T."
	if not pip_size_ready():
		if pip_carry_step==3: return "While carrying, press 2. Your coordinates stay fixed; T keeps the cube with you in the new slice at its real size."
		if pip_carry_step==4: return "Size is still 1.00. Press 1 to return. You can bring objects through hidden passages this way."
		if absf(player.w-Layout.PIP_DOOR_W)>0.65:
			return "The sizing board lies at W = 6. Press 2 to reveal W while carrying the cube, then move toward 6." if frame.mode==0 else "Move along W toward 6 to reach the sizing board, then press 1 to reveal its Y position."
		if frame.mode!=0: return "The cyan sizing board is off to the side along Y. Keep holding the cube and press 1 for XYZ to reach it."
		if not pip_at_board(): return "The slot needs a smaller cube. Carry it to the cyan marker by the sizing board."
		return "Put the cube down with T for a carry experiment." if pip_carry_step<5 else "The width bars compare the slot and cube. Put the cube down with T; we'll resize it to fit."
	if not pip_slot_w_clear():
		if frame.mode!=1: return "The cube is small enough, but its hidden W position misses the slot. Press 2 for XZW and move the cube toward W = 6."
		return "Move the held cube along W toward 6. The entire four-dimensional cube must fit inside the opening, including its hidden extent."
	if not pip_slot_y_clear():
		if frame.mode!=0: return "The size fits, but the cube is off-center in hidden Y. Press 1 for XYZ so you can move sideways along Y."
		if player.x>Layout.PIP_BOARD_STAND_X+0.35: return "The cube is small enough, but it is beside the slot. Back away from the wall toward X = 4.6 so there's room to move sideways."
		if absf(player.w-Layout.PIP_DOOR_W)>0.08: return "The size fits; bring the cube toward Y = 0 so it lines up with the slot."
		return "Size fits. Align the whole cube with the copper floor line at Y = 0."
	if box.position.z-box.half_extents().z<Placement.SKIN or box.position.z+box.half_extents().z>Layout.PIP_OPENING_HEIGHT-Placement.SKIN:
		return "Y and W are aligned. Look level to lift the held cube clear of the floor or ceiling, then walk through the opening."
	return "The cube fits both Y and W. Aim through the slot and walk forward with it."

func pip_find_cube()->String:
	if frame.mode==1 and absf(player.w-box.position.w)>0.4:
		return "The cube is at W = %.1f. Move along visible W toward that number, then press 1 to see XYZ at the cube's W position." % box.position.w
	if frame.mode==0 and absf(player.w-box.position.w)>=box.half_extents().w:
		return "The cube is outside this XYZ slice at W = %.1f. Press 2, move along W toward that number, then press 1 to find it in XYZ." % box.position.w
	if frame.mode==1 and absf(player.y-box.position.y)>=box.half_extents().y:
		return "You've reached the cube's W position, but Y is hidden. Press 1 for XYZ, then move toward the cube at Y = %.1f." % box.position.y
	return ""

func pip_transfer_text()->String:
	if grip.hold==Grip.Hold.RESIZE: return "Press G to keep this cube at its current size, then aim and press T to carry it through the transfer."
	if box.scale>0.8:
		return "The receiver needs the small cube. Press T to release it, aim and press G, then approach a nearby wall until size is 0.8 or less." if grip.hold==Grip.Hold.CARRY else "The receiver needs the small cube. Aim at it and press G, walk toward a nearby wall to shrink it, then press G again to commit."
	if grip.hold==Grip.Hold.RELEASED:
		var find:=pip_find_cube()
		return "The station is elsewhere along W. Approach the small copper cube, aim at it and press T to carry it at its fixed size." if find.is_empty() else find
	if frame.mode==0:
		if absf(player.x-COURIER_START_X)>0.5 or absf(player.y)>0.6:
			if absf(player.w-Layout.PIP_DOOR_W)>0.08: return "The courier station is farther along hidden W. Stay in XYZ and reach the transfer landing at X = 10.5, Y = 0."
			return "The courier is farther along hidden W. Follow the copper rail to the cyan transfer marker."
		return "At the transfer marker, keep carrying and press 2 to make W visible."
	if absf(player.y)>0.65: return "You're off-center in hidden Y. Press 1 for XYZ, move toward Y = 0 at the transfer marker, then press 2 again to travel along W."
	if absf(player.x-COURIER_START_X)>0.5:
		return "W is visible now. First move along X to the cyan stripe at X = 10.5, then follow it along W toward the station."
	return "Follow the cyan trail to the start plate at W = 10.1. The cube keeps its size."

func pip_courier_text()->String:
	if frame.mode!=1:
		if absf(player.y)>0.65: return "Center yourself at Y = 0 so the courier station lies in your slice after the turn. Then press 2 for XZW."
		return "The courier travels into Y. Press 2 for XZW so W is visible and Y is hidden during the demonstration."
	if absf(player.y)>0.65: return "The courier station is at Y = 0, outside your current slice. Press 1 for XYZ, center Y at 0, then press 2 again."
	if grip.hold==Grip.Hold.RESIZE: return "Press G again to keep the cube's size, then aim and press T so you can carry it at that size."
	if not courier_started:
		if pip_at_courier_plate(): return "The green map line marks your fixed Y. Gold is the courier. Face the gold pads and press Enter to watch its trip."
		return "The courier can deliver our cube to a hidden receiver. Keep following the cyan trail to W = 10.1."
	if courier_miss_until>courier_time:
		return "This pad misses the courier. It returns to the farther gold Pad B. Aim at the small cube, press T, and carry it to Pad B instead."
	if not pip_courier_examined:
		if courier_time<2.0: return "Watch the gold courier leave the green line. Its Y position changes while yours stays fixed."
		return "The courier moved entirely outside our slice along hidden Y, like the sphere leaving the sheet. Press Q to follow its route."
	if not pip_courier_arrived(): return "Watch Pad B. The courier returns to Y = 0 there and becomes visible again."
	if grip.hold==Grip.Hold.RELEASED:
		var find:=pip_find_cube()
		return "The courier returns to the farther gold Pad B. Aim at your small cube and press T to pick it up, then bring it there. The Echo can show the path again with Q." if find.is_empty() else find
	if box.scale>0.8: return "The delivery pad needs the small cube. Press T to put it down, aim at it and press G. Move toward a nearby surface until its size is below 0.8, then press G again and carry with T."
	if player.x<cradle_position.x-2.2 or absf(player.w-cradle_position.w)>0.45:
		return "The courier returned to our slice at Pad B. Bring our cube to the farther gold pad."
	return "Aim slightly down over Pad B and release the cube with T. The courier will take it into hidden Y."

func intro_text(depth:int)->String:
	if doorway_w_clear():
		if frame.mode==1:
			return "Your whole body fits the doorway's W range. Press 1 for XYZ to see its Y width and walk through."
		if not doorway_y_clear():
			return "The doorway is visible, but you're too far to one side in Y. Move sideways toward Y = 0, then walk through."
		return "The doorway is open and your body fits in hidden W. Walk through the opening. Moving along W brought us to a different XYZ slice."
	if frame.mode==1:
		if doorway_target_w()==2.0:
			if absf(player.w-2.0)<=0.4:
				return "At W ≈ 2! Look toward the purple hologram and press 1. Our XYZ slice will cross it."
			return "We can now walk along W and see the hologram. Y stays fixed instead. Follow the compass toward the purple W = 2 marker."
		if absf(player.w-Layout.PIP_DOOR_W)<=Layout.PIP_DOOR_W_RADIUS:
			return "You can see the opening, but your body still overlaps its W edge. Follow the cyan trail toward W = 6 until your whole body fits."
		return "The doorway is centered at W = 6. Follow the cyan trail toward the opening. It exists in the same world, farther along W."
	if player.x<-5.5 and not pip_demo_returned and shifts==0:
		return "X and Y are floor positions; Z is height. Walk sideways and jump to see them change. W stays fixed. Follow the copper rail." if depth<2 else "WASD walks, Space jumps, and the mouse looks around. Follow the copper rail towards X = −5."
	if not pip_demo_returned and absf(player.w-2.0)>0.5 and shifts==0:
		return "XYZ shows our slice at W = 0. Press 2 to reveal W instead of Y. Your coordinates stay fixed."
	if absf(player.w-2.0)<=0.5:
		return "Look toward the purple hologram. At W = 0 it was outside this XYZ slice; now we're at W ≈ 2. Press Q for the Echo to preview a door farther along W."
	if absf(player.w-Layout.PIP_DOOR_W)<=Layout.PIP_DOOR_W_RADIUS:
		return "You can see the doorway, but your body's hidden W extent is too close to its edge. Press 2 for XZW and move toward W = 6 before trying again."
	return "The doorway lies elsewhere along W. Press Q to preview the hidden opening, or press 2 to make W a walking direction and move toward W = 6."

func pip_preview_text(mode:int)->String:
	if mode not in [0,1]: return "This Echo previews another combination of directions. Press Tab to choose XYZ or XZW, then Enter to switch, or Q to close."
	if cell==0 and mode==1:
		return "Cyan previews XZW. Looking left or right also turns the ghost, changing the preview percentage. The solid wall still blocks us. Press Enter to reveal W and head toward W = 6."
	if cell==3 and courier_started and mode==0:
		if not pip_courier_examined and courier_time<2.0:
			return "Gold shows the whole courier. Watch it move along Y and leave our slice. Then follow its route."
		if not pip_courier_examined: return "Move the mouse left toward 100% XYZ preview to reveal the gold courier's route."
		if handoff_started or circuit_on: return "Watch the gold ghost take our cube away from Y = 0 toward the hidden receiver at Y = 3.1."
		if not pip_courier_arrived(): return "The gold ghost travels along X at Y = 3.1. Watch the map as it returns to Y = 0 at Pad B."
		if docked: return "Pad B meets our slice at Y = 0. Watch the courier collect the cube and take it to the hidden receiver."
		return "The courier is solid again at Y = 0. Close the Echo with Q and deliver our cube to Pad B."
	return "The ghost shows a different view of the same world. Look around with the mouse; moving left or right also turns the ghost. Enter switches to the selected frame, and Q closes the Echo."

func pip_examined_echo(mode:int)->void:
	if tutorial and cell==3 and courier_started and courier_time>=2.0 and mode==0: pip_courier_examined=true

func pip_echo_hint(mode:int,depth:int)->String:
	if depth==1: return "The ghost previews another frame while your live position and walking directions stay fixed."
	if cell==3 and courier_started:
		if mode!=0: return "Press Tab until XYZ is selected."
		if not pip_courier_examined: return "Move the mouse left until the preview reads 80% or more. Watch the route on the map."
		return "Watch the courier return to the green Y = 0 line. Press Q to close Echo and stay in XZW for delivery."
	if cell==0: return "Tab selects XZW. Move the mouse left for a fuller preview, then Enter to switch. Walk along W toward 6."
	return "Tab changes the preview frame. Enter switches to it, or Q closes Echo and keeps your current frame."

func pip_movement_target()->Variant:
	# Movement hints are derived from the physical position and active grip.
	# A null target means the current instruction is a control or observation.
	if won or transitioning or cell==4 or docked and courier_started and not circuit_on: return null
	var target:=player
	if pip_frame_lesson():
		if frame.mode==2 and (pip_frame_walked&1)==0 and grounded or frame.mode==3 and (pip_frame_walked&2)==0 and grounded:
			target.w=pip_frame_walk_target(); return target
		if absf(player.w-Layout.PIP_DOOR_W)>=1.6:
			if frame.mode==1: target.w=Layout.PIP_DOOR_W; return target
			return null
		if frame.mode==0 and not pip_frame_zone(): target.x=2.3; target.y=-3.5; return target
		return null
	if circuit_on:
		if frame.mode!=1: return null
		target.w=13.4; return target
	if cell==0:
		if frame.mode==1:
			if doorway_w_clear() or doorway_target_w()==2.0 and absf(player.w-2.0)<=0.4: return null
			target.w=doorway_target_w(); return target
		if doorway_w_clear():
			if not doorway_y_clear(): target.y=0.0
			else: target.x=0.7
			return target
		if player.x<-5.5 and shifts==0: target.x=-5.4; return target
		return null
	if cell==3 and not courier_started and frame.mode==1 and absf(player.y)<=0.65 and grip.hold!=Grip.Hold.RESIZE:
		target.x=COURIER_START_X; target.w=cradle_position.w; return target
	if cell==3 and frame.mode==0 and absf(player.y)>0.65:
		target.y=0.0; return target
	if grip.hold==Grip.Hold.RELEASED:
		if frame.mode==1 and absf(player.w-box.position.w)>0.4: target.w=box.position.w; return target
		if absf(player[frame.hidden()]-box.position[frame.hidden()])>box.half_extents()[frame.hidden()] or player.distance_to(box.position)<2.7: return null
		return box.position
	if cell==1:
		if grip.hold==Grip.Hold.RESIZE:
			if pip_resize_step==1: target.x=minf(Layout.PIP_BOARD_STAND_X,player.x-1.0); return target
			if pip_size_ready(): return null
			target.x=Layout.PIP_SLOT_X-0.7; return target
		if not pip_size_ready():
			if pip_carry_step in [3,4]: return null
			if frame.mode==1 and absf(player.w-Layout.PIP_DOOR_W)>0.65: target.w=Layout.PIP_DOOR_W; return target
			if frame.mode!=0 or pip_at_board(): return null
			target.x=Layout.PIP_BOARD_STAND_X; target.y=Layout.PIP_BOARD_Y; return target
		if not pip_slot_w_clear():
			if frame.mode!=1: return null
			target.w+=Layout.PIP_DOOR_W-box.position.w; return target
		if not pip_slot_y_clear():
			if frame.mode!=0: return null
			if player.x>Layout.PIP_BOARD_STAND_X+0.35: target.x=Layout.PIP_BOARD_STAND_X
			else: target.y-=box.position.y
			return target
		target.x=Layout.PIP_SLOT_X+0.6; return target
	if grip.hold==Grip.Hold.RESIZE: return null
	if cell==2:
		if box.scale>0.8: return null
		if frame.mode==0:
			if absf(player.x-COURIER_START_X)<=0.5 and absf(player.y)<=0.6: return null
			target.x=COURIER_START_X; target.y=0.0; return target
		if absf(player.y)>0.65: return null
		if absf(player.x-COURIER_START_X)>0.5: target.x=COURIER_START_X
		else: target.w=cradle_position.w
		return target
	if frame.mode!=1: return null
	if not courier_started:
		target.x=COURIER_START_X; target.w=cradle_position.w; return target
	if pip_courier_arrived():
		if player.x<cradle_position.x-2.2 or absf(player.w-cradle_position.w)>0.45:
			target.x=cradle_position.x-2.0; target.w=cradle_position.w; return target
	return null

func pip_focus_target()->Dictionary:
	if won or transitioning: return {}
	if cell==0 and absf(player.w-2.0)<=0.4 and (frame.mode==0 or doorway_target_w()==2.0):
		return {"point":display.slice_demo,"label":"Purple hologram","look":true}
	if cell==3 and not courier_started and pip_at_courier_plate():
		return {"point":courier_position(),"label":"Gold courier","look":true}
	if cell==3 and pip_courier_examined and not pip_courier_arrived() and frame.mode==1:
		return {"point":cradle_position,"label":"Pad B","look":true}
	var target=pip_movement_target()
	if target==null: return {}
	var label:="Next landmark"
	if cell==0: label="Pip" if frame.mode==0 and shifts==0 and player.x<-5.5 else "W = 2" if doorway_target_w()==2.0 else "Doorway"
	elif pip_frame_lesson(): label="W practice" if frame.mode in [2,3] else "Gravity marker"
	elif cell==3 and not courier_started: label="Start plate"
	return {"point":target,"label":label,"look":false}

func pip_hint_detail(depth:int)->String:
	if cell==4:
		if depth==1: return "Use the width gauge and cyan rail to cross the slot. The receiver lies along Y at W = 19."
		if grip.hold==Grip.Hold.RELEASED and player.w>Layout.PIP_FINAL_SLOT+0.5: return "Find the cube, aim at it within three units and press T. Align W near 19 in XZW before switching to XYZ for the pad."
		if player.w<Layout.PIP_FINAL_SLOT+0.5:
			if frame.mode!=1 or absf(player.y)>0.65: return "Use XYZ (1) to center Y near 0, then XZW (2) to travel along W."
			if grip.hold==Grip.Hold.RESIZE: return "Press G now to commit, then aim at the cube and press T." if pip_size_ready() else "Face the board along +W. Walk closer until size is about 0.60 and the bar is green."
			if grip.hold==Grip.Hold.RELEASED: return "Stay in XZW. Approach the visible cube at X = %.1f, W = %.1f. Aim at its face within three units and press %s." % [box.position.x,box.position.w,"T" if pip_size_ready() else "G"]
			if box.scale>0.65: return "Aim at the board near X = 15.6, W = 16.6. T releases, G resizes, G commits, T carries."
			return "Back away from the board if needed, toward W = 13.6. Center X near 13.2 and Y near 0, then carry along +W to 19."
		if absf(player.w-Layout.PIP_FINAL_RECEIVER.w)>0.5: return "In XZW (2), reach W = 19 along the cyan rail before switching to XYZ (1)."
		if frame.mode==1: return "Press 1, face +Y and approach the pad at X = 13.2, Y = 2.5. Aim slightly down and press T."
		return "Stand near X = 13.2, Y = 1, W = 19. Aim down at the pad and release with T."
	if cell==1 and grip.hold==Grip.Hold.RESIZE:
		if depth==2:
			if pip_resize_step==1: return "Keep G active and aim at the board. Back away until Pip confirms growth."
			return "Press G now to keep the green size." if pip_size_ready() else "Keep aiming at the board and stop as soon as the cube's width bar turns green."
		return "The width gauge measures physical size even when the cube looks almost unchanged."
	if depth==2:
		if cell==3 and pip_courier_arrived() and grip.hold==Grip.Hold.CARRY and not circuit_on and frame.mode==1 and player.x>=cradle_position.x-2.2 and absf(player.w-cradle_position.w)<=0.45:
			return "Stand near X = 13.2, W = 10.1. Aim slightly down at Pad B and press T to release."
		var target=pip_movement_target()
		if target!=null:
			var values:=PackedStringArray()
			for axis in frame.axes():
				if axis!=frame.gravity and absf(target[axis]-player[axis])>0.1: values.append("%s = %.1f" % [Frame.AXIS_NAMES[axis],target[axis]])
			if not values.is_empty():
				return "Approach the cube toward "+", ".join(values)+" until within reach." if cell==1 and not pip_frame_lesson() and grip.hold==Grip.Hold.RELEASED else "Use the coordinate HUD to reach "+", ".join(values)+"."
		if cell==1 and pip_frame_lesson(): return "Let gravity settle, then follow the current frame instruction. The highlighted frame key shows which view is active."
		if cell==1 and grip.hold==Grip.Hold.RELEASED: return "The crosshair must be over the visible cube within three units for a grip to start."
	if cell==0:
		return "A frame change preserves all four coordinates. Moving in XZW changes W, while Y stays fixed. In XYZ, W stays fixed instead."
	if cell==1:
		if pip_frame_lesson(): return "The game uses −Z gravity whenever Z is visible. In XYW it uses −X, so the divider becomes the floor."
		if grip.hold==Grip.Hold.RESIZE: return "The gauge compares the real Y widths, so it measures physical size even when the cube looks almost unchanged."
		return "The slot extends along W, too. Both the actual width and the cube's position in Y and W determine whether it can pass."
	if cell==2: return "The copper rail leads along X. The cyan rail then runs along W and appears after changing to XZW."
	return "In XZW, the courier can move along hidden Y without appearing in the slice. The Echo previews that route while your position stays fixed."
func fit_feedback()->String:
	if tutorial:
		if cell==4:
			if player.w<Layout.PIP_FINAL_SLOT:
				if not pip_size_ready(): return "SLOT · Shrink below size 0.65 (width 1.30)."
				if grip.hold==Grip.Hold.RESIZE: return "SIZE READY · Press G to keep it."
				if grip.hold==Grip.Hold.RELEASED: return "SIZE READY · Aim and press T."
				if absf(box.position.y)+box.half_extents().y>0.75-Placement.SKIN: return "ALIGNMENT · Cube is off-center along Y."
				return "SIZE AND Y FIT · Move toward the opening."
			return "RECEIVER · X 13.2 / Y 2.5 / W 19"
		if cell!=1: return ""
		if not pip_size_ready(): return "SLOT · Shrink to 0.65 or smaller for room to align."
		if grip.hold==Grip.Hold.RESIZE and pip_resize_step==1: return "SIZE READY · Now move away to observe growth."
		if grip.hold==Grip.Hold.RESIZE: return "SIZE READY · Press G to keep it."
		if grip.hold!=Grip.Hold.CARRY: return "SIZE READY · Aim and press T."
		if not pip_slot_y_clear(): return "ALIGNMENT · Move toward Y = 0 in XYZ."
		if not pip_slot_w_clear(): return "ALIGNMENT · Move toward W = 6 in XZW."
		return "Y AND W ALIGNED · Keep the cube above the floor."
	if grip.hold!=Grip.Hold.CARRY: return ""
	var slot_x:=8.0 if tutorial else 0.0
	if absf(player.x-slot_x)>5: return ""
	var band_w:=6.0 if tutorial else 3.0
	var radius:=2.6 if tutorial else 1.8
	var h:=box.half_extents()
	if h.y>0.75: return "SLOT · Key too large. G commits a size near 0.6; T keeps it fixed."
	if absf(box.position.y)+h.y>0.75: return "SLOT · Center the key in Y using 1 / XYZ."
	if absf(box.position.w-band_w)+h.w>radius: return "SLOT · Hidden W extent hits the rim. Use 2 / XZW toward W≈%.1f." % band_w
	return "SLOT · Whole key fits Y/W; keep it above the floor."
func ruler_data()->Dictionary:
	var axis:=frame.hidden()
	var low:=Vector4(-0.3,-2.6,0,3.9) if tutorial and cell==0 else Vector4(7.7,-0.75,0,3.4) if tutorial else Vector4(-0.3,-0.75,0,1.2)
	var high:=Vector4(0.3,2.6,4.2,8.1) if tutorial and cell==0 else Vector4(8.3,0.75,4.2,8.6) if tutorial else Vector4(0.3,0.75,4.2,4.8)
	return {"limits":Vector2(bounds_low[axis],bounds_high[axis]),"opening":Vector2(low[axis],high[axis]) if axis!=0 else Vector2.ZERO}

func lesson_cards()->Array:
	return [
		"COORDINATES / X and Y locate you on the floor, Z is height, and W is the fourth spatial direction. In XYZ, W stays fixed. WASD walks, Space jumps, the mouse looks. Follow the copper rail.",
		"SLICES / A sphere passing through a sheet appears as a changing circle. Our three-dimensional slice is part of a four-dimensional world. An object can leave our slice and still exist. Replay the experiment from the menu.",
		"MOVING THROUGH W / W is the fourth spatial direction. Press 2 for XZW to walk in W while Y stays fixed. Follow the compass to the purple marker at W≈2, then press 1 to see the purple cube in XYZ.",
		"THE HIDDEN DOOR / Q previews another slice. Look around to inspect it; horizontal mouse motion also turns the ghost. Tab changes the target and Enter commits it. Follow the cyan trail toward W≈6 in XZW, then press 1 when your body fits and walk through.",
		"FOUR FRAMES / 1 XYZ hides W; 2 XZW hides Y; 3 XYW hides Z and gravity uses −X; 4 YZW hides X and gravity returns to −Z. Try 3 and 4 on the violet marker, then return to 1.",
		"CARRY / Aim + T picks up the tesseract at its current size. T puts it down. Carrying has the same size after a frame change.",
		"RESIZE / G holds approximate apparent size. Nearby surfaces make the object smaller; distant surfaces let it grow. The width bars measure the slot and cube's actual Y widths. At X4.6 / Y−2.5 / W6, aim + G and approach the board at X8. Commit near 0.6 with G, then carry with T.",
		"ROTATION / A turn changes orientation while preserving size and centre. The projection is like the whole object's shadow onto XYZ; the slice shows its intersection at W. All six plane angles combine in a fixed order. On a mounted conductor, arrow keys rotate XW to reach contacts. Replay the workshop from the menu.",
		"CARRY TO THE RECEIVER / T carries at fixed size. Bring the cube to the copper floor line at Y≈0 and through the slot. At the cyan transfer marker, press 2 and follow the cyan trail to the start plate at W≈10.1. Aim down at the gold delivery pad, then T releases.",
		"THE COURIER / XZW shows the courier only when it intersects your Y position. It leaves Y0, travels in X at Y3.1 and returns to Y0 at Pad B. Q reveals its projected route; the map tracks its actual X and Y. Watch it reappear at B, then deliver the cube there. It transports the cube into hidden Y.",
		"YOUR TURN / Bring the new cube through the narrow W opening to the receiver at X13.2 / Y2.5 / W19. Use G to shrink, T to carry and the frame keys to travel. H provides hints."
	]
func current_lesson()->int:
	if cell==4: return lesson_cards().size()-1
	if cell==0:
		if player.x<-5.5 and shifts==0: return 0
		return 3 if pip_demo_returned or doorway_w_clear() else 2
	if cell==1: return 4 if pip_frame_lesson() else 5 if pip_carry_step<5 else 6
	return 7 if cell==2 and not pip_rotation_done else 8 if cell==2 else 9
