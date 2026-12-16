extends "res://game/runtime/animated_world.gd"
## Ports the teammate routes onto the same standing motor, grip and slice tween.
const Layout=preload("res://game/levels/teammate_layout.gd")
var tutorial:=true
var bounds_low:=Vector4.ZERO
var bounds_high:=Vector4.ZERO
const COURIER_PERIOD:=10.0
const COURIER_START_X:=10.5
const COURIER_HIDDEN_Y:=3.1
var courier_started:=false
var courier_time:=0.0
var courier_miss_until:=0.0
var handoff_started:=false
var handoff_start_time:=0.0
var handoff_origin:=Vector4.ZERO
func _init(is_tutorial:=true)->void:
	tutorial=is_tutorial
	var config:=Layout.build(tutorial)
	lights_4d=config.lights; display=config.display; bounds_low=config.low; bounds_high=config.high
	experience_id="pip" if tutorial else "missing_span"
	title="LEARN WITH PIP" if tutorial else "THE MISSING SPAN"
	level_titles=["FOLLOW THE LIGHT","RESIZE THE TESSERACT","CARRY TO THE RECEIVER","WATCH THE COURIER"] if tutorial else ["THE SERVICE OPENING","SHAPE THE CONDUCTOR","THE INSTRUMENT BAY","THE MISSING SPAN"]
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
	return state
func restore(state:Dictionary)->void:
	super(state)
	courier_started=state.get("courier_started",false)
	courier_time=state.get("courier_time",0.0)
	courier_miss_until=state.get("courier_miss_until",0.0)
	handoff_started=state.get("handoff_started",false)
	handoff_start_time=state.get("handoff_start_time",0.0)
	handoff_origin=state.get("handoff_origin",Vector4.ZERO)
func step(direction:Vector3,jump:bool,dt:float,forward:Vector3,sprint:=false)->void:
	if tutorial and courier_started and not circuit_on and not transitioning and not won: courier_time+=dt
	super(direction,jump,dt,forward,sprint)
func request_frame(mode:int,forward:=Vector3.RIGHT)->bool:
	# The tutorial teaches the two frames used by its doorway, slot and W route.
	# Q may still preview every frame; only committing an unrelated one is blocked.
	if tutorial and not transitioning and not won and mode in [2,3]:
		message="This lesson uses XZW (2) to follow W, then XYZ (1) to cross." if cell==0 else "This route uses XZW (2) and XYZ (1)." if cell==3 else "This lesson uses XYZ (1) and XZW (2)."
		return false
	return super(mode,forward)
func contact_probes()->Array:
	return contact_offsets
func _update_progress()->void:
	if tutorial:
		cell=0 if player.x<0.5 else 1 if not small_slot_cleared else 2 if player.w<8.5 and not docked else 3
		if box.position.x-box.half_extents().x>8.2: small_slot_cleared=true
		won=circuit_on and player.w>13.25
		if cell==3 and not courier_started and absf(player.x-COURIER_START_X)<1.15 and absf(player.w-cradle_position.w)<0.75:
			courier_started=true; courier_time=0.0; revision+=1
			message="Watch: the courier will leave this slice and appear at a delivery pad."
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
	if tutorial and box.position.x>10.5 and box.position.w>8.5:
		if box.scale>0.8:
			message="The delivery pads need the small cube you carried through the slot."; return
		if absf(box.position.x-cradle_position.x)>0.75 or absf(box.position.w-cradle_position.w)>0.85 or absf(box.position.y)>1.2:
			courier_miss_until=courier_time+3.0
			message="No handoff at this pad. Use Q to follow the courier to the other pad; T picks the cube up again."
			return
		# The pad holds the cube where it was released. The courier performs
		# the subsequent movement, so the cube never snaps across the room.
		docked=true; box_velocity=0.0
		message="Cube placed. Watch the courier come to this pad."
		return
	super()
func courier_phase()->float:
	return fposmod(courier_time,COURIER_PERIOD) if courier_started else 0.0
