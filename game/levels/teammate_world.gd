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
var cube_origin:=Vector4.ZERO
var pulse_locked:=false
var pulse_time:=0.0
var pulse_origin:=Vector4.ZERO
var pulse_misses:=0
var echo_active:=false
func _init(is_tutorial:=true)->void:
	tutorial=is_tutorial
	var config:=Layout.build(tutorial)
	lights_4d=config.lights; display=config.display; bounds_low=config.low; bounds_high=config.high
	experience_id="pip" if tutorial else "missing_span"
	title="LEARN WITH PIP" if tutorial else "THE MISSING SPAN"
	level_titles=["FOLLOW THE LIGHT","RESIZE THE TESSERACT","CARRY TO THE RECEIVER","TRACK THE CUBE"] if tutorial else ["THE SERVICE OPENING","SHAPE THE CONDUCTOR","THE INSTRUMENT BAY","THE MISSING SPAN"]
	contact_offsets=[0.72] if tutorial else [-1.17,1.22]
	lamps=[false] if tutorial else [false,false]
	super(config)
	message="I'm Pip. Follow my light; H offers a practical hint."
func snapshot()->Dictionary:
	var state:Dictionary=super()
	state.courier_started=courier_started
	state.courier_time=courier_time
	state.cube_origin=cube_origin
	state.pulse_locked=pulse_locked
	state.pulse_time=pulse_time
	state.pulse_origin=pulse_origin
	state.pulse_misses=pulse_misses
	return state
func restore(state:Dictionary)->void:
	super(state)
	courier_started=state.get("courier_started",false)
	courier_time=state.get("courier_time",0.0)
	cube_origin=state.get("cube_origin",Vector4.ZERO)
	pulse_locked=state.get("pulse_locked",false)
	pulse_time=state.get("pulse_time",0.0)
	pulse_origin=state.get("pulse_origin",Vector4.ZERO)
	pulse_misses=state.get("pulse_misses",0)
func step(direction:Vector3,jump:bool,dt:float,forward:Vector3,sprint:=false)->void:
	if tutorial and courier_started and not circuit_on and not transitioning and not won:
		if pulse_locked: pulse_time+=dt
		else: courier_time+=dt*(0.4 if echo_active else 1.0)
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
		cell=0 if player.x<0.5 else 1 if not small_slot_cleared else 2 if player.w<8.5 else 3
		if box.position.x-box.half_extents().x>8.2: small_slot_cleared=true
		won=circuit_on and player.w>13.25
		# A cube put down in the final room settles under normal gravity first.
		if not courier_started and not docked and grip.held==null and player.w>=8.5 and box.scale<=0.8 and box.position.x>9.0 and box.position.x<14.3 and box.position.w>8.7 and box.position.w<11.5 and absf(box.position.y)<1.2 and box.position.z-box.scale<0.12:
			docked=true; box_velocity=0.0; cube_origin=box.position; courier_started=true; courier_time=0.0; revision+=1
			message="The cube is moving through 4D. Open Q, track it and click when it meets the receiver ghost."
		if courier_started and not circuit_on:
			if pulse_locked:
				var settle:float=smoothstep(0.0,1.2,pulse_time)
				box.position=pulse_origin.lerp(Vector4(pulse_origin.x,0,pulse_origin.z,pulse_origin.w),settle)
				angle=lerpf(90.0,0.0,settle)
				if pulse_time>=1.2:
					lamps[0]=true; circuit_on=true; revision+=1
					message="Pulse connected. Stay in XZW (2) and follow the green W rail past W 13.3."
			else:
				box.position=cube_loop_position(courier_time)
				angle=45.0*(1.0-cos(TAU*courier_phase()/COURIER_PERIOD))
	else:
		cell=0 if player.w<1 and player.x<0 else 1 if not small_slot_cleared else 2 if player.x<5 and not docked else 3
		if box.position.x-box.half_extents().x>0.2: small_slot_cleared=true
		won=circuit_on and player.x>17
	if cell>section and grounded:
		section=cell; remember(); message="Checkpoint saved. B restores player, key and receiver together."
func deliver()->void:
	if tutorial and box.position.x>9.0 and box.position.w>8.5:
		message="Cube released. Once it settles, Q will reveal its continuous 4D motion."
		return
	super()
func cube_loop_position(time:float)->Vector4:
	var phase:float=TAU*fposmod(time,COURIER_PERIOD)/COURIER_PERIOD
	return cube_origin+Vector4(1.8*(1.0-cos(phase)),1.6*(1.0-cos(phase)),0.2*sin(phase),0.45*sin(phase))
func cube_receiver_position()->Vector4:
	return cube_origin+Vector4(3.6,3.2,0,0)
func courier_phase()->float:
	return fposmod(courier_time,COURIER_PERIOD) if courier_started else 0.0
func pulse_ready()->bool:
	return courier_started and not pulse_locked and not circuit_on and absf(courier_phase()-5.0)<0.65
func phase_pulse(hit:bool)->bool:
	if not tutorial or not courier_started or circuit_on or pulse_locked: return false
	if player.w<8.5:
		message="Move into the last room first: press 2 for XZW and follow W past 8.5."
		return false
	if hit and pulse_ready():
		pulse_locked=true; pulse_time=0.0; pulse_origin=box.position; revision+=1
		message="Phase pinned. The cube is returning to this slice."
		return true
	pulse_misses+=1
	message="Pulse missed the alignment. Keep tracking in Q; the HI → 4D projection shows the window."
	return false
