extends SceneTree
const Catalog=preload("res://game/levels/catalog.gd")
const Save=preload("res://game/runtime/save_game.gd")
const Pip=preload("res://game/guidance/pip.gd")
var w
var checks:=0
var failures:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,message:String)->bool:
	checks+=1
	if not ok: failures+=1; push_error(message)
	return ok
func tick(direction:=Vector3.ZERO,forward:=Vector3.RIGHT)->void:
	w.step(direction,false,1.0/60.0,forward)
func walk(target:Vector4,facing:=Vector3.ZERO)->bool:
	for i in range(1400):
		var delta:Vector3=w.frame.to_view(target-w.player); delta.y=0
		if delta.length()<0.07 or w.won: return true
		var direction:=delta.normalized(); tick(direction,direction if facing==Vector3.ZERO else facing)
	print("STUCK ",w.experience_id," player=",w.player," key=",w.box.position," scale=",w.box.scale," target=",target)
	return false
func move(axis:int,value:float,face:=Vector3.ZERO)->bool:
	var target:Vector4=w.player; target[axis]=value
	return check(walk(target,face),"Walk axis %d to %.2f" % [axis,value])
func shift(mode:int)->bool:
	var before:Dictionary=w.snapshot()
	if not check(w.request_frame(mode,Vector3.RIGHT),"Shared frame switch accepted"): return false
	w.advance_transition(0.3)
	check(w.player==before.player and w.box.position==before.key and w.frame.mode==before.mode,"Animation keeps source physics until endpoint")
	while w.transitioning: w.advance_transition(1.0/60)
	return check(w.frame.mode==mode and w.player==before.player,"Animated endpoint commits without teleporting player")
func aim()->Vector3: return w.frame.to_view(w.box.position-w.eye()).normalized()
func settle()->void:
	for i in range(45): tick()
func shrink()->bool:
	w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
	w.interact(w.Grip.Hold.RESIZE,aim())
	if not check(w.grip.hold==w.Grip.Hold.RESIZE,"Physical G resize grip starts"): return false
	for i in range(450):
		tick(Vector3.RIGHT)
		if w.box.scale<0.62: break
	print("Shrunk ",w.experience_id," to ",w.box.scale," at ",w.player)
	if not check(w.box.scale>=0.5 and w.box.scale<0.64,"Real near-wall resize fits slot"): return false
	w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
	w.interact(w.Grip.Hold.CARRY,aim())
	return check(w.grip.hold==w.Grip.Hold.CARRY,"T carries committed size")
