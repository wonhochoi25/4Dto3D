extends SceneTree
const Catalog=preload("res://game/levels/catalog.gd")
const Save=preload("res://game/runtime/save_game.gd")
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
	if w.experience_id=="pip": check(w.pip_text(0).to_lower().contains("press g") and w.pip_text(0).contains("apparent size"),"Pip explains G and perspective before the player presses it")
	w.interact(w.Grip.Hold.RESIZE,aim())
	if not check(w.grip.hold==w.Grip.Hold.RESIZE,"Physical G resize grip starts"): return false
	for i in range(450):
		tick(Vector3.RIGHT)
		if w.box.scale<0.62: break
	print("Shrunk ",w.experience_id," to ",w.box.scale," at ",w.player)
	if not check(w.box.scale>=0.5 and w.box.scale<0.64,"Real near-wall resize fits slot"): return false
	if w.experience_id=="pip":
		check(w.pip_text(0).contains("away") and w.pip_resize_step==1 and w.pip_movement_target().x<w.player.x,"Pip explains enlargement and H points away from the board after the first shrink")
		w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
		check(w.grip.hold==w.Grip.Hold.RESIZE and w.message.contains("grow"),"Early G cannot accidentally skip the enlargement exercise")
		for i in range(120):
			tick(Vector3.LEFT)
			if w.box.scale>=0.82: break
		if not check(w.box.scale>=0.82 and w.pip_resize_step==2,"Backing away physically grows the held object"): return false
		for i in range(120):
			tick(Vector3.RIGHT)
			if w.box.scale<0.62: break
		check(w.pip_resize_step==3,"Approaching again completes the two-way resize exercise")
	if w.experience_id=="pip": check(w.pip_text(0).contains("Press G again"),"Gauge success tells the player to commit the size instead of continuing to shrink")
	w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
	if w.experience_id=="pip": check(w.pip_text(0).contains("press T"),"Committed cube explicitly requests the carry grip")
	w.interact(w.Grip.Hold.CARRY,aim())
	return check(w.grip.hold==w.Grip.Hold.CARRY,"T carries committed size")
