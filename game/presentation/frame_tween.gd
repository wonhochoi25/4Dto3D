extends RefCounted
## An SO(4) frame path. Visible endpoint signs match Frame; the hidden normal's
## sign is chosen for positive orientation (the slicing plane is unchanged).
const Frame=preload("res://game/runtime/frame.gd")
var source:Array[Vector4]=[]
var target:Array[Vector4]=[]
var rotations:Array[Dictionary]=[]
static func endpoint(mode:int)->Array[Vector4]:
	var f:=Frame.new(); f.mode=mode; f.gravity=Frame.priority_axis(mode)
	var axes:Array=f.axes(); axes.append(f.hidden())
	var inversions:=0
	for i in range(4):
		for j in range(i+1,4):
			if axes[i]>axes[j]: inversions+=1
	var rows:Array[Vector4]=[]
	for axis in axes:
		var row:=Vector4.ZERO; row[axis]=1; rows.append(row)
	if inversions%2: rows[3]=-rows[3]
	return rows
func setup(from:int,to:int)->void:
	setup_rows(endpoint(from),endpoint(to))
func setup_rows(from_rows:Array[Vector4],to_rows:Array[Vector4])->void:
	source=from_rows.duplicate(); target=to_rows.duplicate(); rotations.clear()
	var working:Array[Vector4]=source.duplicate()
	for i in range(3):
		for j in range(3,i,-1):
			var a:float=target[i].dot(working[i]); var b:float=target[i].dot(working[j])
			if absf(b)<0.000001 and a>=0: continue
			var theta:=atan2(b,a)
			rotations.append({"i":i,"j":j,"angle":theta})
			apply_rotation(working,i,j,theta)
static func apply_rotation(rows:Array[Vector4],i:int,j:int,a:float)->void:
	var first:=rows[i]; var second:=rows[j]
	rows[i]=first*cos(a)+second*sin(a)
	rows[j]=-first*sin(a)+second*cos(a)
func sample(t:float)->Dictionary:
	var rows:Array[Vector4]=source.duplicate()
	for rotation in rotations: apply_rotation(rows,rotation.i,rotation.j,rotation.angle*clampf(t,0,1))
	var visible:Array[Vector4]=[rows[0],rows[1],rows[2]]
	return {"rows":visible,"normal":rows[3]}
static func project(p:Vector4,rows:Array[Vector4])->Vector3:
	return Vector3(rows[0].dot(p),rows[1].dot(p),rows[2].dot(p))