func route(tutorial:bool)->void:
	w=Catalog.create("pip" if tutorial else "missing_span")
	check(not w.blocked(w.player,w.frame.half_size()),"Spawn clears full standing body")
	settle()
	if tutorial:
		if not move(0,-5): return
		if not shift(1): return
		if not move(3,6,Vector3.RIGHT): return
		if not shift(0): return
		if not move(0,3.5): return
		if not move(1,-2.5,Vector3.RIGHT): return
	else:
		if not move(0,-11.3): return
	w.interact(w.Grip.Hold.CARRY,aim())
	if not check(w.grip.held!=null,"Pick up original route's copper key"): return
	var staging:=4.6 if tutorial else -4.0
	if not move(0,staging,Vector3.RIGHT): return
	if not move(1,-2.5,Vector3.RIGHT): return
	settle()
	if not shrink(): return
	if not move(0,staging,Vector3.RIGHT): return
	if not move(1,0,Vector3.RIGHT): return
	if not tutorial:
		if not shift(1): return
		if not move(3,3,Vector3.RIGHT): return
		if not shift(0): return
	if not move(0,10.5 if tutorial else 3,Vector3.RIGHT): return
	check(w.small_slot_cleared,"Whole key crosses real aperture")
	if tutorial:
		if not shift(1): return
		if not move(3,10.1,Vector3.RIGHT): return
		check(not w.courier_started,"Carrying into the room does not start autonomous motion")
		if not move(0,9.1,Vector3.RIGHT): return
	else:
		w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
		w.interact(w.Grip.Hold.RESIZE,aim())
		for i in range(120): tick(Vector3.ZERO,Vector3(1,0.35,0).normalized())
		if not check(w.box.scale>0.9,"Distant-wall resize restores conductor's reach"): return
		w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT); w.interact(w.Grip.Hold.CARRY,aim())
		if not move(0,6.2,Vector3.RIGHT): return
	for i in range(120): tick(Vector3.ZERO,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	if tutorial: settle()
	print("Dock ",w.experience_id,": ",w.docked," key ",w.box.position," player ",w.player," message ",w.message)
	if not check(w.docked,"Releasing the small cube in the final room starts its path" if tutorial else "Key docks in receiver"): return
	if tutorial:
		check(w.courier_started and not w.circuit_on,"Cube moves before player pulses it")
		var final_state:Dictionary=w.snapshot()
		check(not w.request_frame(2) and not w.request_frame(3),"Unrelated frames cannot be committed in final tutorial room")
		check(w.player==final_state.player and w.box.position==final_state.key and not w.transitioning,"Rejected turns preserve cube position")
		w.courier_time=2.5; w._update_progress()
		check(w.box.position.y>1.0 and not w.circuit_on,"Cube leaves the current slice along a continuous 4D path")
		check(not w.phase_pulse(true) and w.pulse_misses==1,"Early pulse misses without resetting motion")
		w.courier_time=5.0; w._update_progress()
		check(w.pulse_ready() and w.phase_pulse(true),"Pulse can catch cube at receiver alignment")
		w.pulse_time=1.2; w._update_progress()
	else:
		for i in range(60): w.turn(0.75)
	if not check(w.circuit_on,"Courier handoff or XW contacts power the exit"): return
	check(w.lamps.size()==(1 if tutorial else 2),"Original one/two-contact design retained")
	var path:="/tmp/teammate-route-%s.cfg" % w.experience_id
	check(Save.write(path,w,"guided")==OK,"Separate route save writes")
	check(not Save.read(path,Catalog.create(w.experience_id)).is_empty(),"Route restores own schema")
	check(Save.read(path,Catalog.create("relay")).is_empty(),"Teammate save cannot load into Relay")
	DirAccess.remove_absolute(path)
	w.remember(); var state:Dictionary=w.snapshot(); w.player=Vector4.ZERO; w.recover()
	check(w.player==state.player and w.circuit_on and w.docked,"Recovery keeps key, player and receiver coherent")
	if tutorial:
		if not move(3,13.4,Vector3.RIGHT): return
	else:
		if not move(1,-2.5): return
		if not move(0,13): return
		if not move(1,0): return
		if not move(0,17.4): return
	check(w.won and not w.preset_used,"Complete teammate route using only motor, grips and frame requests")
	print("Completed ",w.experience_id," in ",w.elapsed," simulated seconds; shifts ",w.shifts)
func run()->void:
	route(true); route(false)
	# The tutorial commits only its taught frames; the next level remains free.
	for id in ["pip","missing_span"]:
		w=Catalog.create(id)
		if id=="pip":
			var start_state:Dictionary=w.snapshot()
			check(not w.request_frame(2) and not w.request_frame(3),"Unrelated frames cannot be committed at the hidden doorway")
			check(w.player==start_state.player and w.box.position==start_state.key and w.frame.mode==start_state.mode and not w.transitioning and w.message.contains("XZW (2) to follow W"),"Rejected doorway turns preserve physics and explain the lesson")
		for mode in ([1,0] if id=="pip" else [1,2,3,0]):
			shift(mode)
			check(w.frame.gravity==w.Frame.priority_axis(mode),"All routes use the shared gravity/frame convention")
	w=Catalog.create("pip")
	w.small_slot_cleared=true; w.player=Vector4(12,0,0.852,6); w._update_progress()
	check(w.cell==2 and Pip.brief(w).contains("Press 2 for XZW"),"Before the last room, Pip explicitly teaches frame 2")
	w.box.scale=0.6; w.box.position=Vector4(10.5,0,0.62,10.1); w._update_progress()
	check(not w.courier_started and w.cell==2,"Putting the cube ahead does not start the puzzle before the player enters")
	w.player.w=10.1; w._update_progress()
	check(w.courier_started,"Putting down a cube in the last room starts its motion")
	w.player.w=6.0
	check(not w.phase_pulse(true) and not w.circuit_on,"A remote pulse cannot solve the room")
	w.player.w=10.1
	w.courier_time=3.5; w._update_progress()
	check(not w.phase_pulse(true) and not w.circuit_on,"Wrong timing cannot anchor cube")
	w.courier_time=10.0; w._update_progress()
	check(w.courier_started and not w.circuit_on,"Cube loops for another attempt after missed pulse")
	print("Teammate routes: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