func route(tutorial:bool)->void:
	w=Catalog.create("pip" if tutorial else "missing_span")
	check(not w.blocked(w.player,w.frame.half_size()),"Spawn clears full standing body")
	settle()
	if tutorial:
		if not move(0,-5): return
		if not shift(1): return
		check(w.pip_text(0).contains("purple W = 2 marker") and w.pip_movement_target().w==2.0,"First W movement names the marker and compass destination")
		if not move(3,2,Vector3.RIGHT): return
		check(w.pip_text(0).contains("purple"),"First W exercise asks the player to inspect the demonstration cube")
		if not shift(0): return
		check(w.pip_text(0).contains("Echo"),"Returning from demonstration teaches the hidden-door Echo")
		if not shift(1): return
		if not move(3,3.98,Vector3.RIGHT): return
		check(not w.doorway_w_clear() and w.pip_text(0).contains("edge"),"Visible opening still requires clearance of the entire standing body")
		if not shift(0): return
		check(w.pip_text(0).contains("Press 2"),"Returning to XYZ too near the W edge teaches corrective frame switch")
		if not shift(1): return
		if not move(3,6,Vector3.RIGHT): return
		check(w.doorway_w_clear(),"Centered W permits the full standing body")
		if not shift(0): return
		if not move(0,3.5): return
		if not move(1,-2.5): return
		w.interact(w.Grip.Hold.CARRY,aim())
		check(w.grip.held==null and w.message.contains("gravity marker"),"Picking up the tempting key early preserves the gravity lesson")
		if not move(0,2.3): return
		if not move(1,-3.5): return
		check(w.pip_frame_zone() and w.pip_text(0).contains("Press 3"),"Violet gravity station teaches XYW")
		check(w.pip_hint_detail(2).contains("gravity") and not w.pip_hint_detail(2).contains("crosshair"),"Detailed gravity hint stays on the active lesson")
		var initial_x:float=w.player.x
		if not shift(2): return
		settle()
		if not check(w.frame.gravity==0 and w.grounded and w.player.x<initial_x-0.5 and w.pip_frame_step==1,"XYW uses actual gravity toward the divider"): return
		check(not w.request_frame(3),"XYW asks the player to move before changing frames")
		var fixed_z:float=w.player.z
		if not move(3,w.pip_frame_walk_target(),Vector3.RIGHT): return
		check((w.pip_frame_walked&1)==1 and w.player.z==fixed_z,"Walking in XYW changes W and keeps hidden Z fixed")
		if not shift(3): return
		settle()
		check(w.frame.gravity==2 and w.pip_frame_step==2,"YZW restores Z gravity")
		check(not w.request_frame(0),"YZW asks the player to move before switching back")
		var fixed_x:float=w.player.x
		if not move(3,w.pip_frame_walk_target(),Vector3.RIGHT): return
		check((w.pip_frame_walked&2)==2 and w.player.x==fixed_x,"Walking in YZW changes W while hidden X stays fixed")
		if not shift(0): return
		check(w.pip_frame_step==3,"Returning to XYZ completes the four-frame exercise")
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
	if tutorial:
		check(w.pip_text(0).contains("carry experiment"),"The board introduces the carry experiment before mentioning G")
		w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
		check(w.grip.hold==w.Grip.Hold.CARRY and w.message.contains("put the key down"),"G while carrying explains how to release the other grip")
		w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
		check(w.pip_carry_step==2,"Set down before the carry-through-frames exercise")
		w.interact(w.Grip.Hold.RESIZE,aim())
		check(w.grip.held==null and w.message.contains("carry exercise"),"Accidental early G preserves carry practice")
		w.interact(w.Grip.Hold.CARRY,aim())
		var size:float=w.box.scale
		if not shift(1): return
		check(w.pip_carry_step==4 and w.box.scale==size,"T transfers the whole cube at fixed size")
		if not shift(0): return
		check(w.pip_carry_step==5 and w.box.scale==size,"Return to XYZ preserves size and completes carry practice")
	if not shrink(): return
	if not move(0,staging,Vector3.RIGHT): return
	if tutorial: check(not w.pip_slot_y_clear() and w.pip_text(0).contains("Y = 0"),"Small misaligned cube receives a concrete centering instruction")
	if not move(1,0,Vector3.RIGHT): return
	if tutorial: check(w.pip_slot_y_clear() and w.pip_text(0).contains("walk forward"),"Full alignment permits traversal")
	if not tutorial:
		if not shift(1): return
		if not move(3,3,Vector3.RIGHT): return
		if not shift(0): return
	if not move(0,10.5 if tutorial else 3,Vector3.RIGHT): return
	check(w.small_slot_cleared,"Whole key crosses real aperture")
	if tutorial:
		check(w.frame.mode==0 and w.pip_text(0).contains("press 2") and w.pip_text(0).contains("transfer marker"),"Transfer at W hidden explicitly asks to reveal W")
		if not shift(1): return
		check(w.pip_text(0).contains("cyan trail") and w.pip_text(0).contains("10.1") and w.pip_movement_target().w==w.cradle_position.w,"XZW gives the actual visible start-plate destination")
		if not move(3,10.1,Vector3.RIGHT): return
		check(not w.courier_started and w.pip_at_courier_plate() and w.pip_text(0).contains("Enter"),"Start plate lets the player read the map and look before beginning")
		check(w.start_courier(),"Enter starts the courier in front of the player")
		check(absf(w.courier_position().x-w.eye().x)>0.48 and not w.pip_text(0).contains("Step onto"),"Courier starts clear of the camera and Pip advances beyond the trigger")
		for i in range(300): tick()
		check(is_equal_approx(w.courier_time,2.5) and not w.pip_courier_examined,"First courier departure waits in hidden Y for observation")
		check(w.pip_text(0).contains("hidden Y") and w.pip_text(0).contains("Press Q"),"Courier disappearance explains its hidden direction and Echo action")
		w.pip_examined_echo(0)
		check(w.pip_text(0).contains("Watch Pad B") and w.pip_focus_target().look,"Inspecting courier route asks the player to watch the return")
		tick(); check(w.courier_time>2.5,"Inspecting the Echo resumes the real courier route")
		for i in range(240): tick()
		check(w.pip_courier_arrived() and is_equal_approx(w.courier_time,w.COURIER_FIRST_ARRIVAL) and is_zero_approx(w.courier_position().y),"First return holds at Pad B in the player's slice while the player observes")
		check(w.pip_text(0).contains("returned to our slice") and not w.pip_focus_target().look,"The return explains why the far pad works and prompts delivery")
		if not move(0,13.2,Vector3.RIGHT): return
		check(w.courier_time>w.COURIER_FIRST_ARRIVAL,"Approaching Pad B resumes the courier's normal cycle")
	else:
		w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
		w.interact(w.Grip.Hold.RESIZE,aim())
		for i in range(120): tick(Vector3.ZERO,Vector3(1,0.35,0).normalized())
		if not check(w.box.scale>0.9,"Distant-wall resize restores conductor's reach"): return
		w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT); w.interact(w.Grip.Hold.CARRY,aim())
		if not move(0,6.2,Vector3.RIGHT): return
	for i in range(120): tick(Vector3.ZERO,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	print("Dock ",w.experience_id,": ",w.docked," key ",w.box.position," player ",w.player," message ",w.message)
	if not check(w.docked,"Real release docks in adapted teammate receiver"): return
	if tutorial:
		var final_state:Dictionary=w.snapshot()
		check(not w.request_frame(2) and not w.request_frame(3),"Unrelated frames cannot be committed in final tutorial room")
		check(w.player==final_state.player and w.box.position==final_state.key and w.frame.mode==final_state.mode and not w.transitioning and w.message.contains("XZW (2) and XYZ (1)"),"Rejected final-room turns preserve physics and explain the route")
	check(not w.circuit_on,"Indexed key alone cannot close contacts")
	if tutorial:
		w.courier_time=2.5; w._update_progress()
		check(not w.circuit_on and w.docked,"Cube remains on the pad while courier is hidden")
		w.courier_time=5.5; w._update_progress()
		check(w.handoff_started and not w.circuit_on,"Courier begins lifting before circuit powers")
		w.courier_time=6.5; w._update_progress()
		check(w.box.position.z>1.0 and not w.circuit_on,"Cube moves visibly into courier")
		w.courier_time=7.5; w._update_progress()
	else:
		for i in range(60): w.turn(0.75)
	if not check(w.circuit_on,"Courier handoff or XW contacts power the exit"): return
	check(w.lamps.size()==(1 if tutorial else 2),"Original one/two-contact design retained")
	var path:=ProjectSettings.globalize_path("res://.godot/teammate-route-%s.cfg" % w.experience_id)
	check(Save.write(path,w,"guided")==OK,"Separate route save writes")
	check(not Save.read(path,Catalog.create(w.experience_id)).is_empty(),"Route restores own schema")
	if tutorial:
		var cfg:=ConfigFile.new()
		cfg.load(path)
		var legacy:Dictionary=cfg.get_value("relay","state")
		for field in ["pip_demo_returned","pip_key_carried","pip_courier_examined","pip_frame_walked","pip_frame_anchor"]: legacy.erase(field)
		cfg.set_value("relay","state",legacy)
		cfg.save(path)
		var upgraded:=Save.read(path,Catalog.create("pip"))
		check(not upgraded.is_empty() and upgraded.pip_demo_returned and upgraded.pip_key_carried and upgraded.pip_courier_examined and upgraded.pip_frame_walked==3,"Legacy Pip save reconstructs compatible teaching progress")
	check(Save.read(path,Catalog.create("relay")).is_empty(),"Teammate save cannot load into Relay")
	DirAccess.remove_absolute(path)
	w.remember(); var state:Dictionary=w.snapshot(); w.player=Vector4.ZERO; w.recover()
	check(w.player==state.player and w.circuit_on and w.docked,"Recovery keeps key, player and receiver coherent")
	if tutorial: check(w.pip_demo_returned and w.pip_key_carried and w.pip_courier_examined,"Recovery preserves completed tutorial actions")
	if tutorial:
		if not move(3,13.4,Vector3.RIGHT): return
		if not check(w.cell==4 and not w.won and w.box.scale==1.0,"Courier exit leads to an independent puzzle with a fresh cube"): return
		check(w.pip_hint_detail(2).contains("Stay in XZW") and w.pip_hint_detail(1)!=w.pip_hint_detail(2),"Final challenge gives distinct hints without an unnecessary frame change")
		check(Save.write(path,w,"guided")==OK and Save.read(path,Catalog.create("pip")).get("cell",-1)==4,"The expanded final challenge is a valid save and recovery station")
		DirAccess.remove_absolute(path)
		if not move(0,15.6,Vector3.BACK): return
		w.interact(w.Grip.Hold.RESIZE,aim())
		if not check(w.grip.hold==w.Grip.Hold.RESIZE,"Final puzzle uses the actual resize grip"): return
		for i in range(200):
			tick(Vector3.BACK,Vector3.BACK)
			if w.box.scale<0.62: break
		if not check(w.box.scale<0.65,"Final cube shrinks against its board"): return
		check(w.fit_feedback().contains("Press G") and w.pip_hint_detail(2).contains("commit"),"Final gauge and detailed hint agree that resize must be committed")
		w.interact(w.Grip.Hold.RESIZE,Vector3.BACK)
		w.interact(w.Grip.Hold.CARRY,aim())
		if not move(3,13.65,Vector3.BACK): return
		if not move(0,13.2,Vector3.BACK): return
		if not move(3,19.0,Vector3.BACK): return
		if not shift(0): return
		if not move(1,1.0,Vector3.BACK): return
		for i in range(90): tick(Vector3.ZERO,Vector3.RIGHT)
		w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
		check(not w.won and w.grip.held==null and w.pip_text(0).contains("beside the gold pad") and w.pip_text(1).contains("press T"),"Failed final delivery identifies the miss and teaches how to pick it up again")
		w.interact(w.Grip.Hold.CARRY,aim())
		for i in range(90): tick(Vector3.ZERO,w.frame.to_view(w.Layout.PIP_FINAL_RECEIVER-w.eye()).normalized())
		w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.Layout.PIP_FINAL_RECEIVER-w.eye()).normalized())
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
			check(w.player==start_state.player and w.box.position==start_state.key and w.frame.mode==start_state.mode and not w.transitioning and w.message.contains("gravity marker"),"Rejected doorway turns preserve physics and explain the later gravity lesson")
		for mode in ([1,0] if id=="pip" else [1,2,3,0]):
			shift(mode)
			check(w.frame.gravity==w.Frame.priority_axis(mode),"All routes use the shared gravity/frame convention")
	w=Catalog.create("pip")
	w.box.scale=0.6
	w.box.position=w.courier_pad_position(0)+Vector4(0,0,0.35,0)
	w.deliver()
	check(not w.docked and not w.circuit_on and w.message.contains("No handoff"),"Wrong delivery pad rejects cube without powering exit")
	w=Catalog.create("pip")
	w.cell=1
	w.pip_frame_step=3
	w.player=Vector4(1,0,0.852,4.3)
	check(w.pip_text(0).contains("outside this XYZ slice") and w.pip_text(0).contains("6.0"),"Entering the key room at a passable but different W value teaches how to find the hidden cube")
	w.frame.mode=1
	check(w.pip_text(0).contains("visible W") and w.pip_movement_target().w==6.0,"After switching, guide stays on W alignment before addressing hidden Y")
	print("Teammate routes: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