func courier_position_at(time:float)->Vector4:
	return cube_loop_position(time)
func courier_position()->Vector4:
	return box.position
func courier_words()->String:
	return "4D" if pulse_ready() or pulse_locked else "HI"
func turn(degrees:float)->void:
	if tutorial: return # The final lesson uses a phase pulse instead of a contact wheel.
	super(degrees)
func unseat()->void:
	if tutorial and courier_started:
		message="The cube is in motion. Track it in Q and pulse it at the receiver ghost."
		return
	super()
func docking_scale()->float:
	if tutorial: return 0.6
	return super()
func receiver_hint()->String:
	if not tutorial or cell!=3 or not courier_started or circuit_on: return ""
	return "Q TRACKING · Follow the moving cube. Left click when it overlaps the receiver ghost and the projection reads 4D."
func goal()->String:
	if won: return "Delivery complete. Continue to The Missing Span from the menu." if tutorial else "Observatory circuit restored. The shutter is open."
	if circuit_on: return "Pulse connected. Press 2 for XZW, then follow the green W rail past W 13.3." if tutorial and frame.mode!=1 else "Pulse connected. Follow the green W rail past W 13.3." if tutorial else "Leave the key mounted and follow the exit rail."
	if tutorial:
		if courier_started: return "Press 2 for XZW and enter the last room along W first." if player.w<8.5 else "Open Q, track the moving cube and left click when it meets the receiver ghost."
		return ["Follow Pip's marker, then find the doorway along W.","Make the copper tesseract fit the turquoise slot.","Press 2 for XZW to make W walkable. Follow the turquoise rail to W about 10, carrying the cube.","Put down the cube with T near W 10. Open Q to track it."][cell]
	if docked: return "Bridge both contacts with the rotating conductor."
	return "Shrink the conductor and find the opening along W." if not small_slot_cleared else "Restore the conductor's size and deliver it to the two-contact cradle."
func pip_text(depth:int)->String:
	if transitioning: return "Your coordinates stay fixed while the three-dimensional slice rotates."
	if won: return "You delivered the tesseract. P opens the menu: try The Missing Span next." if tutorial else "You restored the missing span."
	if tutorial and (cell==3 or courier_started):
		if circuit_on: return "Your Q pulse anchored the cube. Press 2 for XZW if needed; follow the green W rail past W 13.3."
		if courier_started: return "The cube moves continuously through hidden Y. In Q, track its full shape. When it meets the receiver ghost and the HI projection becomes 4D, aim at it and left click." if depth<2 else "The cycle takes ten seconds. Q slows it so you can follow. The far end of the path is the receiver; the projected letters resolve into 4D there. Aim at the cube and left click. A missed pulse does not reset the cube."
		return "In XZW (2), enter the last room past W 8.5. Put the small cube down near X 10.5, W 10 with T. It starts moving once it settles; Q reveals its path."
	if circuit_on: return "The contacts are green. Follow the exit rail."
	if not tutorial and docked: return "Rotate the conductor until both contacts light." if depth<2 else "Hold Right toward 45°. Both contacts must light."
	if grip.hold==Grip.Hold.RESIZE: return "G keeps apparent size: approach the board to shrink; aim toward a distant surface to enlarge. G again commits, then T carries."
	if tutorial:
		if cell==0:
			if player.w>=3.9 and player.w<=8.1: return "The doorway is open here. In XYZ, walk through it." if frame.mode==0 else "You are in the doorway's W band. Press 1 for XYZ, then walk through."
			return ["Follow the copper rail to Pip's turquoise marker. Q previews other axes; Enter switches to the selected axes.","Select XZW in Q and press Enter. Walk along the W stripe, then press 1 for XYZ.","Facing +X: in XZW, hold D until W≈6. Press 1 for XYZ and walk through.","The doorway band is W≈3.9–8.1. Switch between XYZ and XZW where you have clearance."][depth]
		if cell==1: return ["The copper key is beside the sizing board. Aim + T carries it; aim + G starts the resize grip.","Bring the key near the board beside the turquoise slot. T puts down; G resizes.","Key: X5 / Y−2.5 / W6. Carry toward X4.6, T down → G → approach X8 → G commit near 0.6.","After G commits, aim + T. Return Y toward 0 and pass the slot at X8 with W near 6."][depth]
		return "Press 2 for XZW to make W a walking direction. Follow the turquoise stripe to W≈10 while carrying the cube." if frame.mode!=1 else "Follow the turquoise W stripe to W≈10 while carrying the cube. Keep its small size."
	if not small_slot_cleared: return "Shrink the conductor and carry it through the service opening."
	return "Enlarge the conductor in the instrument bay, then dock and rotate it."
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
		"FOLLOW THE LIGHT / Mouse looks; WASD walks; Space jumps. Follow Pip's copper rail. F opens a paused orbit view.",
		"THE HIDDEN DOOR / Press 2 for XZW. Walk along W to about 6, press 1 for XYZ, then walk through X0.",
		"RESIZE / Aim at the key and T carries. Put it down near the board; G resizes. Approach the board to reach about 0.6, then G commits.",
		"CARRY / T preserves the size. Pass X8, press 2 for XZW, then follow the W stripe to about 10. Put the cube down there.",
		"TRACK THE CUBE / Put the small cube down in the final room. It moves continuously through 4D. Q reveals its path and slows it. When it reaches the receiver ghost and the HI projection resolves into 4D, aim and left click to anchor it."
	]
func current_lesson()->int:
	if cell==0: return 0 if player.x<-5.5 else 1
	return cell+1
