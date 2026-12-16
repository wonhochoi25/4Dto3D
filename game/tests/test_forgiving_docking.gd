extends SceneTree
const Catalog=preload("res://game/levels/catalog.gd")
var checks:=0
var failures:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,message:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(message)
func fixture(id:String,scale:float)->RefCounted:
	var w:RefCounted=Catalog.create(id)
	w.player=w.cradle_position+Vector4(-3.8,0,0,0); w.player.z=0.852
	w.box.scale=scale
	w.box.position=Vector4(10.2,0.6,1.3,10.1) if id=="pip" else w.cradle_position+Vector4(-1.8,0.25,0.3,0.7)
	return w
func run()->void:
	for id in ["relay","pip","missing_span"]:
		var samples:Array=[0.5,0.6,0.74,0.8] if id=="pip" else [0.78,0.82,0.95,1.05]
		for scale in samples:
			var w:=fixture(id,scale)
			if id!="pip": check(w.box.position.distance_to(w.cradle_position)>1.6,"Fixture lies outside former precision radius")
			var drop_position:Vector4=w.box.position
			w.deliver()
			if id=="pip":
				check(not w.docked and w.box.position==drop_position,"Tutorial cube does not snap or hover on release")
				for i in range(45): w.step(Vector3.ZERO,false,1.0/60.0,Vector3.RIGHT)
				check(w.docked and w.courier_started and is_equal_approx(w.cube_origin.x,drop_position.x) and w.cube_origin.z<drop_position.z,"Cube settles at the release point before moving")
			else: check(w.docked and w.box.position==w.cradle_position,"Other cradles still center")
			check(is_equal_approx(w.box.scale,scale if id=="pip" else 1.0),"Tutorial preserves cube size; other cradles fit it")
			check(not w.circuit_on,"Docking waits for the next interaction")
			if id=="pip":
				check(w.courier_started,"Cube starts moving once it settles")
				w.courier_time=2.5; w._update_progress()
				check(not w.circuit_on and w.box.position.y>1.0,"Cube travels into hidden Y")
				w.courier_time=5.0; w._update_progress()
				check(w.phase_pulse(true),"Pulse catches cube at receiver")
				w.pulse_time=1.2; w._update_progress()
				check(w.circuit_on,"Locked cube powers exit after visible return")
			else:
				w.turn(45); check(w.circuit_on,"Fitted key reaches actual contact(s)")
		var far:=fixture(id,0.6 if id=="pip" else 0.82)
		far.box.position.x=(6.5 if id=="pip" else far.cradle_position.x-3.5); far.deliver()
		check(not far.docked,"No remote docking outside capture pad")
		if id!="pip":
			var blocked:=fixture(id,0.82)
			blocked.walls.append({"low":blocked.cradle_position+Vector4(-0.55,-2,-1,-2),"high":blocked.cradle_position+Vector4(-0.45,2,3,2),"role":"test_barrier","cell":0})
			blocked.deliver(); check(not blocked.docked,"Magnetic snap cannot cross a solid")
			var close:=fixture(id,0.82)
			close.player=close.cradle_position; close.deliver()
			check(not close.docked,"Docking cannot overlap player or wheel sweep")
		if id!="pip":
			var small:=fixture(id,0.6); small.deliver(); small.turn(45)
			check(small.docked and not small.circuit_on and is_equal_approx(small.box.scale,0.6),"Small transport key still needs enlargement")
		else:
			var large:=fixture(id,1.0); large.deliver()
			check(not large.docked,"Tutorial still needs a small delivery key")
	print("Forgiving docking: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
