extends "res://game/runtime/animated_world.gd"
const Layout=preload("res://game/levels/projected_relay/layout.gd")
const Transform4D=preload("res://scripts/core/math/transform_4d.gd")
const Routes=preload("res://game/levels/projected_relay/routes.gd")
const PERIOD:=10.0
const TARGET_LEFT:=Vector4(25.8686,0,1.0,3)
const TARGET_RIGHT:=Vector4(28.1314,0,1.0,3)
var projection_latched:=false
var transfer_active:=false
var transfer_start:=0.0
var courier_started:=false
var courier_clock:=0.0
var echo_active:=false
var pulse_locked:=false
var selected_route:=-1
var w_locked:=false
var relay_transfer_active:=false
var relay_transfer_start:=0.0
var courier_final:=false

func _init()->void:
	lights_4d=Layout.lights()
	super({"walls":Layout.build(),"player":Vector4(24,0,0.852,3),"key":Vector4(27,3,1,3),"cradle":Vector4(27,3,1,3)})
	experience_id="projected_relay"
	title="THE FOLDED RELAY"
	level_titles=["READ THE HIDDEN PATH","LOCK THE W PHASE","CATCH THE PROJECTION","EXIT"]
	box.scale=0.8
	docked=true
	display={"decor":[
		[Vector4(23.4,-0.12,0.03,2.85),Vector4(29.6,0.12,0.07,3.15),Color("d8a75f")],
		[Vector4(30.3,-0.12,0.03,2.85),Vector4(50.8,0.12,0.07,3.15),Color("66d9c7")],
		[Vector4(26.0,2.4,0.02,2.5),Vector4(28.0,3.6,0.08,3.5),Color("8a6948")]],
		"pip_positions":[Vector4(27,0,2.4,3),Vector4(36,0,2.4,3),Vector4(46,0,2.4,3),Vector4(52,0,2.4,3)],
		"anchors":[Vector4(27,0,3.5,3),Vector4(36,0,3.5,3),Vector4(46,0,3.5,3),Vector4(52,0,3.5,3)],
		"texts":["01 / THREE ROUTES\nQ reveals the hidden W gap","02 / W PHASE\nQ + click when W fog clears","03 / CATCH THE TRACE\nQ + click at alignment","04 / CIRCUIT LIVE\nFollow the green rail"],"rims":[]}
	for carrier in Routes.carriers(): display.decor.append([carrier.low,carrier.high,Color("476779")])
	message="Open Q. Follow each moving pulse: two stop at a W gap, while one reaches its far terminal. Aim at that route's glowing letter and click."
	remember()

func snapshot()->Dictionary:
	var state:=super.snapshot()
	state.projection_latched=projection_latched
	state.transfer_active=transfer_active
	state.transfer_start=transfer_start
	state.courier_started=courier_started
	state.courier_clock=courier_clock
	state.pulse_locked=pulse_locked
	state.selected_route=selected_route
	state.w_locked=w_locked
	state.relay_transfer_active=relay_transfer_active
	state.relay_transfer_start=relay_transfer_start
	state.courier_final=courier_final
	return state

func restore(state:Dictionary)->void:
	super.restore(state)
	projection_latched=state.projection_latched
	transfer_active=state.transfer_active
	transfer_start=state.transfer_start
	courier_started=state.courier_started
	courier_clock=state.courier_clock
	pulse_locked=state.pulse_locked
	selected_route=state.selected_route
	w_locked=state.w_locked
	relay_transfer_active=state.relay_transfer_active
	relay_transfer_start=state.relay_transfer_start
	courier_final=state.courier_final

func physical_walls()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for wall in walls:
		if wall.role=="projection_gate" and projection_latched: continue
		if wall.role=="phase_gate" and w_locked: continue
		if wall.role=="final_gate" and circuit_on: continue
		result.append(wall)
	return result

func trace_endpoints()->Array[Vector4]:
	var pose:=Transform4D.new()
	pose.position=box.position
	pose.scale=Vector4.ONE*box.scale
	pose.angles[2]=angle
	return pose.transform_vertices([Vector4(-1,0,0,1),Vector4(1,0,0,-1)])

func trace_fits(target_center:Vector4,tolerance:float=0.19)->bool:
	var pair:=trace_endpoints()
	var offset:=target_center-Vector4(27,0,1,3)
	return pair[0].distance_to(TARGET_LEFT+offset)<tolerance and pair[1].distance_to(TARGET_RIGHT+offset)<tolerance

func turn(_degrees:float)->void:
	if not projection_latched: message="The routes are fixed in 4D. Use Q to inspect the W gap, then click a route."

func select_route(index:int)->void:
	if projection_latched or transitioning: return
	if index<0 or index>=Routes.HEIGHTS.size():
		message="Aim at one of the three labeled routes in Q."
		return
	selected_route=index
	if Routes.continuous(index):
		projection_latched=true
		message="The pulse reached the far terminal. The connected route powered the partition."
	else:
		message="That pulse stops at a hidden W gap. Follow another route to its far terminal."
	revision+=1

