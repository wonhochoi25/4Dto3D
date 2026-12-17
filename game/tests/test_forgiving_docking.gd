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
	w.box.scale=scale; w.box.position=w.cradle_position+(Vector4(-0.6,0.6,0.25,0.65) if id=="pip" else Vector4(-1.8,0.25,0.3,0.7))
	return w
func run()->void:
	for id in ["relay","pip","missing_span"]:
		var samples:Array=[0.5,0.6,0.74,0.8] if id=="pip" else [0.78,0.82,0.95,1.05]
		for scale in samples:
			var w:=fixture(id,scale)
			if id!="pip": check(w.box.position.distance_to(w.cradle_position)>1.6,"Fixture lies outside former precision radius")
			var drop_position:Vector4=w.box.position
			w.deliver()
			check(w.docked and w.box.position==(drop_position if id=="pip" else w.cradle_position),"Tutorial keeps the cube where dropped; other cradles still center")
			check(is_equal_approx(w.box.scale,scale if id=="pip" else 1.0),"Tutorial preserves cube size; other cradles fit it")
			check(not w.circuit_on,"Docking waits for the next interaction")
			if id=="pip":
				w.courier_started=true; w.courier_time=2.5; w._update_progress()
				check(not w.circuit_on and w.docked,"Cube waits while the courier is outside the slice")
				w.courier_time=5.5; w._update_progress()
				check(w.handoff_started and not w.circuit_on and w.box.position==drop_position,"Courier starts a visible handoff without a snap")
				w.courier_time=6.5; w._update_progress()
				check(w.box.position.z>drop_position.z and w.box.position.y<0.1 and not w.circuit_on,"Courier lifts the cube before leaving the slice")
				w.courier_time=7.5; w._update_progress()
				check(w.circuit_on and w.box.position.y>3.0,"Courier carries the cube into hidden Y before powering exit")
			else:
				w.turn(45); check(w.circuit_on,"Fitted key reaches actual contact(s)")
		var far:=fixture(id,0.6 if id=="pip" else 0.82)
		far.box.position.x=far.cradle_position.x-3.5; far.deliver()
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
