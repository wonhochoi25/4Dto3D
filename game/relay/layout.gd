extends RefCounted
const Builder = preload("res://hybrid/imported/scripts/campaign/chamber_builder.gd")
const LENGTH := 18.0
const COUNT := 12
const DOOR_RADIUS := 2.15
const DOOR_HEIGHT := 3.3
static func door_low(i: int) -> Vector4:
	var b:=anchor(i+1)
	return b-Vector4(0.2,0.75 if i==4 else DOOR_RADIUS,0,DOOR_RADIUS)
static func door_high(i: int) -> Vector4:
	var b:=anchor(i+1)
	return b+Vector4(0.2,0.75 if i==4 else DOOR_RADIUS,DOOR_HEIGHT,DOOR_RADIUS)
const TITLES := ["The Split Approach", "The Needleworks", "The Return Bus", "The Contact Crown"]
const BEATS := ["Find the seam", "The wall-side balcony", "The backward turn", "Size the conductor", "The staggered slot", "The blind elbow", "Expand the conductor", "Latch the service plate", "The return tunnel", "The crown walk", "Bridge both contacts", "The final fold"]
static func anchor(i: int) -> Vector4:
	return Vector4(i * LENGTH, 0 if i % 2 == 0 else 4, 0 if i % 2 == 0 else 3.6, 0 if i % 2 == 0 else 4)
static func build() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	add(result, Vector4(-1,-5,-1,-5), Vector4(0,9,9,9), "shell", 0)
	add(result, Vector4(0,-6,-1,-5), Vector4(219,-5,9,9), "shell", -1)
	add(result, Vector4(0,9,-1,-5), Vector4(219,10,9,9), "shell", -1)
	add(result, Vector4(0,-5,-1,-6), Vector4(219,9,9,-5), "shell", -1)
	add(result, Vector4(0,-5,-1,9), Vector4(219,9,9,10), "shell", -1)
	add(result, Vector4(0,-5,8,-5), Vector4(219,9,9,9), "ceiling", -1)
	for i in range(COUNT):
		var a := anchor(i)
		var b := anchor(i+1)
		# Wide six-step stairs span Y/W: no airborne flight or narrow timing jumps.
		for j in range(8):
			var x0: float = a.x + (0.0 if j == 0 else 4.0 + (j-1)*1.35)
			var x1: float = a.x + (4.0 + j*1.35 if j < 7 else LENGTH)
			var h: float = lerpf(a.z,b.z,clampf(float(j)/6.0,0,1))
			add(result,Vector4(x0,-5,-1,-5),Vector4(x1,9,h,9),"floor",i)
		# Service machinery makes three real doglegs rather than a straight stair run.
		# Each partition spans Z and the other lateral axis, so inspection cannot
		# reveal an imaginary shortcut through its unseen fourth-dimensional side.
		if i in [2,5,8]:
			var low := Vector4(a.x+10.8,-5,-1,-5)
			var high := Vector4(a.x+11.4,9,8,9)
			low[3 if i==2 else 1]=-1.0
			add(result,low,high,"machine",i)
		var low:=door_low(i); var high:=door_high(i)
		var opening := Builder.box(low,high)
		var bulkhead := Builder.box(Vector4(b.x-0.18,-5,-1,-5),Vector4(b.x+0.18,9,8,9))
		for slab in Builder.carve(bulkhead,[opening]): add(result,slab.min,slab.max,"bulkhead",i)
		if i == 7 or i == 10:
			add(result,low,high,"service_gate" if i==7 else "final_gate",i)
	# Exit landing and closing shell.
	add(result,Vector4(216,-5,-1,-5),Vector4(219,9,0,9),"floor",12)
	add(result,Vector4(219,-5,-1,-5),Vector4(220,9,9,9),"shell",12)
	return result
static func add(out: Array[Dictionary], low: Vector4, high: Vector4, role: String, cell: int) -> void:
	out.append({"low":low,"high":high,"role":role,"cell":cell})
