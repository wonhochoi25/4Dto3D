extends SceneTree
const World=preload("res://game/relay/relay_world.gd")
var w:=World.new()
var failures:=0
var ticks:=0
func _initialize()->void: run.call_deferred()
func tick(d:Vector3, jump:=false, f:=Vector3.RIGHT)->void:
	w.step(d,jump,1.0/60.0,f,false)
	ticks+=1
	if ticks%12==0 and failures==0:
		var walls:=w.nearby_walls(w.player)
		check(w.Placement.safe_fraction(w.player,w.player,w.frame.half_size()*0.999,w.frame.half_size()*0.999,walls)==1,"Player stays outside solids")
		var body: Array[Dictionary]=[w.Placement.bounds(w.player,w.frame.half_size()*0.999)]
		var half:=w.box.half_extents()*0.999
		check(w.Placement.safe_fraction(w.box.position,w.box.position,half,half,body)==1,"Cargo stays outside player body")
		check(w.Placement.safe_fraction(w.box.position,w.box.position,half,half,w.nearby_walls(w.box.position))==1,"Cargo stays outside solids")
func walk(target:Vector4, max_frames:=1800, facing:=Vector3.ZERO)->bool:
	for j in range(max_frames):
		var delta:Vector3=w.frame.to_view(target-w.player)
		delta.y=0
		if delta.length()<0.09 or w.won: return true
		var direction:=delta.normalized()
		tick(direction,w.grounded and absf(delta.x)>0.1,direction if facing==Vector3.ZERO else facing)
	print("STUCK cell ",w.cell," player ",w.player," target ",target," box ",w.box.position," size ",w.box.scale)
	return false
func check(ok:bool,text:String)->void:
	if not ok: failures+=1; push_error(text)
func run()->void:
	for i in range(12):
		var end:=w.Layout.anchor(i+1)
		if i==3:
			for t in range(80): tick(Vector3.ZERO)
			var aim:Vector3=w.frame.to_view(w.box.position-w.eye()).normalized()
			w.interact(w.Grip.Hold.CARRY,aim)
			check(w.grip.held!=null,"Acquire conductor")
			var board:=w.player; board.x=68.0
			check(walk(board),"Reach sizing board")
			w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
			w.interact(w.Grip.Hold.RESIZE,w.frame.to_view(w.box.position-w.eye()).normalized())
			check(w.grip.hold==w.Grip.Hold.RESIZE,"Acquire resize grip")
			for t in range(500):
				tick(Vector3.RIGHT,false,Vector3.RIGHT)
				if w.box.scale<0.65: break
			print("SHRUNK ",w.box.scale," at ",w.player," key ",w.box.position)
			check(w.box.scale<0.7,"Physically shrink at wall")
			w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
			w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
			check(w.grip.hold==w.Grip.Hold.CARRY,"Reacquire small conductor")
			# Back away from the wall before lateral travel and transfer.
			board=w.player; board.x=65
			check(walk(board),"Leave sizing board")
		if i==6:
			w.interact(w.Grip.Hold.CARRY,Vector3.RIGHT)
			w.interact(w.Grip.Hold.RESIZE,w.frame.to_view(w.box.position-w.eye()).normalized())
			for t in range(120): tick(Vector3.ZERO,false,Vector3(1,0.35,0).normalized())
			print("GROWN ",w.box.scale)
			check(w.box.scale>0.9,"Restore conductor using distant wall")
			w.interact(w.Grip.Hold.RESIZE,Vector3.RIGHT)
			w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
		var p:=w.player
		if i%2==0:
			p.y=end.y; check(walk(p),"Y approach")
			check(w.switch_frame(1,Vector3.BACK),"XYZ to XZW: %s / p %s / box %s" % [w.message,w.player,w.box.position])
			p=w.player; p.w=end.w; check(walk(p),"W departure")
		else:
			p.w=end.w; check(walk(p),"W approach")
			check(w.switch_frame(0),"XZW to XYZ: %s p %s box %s" % [w.message,w.player,w.box.position])
			p=w.player; p.y=end.y; check(walk(p),"Y departure")
		if i==7 or i==10:
			var goal:Vector4=w.PLATE if i==7 else w.CRADLE
			p=w.player; p.x=goal.x-2.6; check(walk(p),"Approach mechanism")
			for t in range(80): tick(Vector3.ZERO,false,Vector3.RIGHT)
			for t in range(120):
				var aim:Vector3=w.frame.to_view(goal-w.eye()).normalized()
				tick(Vector3.ZERO,false,aim)
			w.interact(w.Grip.Hold.CARRY,w.frame.to_view(goal-w.eye()).normalized())
			print("DELIVER ",i," box ",w.box.position," player ",w.player," msg ",w.message)
			if i==7:
				check(w.plate_on,"Plate latched by physical release")
				w.interact(w.Grip.Hold.CARRY,w.frame.to_view(w.box.position-w.eye()).normalized())
				check(w.grip.held!=null,"Plate conductor reusable")
			else:
				check(w.docked,"Dock conductor")
				for t in range(90): w.turn(0.5)
				check(w.circuit_on,"Geometric wheel contacts activate circuit")
				# Walk around the reserved wheel volume.
				p=w.player; p.w=1.5; check(walk(p),"Walk around cradle")
				p.x=197; check(walk(p),"Pass cradle")
				p.w=end.w; check(walk(p),"Return to exit aperture")
		if i in [2,5,8]:
			var axis:=3 if i==2 else 1
			var mode:=1 if i==2 else 0
			if w.frame.mode!=mode: check(w.switch_frame(mode),"Expose service dogleg")
			p=w.player; p[axis]=-2.4; check(walk(p,1800,Vector3.RIGHT),"Enter side service lane")
			p=w.player; p.x=i*18+13.2; check(walk(p),"Pass relay housing")
			p=w.player; p[axis]=end[axis]; check(walk(p,1800,Vector3.RIGHT),"Return from side lane")
			var leave_mode:=1 if i%2==0 else 0
			if w.frame.mode!=leave_mode: check(w.switch_frame(leave_mode,Vector3.RIGHT),"Resume exit frame")
		p=w.player; p.x=end.x+1.6; check(walk(p),"Stair and portal")
		print("Crossed ",i+1," at ",w.player," seconds ",w.elapsed)
		if failures: break
	check(w.won,"Reach final exit")
	print("Full playthrough: ",failures," failures / ",w.shifts," switches / ",w.elapsed," seconds")
	quit(1 if failures else 0)
