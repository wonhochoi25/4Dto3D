extends SceneTree
const World=preload("res://game/relay/relay_world.gd")
var failures:=0
var checks:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok: failures+=1; push_error(label)
func _initialize()->void: run.call_deferred()
func run()->void:
	for mode in range(4):
		var w:=World.new(); w.player=Vector4(3,2,3,2)
		if mode!=0: check(w.switch_frame(mode),"Free frame change away from stations")
		var p:=w.player
		for t in range(90): w.step(Vector3(0.5,0,0.5),false,1.0/60.0,Vector3.RIGHT)
		check(w.player[w.frame.hidden()]==p[w.frame.hidden()],"Hidden coordinate remains fixed")
		check(w.frame.gravity==w.Frame.priority_axis(mode),"Priority gravity mapping")
	var w:=World.new()
	w.player=Vector4(3,2,3,2); check(w.switch_frame(2),"Released-key gravity test frame")
	check(w.box_gravity==2,"Changing view cannot rotate released-object gravity")
	w=World.new()
	var p:=w.player; w.velocity.z=-3
	check(w.switch_frame(1),"Airborne switch")
	check(w.player==p and w.velocity.z==-3 and not w.grounded,"Switch cannot teleport or reset fall")
	w=World.new(); w.player.x=0.4; p=w.player
	check(not w.switch_frame(2) and w.player==p and w.frame.mode==0,"Blocked standing-body change is atomic")
	w=World.new(); w.box.position=w.PLATE+Vector4(0.8,0.7,0,2)
	w.deliver(); check(not w.plate_on,"Wrong W cannot activate plate")
	w.box.position.w=0.6; w.deliver(); check(w.plate_on,"Off-center plate delivery accepted")
	w.box.position=Vector4(150,0,2,0); check(w.plate_on,"Plate remains latched after removal")
	w.player=w.CRADLE-Vector4(3,0,0,0); w.box.position=w.CRADLE; w.box.scale=0.6; w.deliver()
	check(w.docked,"Small key may dock for diagnosis")
	for t in range(91): w.turn(1)
	check(not w.circuit_on,"Small conductor never bridges contacts")
	w.unseat(); check(not w.docked,"Wrong-size key can be recovered")
	w.box.scale=1.0; w.deliver(); w.turn(0)
	check(not w.circuit_on,"Unrotated full-size conductor cannot finish")
	w.turn(45); check(w.circuit_on and w.lamps[0] and w.lamps[1],"Rotated geometric contacts latch")
	w.section=3; w.remember(); var snap:=w.checkpoint.duplicate(true)
	w.box.scale=0.5; w.plate_on=false; w.circuit_on=false; w.player=Vector4.ZERO; w.recover()
	check(w.player==snap.player and w.box.scale==snap.scale and w.circuit_on==snap.circuit and w.plate_on==snap.plate and w.docked==snap.docked,"Recovery restores coherent player/key/mechanism state")
	w=World.new()
	var a:=Vector4(88,4,4.7,4); var b:=Vector4(92,4,4.7,4)
	check(w.Placement.safe_fraction(a,b,Vector4.ONE,Vector4.ONE,w.physical_walls())<1,"Full key blocked by physical cargo slot")
	check(w.Placement.safe_fraction(a,b,Vector4.ONE*0.65,Vector4.ONE*0.65,w.physical_walls())==1,"Small key fits cargo slot with clearance")
	a=Vector4(143,0,1.1,0); b=Vector4(145,0,1.1,0)
	check(w.Placement.safe_fraction(a,b,w.frame.half_size(),w.frame.half_size(),w.physical_walls())<1,"Closed service gate blocks passage")
	w.plate_on=true
	check(w.Placement.safe_fraction(a,b,w.frame.half_size(),w.frame.half_size(),w.physical_walls())==1,"Latched service gate opens passage")
	for i in range(12):
		var entry:=w.Layout.anchor(i); var leave:=w.Layout.anchor(i+1)
		# All frames have at least .28 half-extent in every dimension. Use the
		# largest possible throat intervals, not just a canonical standing pose.
		check(absf(entry.x-leave.x)>0.36,"Serial X-disjoint bulkheads")
		check(absf(entry.y-leave.y)>2*(w.Layout.DOOR_RADIUS-0.28),"Y-disjoint throat intervals")
		check(absf(entry.w-leave.w)>2*(w.Layout.DOOR_RADIUS-0.28),"W-disjoint throat intervals")
		check(absf(entry.z-leave.z)>3.3-2*0.28,"Z-disjoint throat intervals in every frame")
	# Every normal transport opening accepts a max-size key offset by one unit
	# in either lateral coordinate; the intentional Y sizing slot is exempt.
	for i in range(12):
		var c:=w.Layout.anchor(i+1)
		w.plate_on=true; w.circuit_on=true
		for axis in [1,3]:
			if i==4 and axis==1: continue
			for offset in [-1.0,1.0]:
				var from:=c+Vector4(-2,0,1.5,0); from[axis]+=offset
				var to:=from+Vector4(3.6 if i==11 else 4.0,0,0,0)
				var key_half:=Vector4.ONE*1.05
				if i==4: key_half=Vector4.ONE*0.65
				check(w.Placement.safe_fraction(from,to,key_half,key_half,w.physical_walls())==1,"Off-center cargo clears transport doorway %d" % (i+1))
	for wall in w.walls:
		for axis in range(4): check(wall.low[axis]<wall.high[axis],"Positive four-dimensional solid")
	print("Relay rules: ",checks," checks / ",failures," failures")
	quit(1 if failures else 0)
