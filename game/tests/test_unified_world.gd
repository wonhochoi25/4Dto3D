extends SceneTree
const World=preload("res://game/levels/relay/world.gd")
const TweenFrame=preload("res://game/presentation/frame_tween.gd")
var failures:=0
var checks:=0
var ticks:=0
var w:=World.new()
func _initialize()->void: run.call_deferred()
func check(ok:bool,text:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(text)
func tick(d:=Vector3.ZERO,forward:=Vector3.RIGHT,jump:=false)->void:
	w.step(d,jump,1.0/60.0,forward)
	ticks+=1
	if ticks%12==0:
		var h:=w.box.half_extents()*0.999
		check(w.Placement.safe_fraction(w.box.position,w.box.position,h,h,w.nearby_walls(w.box.position))==1,"Key stays outside solids")
func walk(target:Vector4,facing:=Vector3.ZERO,max_frames:=1600)->bool:
	for i in range(max_frames):
		var d:Vector3=w.frame.to_view(target-w.player); d.y=0
		if d.length()<0.08 or w.won: return true
		var direction:=d.normalized(); tick(direction,direction if facing==Vector3.ZERO else facing)
	print("STUCK p=",w.player," key=",w.box.position," size=",w.box.scale," goal=",target)
	return false
func shift(mode:int,aim:=Vector3.RIGHT)->void:
	var position:=w.player; var key:=w.box.position; var elapsed:=w.elapsed
	check(w.request_frame(mode,aim),"Frame request succeeds")
	check(w.player==position and w.box.position==key,"Request preserves source until commit")
	while w.transitioning:
		w.step(Vector3.ONE,true,1.0/60.0,Vector3.RIGHT)
		w.advance_transition(1.0/60.0)
	check(w.player==position and w.elapsed==elapsed and w.frame.mode==mode,"Transition freezes physics and commits endpoint")
func run()->void:
	for from in range(4):
		for to in range(4):
			var t:=TweenFrame.new(); t.setup(from,to)
			for k in range(21):
				var b:=t.sample(float(k)/20); var rows:Array=b.rows.duplicate(); rows.append(b.normal)
				for i in range(4):
					check(absf(rows[i].length_squared()-1)<0.0001,"Unit animated frame row")
					for j in range(i): check(absf(rows[i].dot(rows[j]))<0.0001,"Orthogonal animated frame")
				if k==20:
					var endpoint:=TweenFrame.endpoint(to)
					for i in range(4): check(rows[i].distance_to(endpoint[i])<0.0001,"Exact destination orientation")
	shift(1,Vector3.BACK)
	var p:=w.player; p.w=3; check(walk(p),"Walk W to opening")
	shift(0)
	p=w.player; p.x=10.7; check(walk(p),"Pass first divider")
	for i in range(50): tick()
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
	check(w.grip.held!=null,"Pick up real key")
	p=w.player; p.x=18; check(walk(p),"Carry to sizing station")
	p=w.player; p.y=2.5; check(walk(p,Vector3.RIGHT),"Align with sizing board")
	for i in range(50): tick()
	w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
	w.interact(w.Grip.Hold.RESIZE,w.frame.to_view(w.box.position-w.eye()).normalized())
	check(w.grip.hold==w.Grip.Hold.RESIZE,"Begin real resize")
	for i in range(500):
		tick(Vector3.RIGHT)
		if w.box.scale<0.65: break
	print("Shrink: ",w.box.scale," player ",w.player," key ",w.box.position)
	check(w.box.scale<0.7,"Sizing wall physically shrinks key")
	w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
	p=w.player; p.x=18; check(walk(p,Vector3.RIGHT),"Back away from board")
	p=w.player; p.y=0; check(walk(p,Vector3.RIGHT),"Align small cargo with slot")
	p=w.player; p.x=25; check(walk(p),"Pass intentional slot")
	check(w.small_slot_cleared,"Key fully crossed the slot")
	p=w.player; p.y=-2.5; check(walk(p,Vector3.RIGHT),"Align fold-out Y")
	shift(1,Vector3.RIGHT)
	p=w.player; p.w=6.4; check(walk(p,Vector3.RIGHT),"Move out along W")
	p=w.player; p.x=29.4; check(walk(p),"Pass fold-out bulkhead")
	p=w.player; p.w=3; check(walk(p,Vector3.RIGHT),"Return along W in the turning pocket")
	shift(0,Vector3.RIGHT)
	p=w.player; p.y=2.5; check(walk(p,Vector3.RIGHT),"Strafe to second aperture")
	p=w.player; p.x=33; check(walk(p),"Pass fold-back bulkhead")
	p=w.player; p.y=0; check(walk(p,Vector3.RIGHT),"Return to crown lane")
	w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
	w.interact(w.Grip.Hold.RESIZE,w.frame.to_view(w.box.position-w.eye()).normalized())
	for i in range(120): tick(Vector3.ZERO,Vector3(1,0.35,0).normalized())
	print("Enlarge: ",w.box.scale)
	check(w.box.scale>0.9,"Enlarge by aiming at distant surface")
	w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
	p=w.player; p.x=36.4; check(walk(p),"Approach cradle")
	for i in range(150): tick(Vector3.ZERO,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.cradle_position-w.eye()).normalized())
	print("Dock: ",w.docked," p ",w.player," key ",w.box.position," message ",w.message)
	check(w.docked,"Release docks the same conductor")
	for i in range(60): w.turn(0.75)
	check(w.circuit_on,"Physical XW contacts power the gate")
	p=w.player; p.y=-2.4; check(walk(p),"Walk around mounted key")
	p=w.player; p.x=42; check(walk(p),"Pass cradle")
	p=w.player; p.y=0; check(walk(p),"Align exit")
	p=w.player; p.x=46; check(walk(p),"Pass unlocked shutter")
	check(w.won and not w.preset_used,"Complete continuous route without presets")
	print("Showcase solution: ",checks," checks / ",failures," failures / ",w.elapsed," simulated seconds")
	# Separate gravity/transition recovery fixture, not part of solution evidence.
	w=World.new(); w.bookmark(2); w.player=Vector4(27.3,4,1.5,3)
	shift(2)
	for i in range(100): tick()
	check(absf(w.player.x-26.151)<0.03 and w.grounded,"Wall-gravity alcove supports standing body")
	shift(0)
	var before:=w.snapshot(); check(w.request_frame(1),"Start cancellable transition"); w.advance_transition(0.2); w.cancel_transition()
	check(w.frame.mode==before.mode and w.player==before.player,"Cancellation returns to source")
	w=World.new(); w.player.x=0.4; check(not w.request_frame(2),"Blocked endpoint refuses animation")
	for station in range(4):
		w.bookmark(station); check(w.preset_used and not w.blocked(w.player,w.frame.half_size()),"Safe presenter bookmark")
	w=World.new(); w.bookmark(2); w.player=Vector4(24,-2.5,0.852,3); w.box.position=Vector4(26,-2.5,1.492,3)
	w.grip.held=w.box; w.grip.hold=w.Grip.Hold.CARRY; w.grip.body_center=w.player
	var old_key:=w.box.position
	check(w.request_frame(1,Vector3.BACK),"Checked held-cargo transfer animates")
	var target:Vector4=w.pending.get("key",old_key)
	w.advance_transition(0.35)
	check(w.box.position==old_key and target!=old_key,"Source key held until preview completes")
	while w.transitioning: w.advance_transition(0.05)
	check(w.box.position==target and w.grip.hold==w.Grip.Hold.CARRY,"Cargo commits to validated destination")
	var half:=w.box.half_extents()
	var collision:=w.nearby_walls(w.box.position); collision.append(w.Placement.bounds(w.player,w.frame.half_size()))
	check(w.Placement.safe_fraction(w.box.position,w.box.position,half,half,collision)==1,"Transfer destination clears solids and player")
	var key_before:=w.box.position
	check(w.request_frame(0,Vector3.RIGHT),"Held transfer can be cancelled")
	w.advance_transition(0.25); w.cancel_transition()
	check(w.box.position==key_before and w.frame.mode==1,"Cancelled held transfer restores coherent source")
	for light in w.lights_4d:
		var collision_found:=false
		for wall in w.walls:
			if wall.role=="light_housing" and wall.low==light.housing_low() and wall.high==light.housing_high(): collision_found=true
		check(collision_found,"Fixture collider and visible housing share 4D bounds")
		for mode in [0,2]:
			var rows:=TweenFrame.endpoint(mode)
			var visible_rows:Array[Vector4]=[rows[0],rows[1],rows[2]]
			var origin:Vector4=light.position; origin.z=0.852
			check(light.intersects_emitter(rows[3],origin),"Fixture has a real XYZ and XYW section at walking height")
			var section:Dictionary=light.section(rows[3],origin,visible_rows)
			check(section.visible and section.range>0 and section.position.is_finite(),"4D influence sphere produces valid light section")
		var rows:=TweenFrame.endpoint(2)
		var visible_rows:Array[Vector4]=[rows[0],rows[1],rows[2]]
		check(not light.section(rows[3],light.position+Vector4(0,0,20,0),visible_rows).visible,"Light proxy disappears outside 4D influence")
	print("Showcase world final: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