func step(direction:Vector3,jump:bool,dt:float,forward:Vector3,sprint:=false)->void:
	if transitioning: return
	super(direction,jump,dt,forward,sprint)
	if transfer_active and not courier_started:
		var progress:=clampf((elapsed-transfer_start)/3.0,0,1)
		box.position=Vector4(27,3,1,3).lerp(Vector4(37,0,1,3),smoothstep(0,1,progress))
		box.position.y+=1.0*sin(PI*progress)
		if progress>=1:
			transfer_active=false; courier_started=true; courier_clock=0
			message="The conductor is moving through hidden Y. Press 2, then Q to track the whole 4D path."
	elif relay_transfer_active:
		var progress:=clampf((elapsed-relay_transfer_start)/3.0,0,1)
		box.position=Vector4(37,0,1,3).lerp(Vector4(46,0,1,3),smoothstep(0,1,progress))
		box.position.y=2.2*sin(PI*progress)
		if progress>=1:
			relay_transfer_active=false; courier_final=true; courier_clock=0
			message="The conductor reached the receiver chamber. Q shows the copper path; click when both ends join."
	elif courier_started and not circuit_on:
		courier_clock+=dt*(0.45 if echo_active else 1.0)
		box.position=courier_position_at(courier_phase())
		angle=22.5*(1.0-cos(TAU*courier_phase()/PERIOD))
	if transfer_active or relay_transfer_active or courier_started: revision+=1

func _update_progress()->void:
	cell=0 if player.x<30.3 else 1 if player.x<40.3 else 2 if not circuit_on else 3
	if projection_latched and player.x>30.4 and not transfer_active and not courier_started:
		transfer_active=true; transfer_start=elapsed
		message="The conductor is sliding down its 4D track. Follow it into the next chamber."
	if cell>section and grounded:
		section=cell; remember()
	if player.z< -2: recover()
	won=circuit_on and player.x>52.5

func courier_phase()->float:
	return fposmod(courier_clock,PERIOD)

func courier_position_at(t:float)->Vector4:
	if relay_transfer_active:
		var progress:=clampf(t/PERIOD,0,1)
		return Vector4(37+9*progress,2.2*sin(PI*progress),1,3)
	var a:=TAU*t/PERIOD
	return Vector4((46 if courier_final else 37)+0.9*sin(2*a),2.3*sin(a),1,3 if courier_final else 3+1.5*sin(2*a))

func cube_receiver_position()->Vector4:
	return Vector4(46,0,1,3)

func pulse_ready()->bool:
	return courier_final and not circuit_on and trace_fits(cube_receiver_position(),0.30)

func phase_pulse(hit:bool)->void:
	if not courier_started or circuit_on: return
	if not hit:
		message="Aim at the conductor in Q; its whole 4D shape is visible there."
	elif not w_locked:
		if courier_clock<1.0 or absf(box.position.w-3)>0.30:
			message="Its W fog is still displaced. Track it in Q until it passes through W 3."
		else:
			w_locked=true; relay_transfer_active=true; relay_transfer_start=elapsed
			message="W phase locked. The middle partition opened; follow the conductor to the receiver."
	elif not courier_final:
		message="Follow the conductor into the receiver chamber."
	elif not pulse_ready():
		message="The trace is distorted or outside the receiver. Track it until both ends meet the terminals."
	else:
		circuit_on=true; pulse_locked=true; box.position=cube_receiver_position(); angle=45
		message="Copper path connected. The green pulse opened the exit."
	revision+=1

func interact(_action:int,_forward:Vector3)->void:
	message="This conductor rides a fixed track. Rotate it here; track and pulse it in the next room."

func unseat()->void:
	message="The conductor stays on its 4D track."

func goal()->String:
	if won: return "Circuit restored. Demo complete."
	if circuit_on: return "Follow the green rail through the open exit."
	if courier_final: return "Open Q and click when the moving copper trace meets both receiver terminals."
	if w_locked: return "W phase locked. Follow the conductor through the middle partition."
	if courier_started: return "Press 2 for XZW. Open Q and click the moving conductor when its W fog passes through W 3."
	if transfer_active: return "Follow the conductor through the open partition. Press 2 to see its movement along W."
	if projection_latched: return "The continuous 4D route is live. Walk through the partition."
	return "Open Q. Watch the three pulses and click the glowing letter of the route that reaches its far terminal."

func pip_text(depth:int)->String:
	if depth==0: return goal()
	if not projection_latched: return "The three routes look joined from this angle. Q holds the XZW view steady. Watch the moving light: two pulses stop at red W gaps; one reaches the far terminal. Aim at its glowing letter and click."
	if not courier_started: return "The first connection opened the partition. Follow the same conductor as it travels into the next chamber."
	if not w_locked: return "In XZW, Y is hidden and W is visible. Q shows the whole moving conductor. Click it when the dark W fog narrows at W 3."
	if not circuit_on: return "The W phase is fixed. Q now shows its Y movement and XW turn. Click only when its copper ends meet both projected sockets."
	return "The copper path carried power to the exit."