func courier_start_plate()->Vector4:
	return Vector4(COURIER_START_X,0,0.04,cradle_position.w)
func courier_pad_position(index:int)->Vector4:
	return cradle_position+Vector4(-2.8 if index==0 else 0.0,0,0,0)
func courier_position_at(time:float)->Vector4:
	var t:=fposmod(time,COURIER_PERIOD)
	var x:=COURIER_START_X
	var y:=0.0
	if t<1.0: pass
	elif t<2.0: y=lerpf(0.0,COURIER_HIDDEN_Y,smoothstep(0.0,1.0,t-1.0))
	elif t<4.0: x=lerpf(COURIER_START_X,cradle_position.x,smoothstep(0.0,1.0,(t-2.0)/2.0)); y=COURIER_HIDDEN_Y
	elif t<5.0: x=cradle_position.x; y=lerpf(COURIER_HIDDEN_Y,0.0,smoothstep(0.0,1.0,t-4.0))
	elif t<7.5: x=cradle_position.x
	elif t<8.5: x=cradle_position.x; y=lerpf(0.0,COURIER_HIDDEN_Y,smoothstep(0.0,1.0,t-7.5))
	elif t<9.5: x=lerpf(cradle_position.x,COURIER_START_X,smoothstep(0.0,1.0,t-8.5)); y=COURIER_HIDDEN_Y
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
	if not courier_started: return "STEP ON THE LIGHT\nWATCH THE COURIER"
	if docked: return "CUBE READY\nWAIT FOR THE COURIER"
	var phase:=courier_phase()
	if phase<1.0: return "WATCH THE COURIER"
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
	if not courier_started or docked or player.distance_to(cradle_position)>6: return ""
	return "DELIVERY · Q shows which pad the courier reaches. Release the small cube there with T."
func goal()->String:
	if won: return "Delivery complete. Continue to The Missing Span from the menu." if tutorial else "Observatory circuit restored. The shutter is open."
	if circuit_on: return "Leave the key mounted and follow the green exit rail."
	if docked: return "Watch the courier lift the cube into hidden Y. Q shows the motion." if tutorial else "Bridge both contacts with the rotating conductor."
	if tutorial: return ["Follow Pip's marker, then find the doorway along W.","Make the copper tesseract fit the turquoise slot.","Carry through the slot, then follow W to the receiver.","Step on the light, watch the courier, then use Q to choose its arrival pad."][cell]
	return "Shrink the conductor and find the opening along W." if not small_slot_cleared else "Restore the conductor's size and deliver it to the two-contact cradle."
