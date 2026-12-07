extends SceneTree
const World=preload("res://game/relay/relay_world.gd")
var w:=World.new()
var failures:=0
func _initialize()->void: run.call_deferred()
func tick(d:Vector3, jump:=false, f:=Vector3.RIGHT)->void:
	w.step(d,jump,1.0/60.0,f,false)
func walk(target:Vector4, max_frames:=1800)->bool:
	for j in range(max_frames):
		var delta:Vector3=w.frame.to_view(target-w.player)
		delta.y=0
		if delta.length()<0.09: return true
		var direction:=delta.normalized()
		tick(direction,w.grounded,direction)
	print("STUCK cell ",w.cell," player ",w.player," target ",target," box ",w.box.position," size ",w.box.scale)
	return false
func check(ok:bool,text:String)->void:
	if not ok: failures+=1; push_error(text)
func run()->void:
	for i in range(12):
		var end:=w.Layout.anchor(i+1)
		# Initial movement-only pass isolates all twelve architectural crossings.
		if i==7: w.plate_on=true
		if i==10: w.circuit_on=true
		var p:=w.player
		if i%2==0:
			p.y=end.y; check(walk(p),"Y approach")
			check(w.switch_frame(1),"XYZ to XZW")
			p=w.player; p.w=end.w; check(walk(p),"W departure")
		else:
			p.w=end.w; check(walk(p),"W approach")
			check(w.switch_frame(0),"XZW to XYZ")
			p=w.player; p.y=end.y; check(walk(p),"Y departure")
		if i in [2,5,8]:
			var axis:=3 if i==2 else 1
			var mode:=1 if i==2 else 0
			if w.frame.mode!=mode: check(w.switch_frame(mode),"Dogleg frame")
			p=w.player; p[axis]=-2.4; check(walk(p),"Side lane")
			p=w.player; p.x=i*18+13.2; check(walk(p),"Pass housing")
			p=w.player; p[axis]=end[axis]; check(walk(p),"Return lane")
			var leave_mode:=1 if i%2==0 else 0
			if w.frame.mode!=leave_mode: check(w.switch_frame(leave_mode),"Exit frame")
		p=w.player; p.x=end.x+0.7; check(walk(p),"Stair and portal")
		print("Crossed ",i+1," at ",w.player," seconds ",w.elapsed)
		if failures: break
	print("Architecture route: ",failures," failures / ",w.shifts," switches / ",w.elapsed," seconds")
	quit(1 if failures else 0)