func pip_text(depth:int)->String:
	if transitioning: return "Your coordinates stay fixed while the three-dimensional slice rotates. The same animation and clearance checks work in every level."
	if won: return "You delivered the tesseract. P opens the menu: try The Missing Span next." if tutorial else "Two contacts, one conductor. You restored the missing span using size and real XW rotation."
	if circuit_on:
		return ("The cube traveled with the courier through hidden Y. Follow the green rail along W." if depth<2 else "Stay in XZW. Pass beside the pad near X10.5, then follow the green rail beyond W13.3.") if tutorial else ("Both contacts are green. Leave the conductor here and go around it to the shutter." if depth<2 else "In 1 / XYZ, move Y toward −2.5, walk to X13, return Y toward 0, then walk past X17 with W near 3.")
	if docked:
		if not tutorial and box.scale<0.84: return "The corners cannot span the gap. U unseats it; aim G toward a distant wall and commit near size 1.0, then dock again."
		if tutorial: return "Watch the cube lift into the courier. It then travels into hidden Y; Q shows its full position."
		return "Hold Right and watch the XW outline. Rotation changes corner reach while size stays fixed." if depth<2 else "Hold Right toward 45°. The tutorial needs one actual contact; Missing Span needs both. No weight changes are involved."
	if grip.hold==Grip.Hold.RESIZE:
		return "G keeps apparent size: approach the board to shrink; aim toward a distant surface to enlarge. G again commits, then T carries." if depth<2 else "For the slot, commit at 0.55–0.62. Missing Span needs enlargement afterward to 0.78–1.05; the tutorial uses the same small key at its receiver."
	if tutorial:
		if cell==0:
			if player.w>=3.9 and player.w<=8.1:
				return "The doorway is open here. In XYZ, walk through it." if frame.mode==0 else "You are in the doorway's W band. Press 1 for XYZ, then walk through."
			return ["I'm Pip. Follow the copper rail to the turquoise marker. Q previews other axes; Enter switches to the selected axes.","Select XZW in Q and press Enter to make W a walking direction. Walk along the turquoise stripe, then press 1 for XYZ.","Facing +X: in XZW, hold D until W≈6. Press 1 for XYZ and walk through the doorway at X0.","The doorway band is W≈3.9–8.1; aim near W6. Switch between XYZ and XZW wherever your body has clearance."][depth]
		if cell==1: return ["The copper key is beside the sizing board. Aim + T carries it; aim + G starts the resize grip.","Bring the key near the board beside the turquoise slot. T puts down; G resizes. Step closer until the key fits.","Key: X5 / Y−2.5 / W6. Carry toward X4.6 at Y−2.5, T down → aim + G → approach the wall at X8 → G commit near 0.6.","After G commits, aim + T. Back away to X4.6, return Y toward 0, and pass the slot at X8 with W near 6."][depth]
		if cell==2: return "Follow the turquoise stripe along W while carrying. Keep the cube at its delivery size." if depth<2 else "After the slot, walk to X10.5 / Y0 / W6. Press 2 and strafe along W toward 10.1, facing +X."
		return "Step on the lit plate. Watch the courier disappear, then use Q to see its path and choose a pad." if depth<2 else "Stay in XZW. The courier starts near X10.5 / W10.1 and reaches one of two pads. Q shows the cube, pads and 4D path. Place the cube on the arrival pad with T; a wrong pad lets you try again."
	if not small_slot_cleared:
		return ["A service opening hides along W. This conductor must be small enough to travel with you.","T carries without changing size; G resizes against a nearby surface. The turquoise board beside the opening is your gauge.","Carry from X−9 to X−4 / Y−2.5. T down → aim + G → approach the divider at X0 → G commit near 0.6, then T carry.","Back away to X−4 and Y0. Press 2 and move W toward 3; press 1 and carry through the opening at X0. Keep facing +X while moving along W."][depth]
	return "The slot needed a small conductor; the missing span needs its reach back. Enlarge in the deep instrument bay." if depth<2 else "Around X3 / Y0 / W3: T down → aim + G → aim slightly up toward a distant wall → G commit near 1.0 → T carry. Stand near X6.2, aim slightly down at the gold cradle X8.8, then T release."
func fit_feedback()->String:
	if tutorial and cell==3: return ""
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
		"FOLLOW THE LIGHT / Mouse looks; WASD walks; Space jumps. Follow the copper rail to Pip's turquoise marker. F opens a paused orbit view.",
		"THE HIDDEN DOOR / Press 2 for XZW. Facing +X, D walks along +W. At W≈6, press 1 for XYZ and walk through X0. A frame change keeps all player coordinates unchanged.",
		"RESIZE / At X5 / Y−2.5 / W6, aim + T carries the key. T down → aim + G. Walk toward the nearby board at X8 until size is about 0.6, then G commits.",
		"CARRY TO THE RECEIVER / T carries at fixed size. Return Y toward 0 and pass X8. At X10.5, press 2 and move W toward 10.1, keeping the key in front along +X. Aim down at the gold receiver, then T releases.",
		"THE COURIER / In XZW, step on the lit plate near X10.5 / W10.1. The courier vanishes into hidden Y and appears at one of two pads. Q shows its continuous path, both pads and your cube. Put the cube on the arrival pad with T. If you choose the other pad, pick it up and try again. Follow the green exit rail after collection."
	]
func current_lesson()->int:
	if cell==0: return 0 if player.x<-5.5 else 1
	return cell+1
