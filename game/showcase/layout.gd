extends RefCounted
const Builder=preload("res://hybrid/imported/scripts/campaign/chamber_builder.gd")
const TITLES=["THE MOVING SLICE", "THE KEY AND THE SLOT", "FOLDED SERVICE LOOP", "THE CONTACT CROWN"]
const Light4D=preload("res://game/showcase/light_4d.gd")
static func lights()->Array:
	var result:Array=[]
	for i in range(4): result.append(Light4D.new(Vector4(4+i*11,1.4,2.9,0 if i==0 else 3),Color("ffcd91") if i%2 else Color("8bcce2")))
	return result
const CRADLE=Vector4(39,0,1.052,3)
static func build(lighting:Array=[])->Array[Dictionary]:
	var walls:Array[Dictionary]=[]
	add(walls,Vector4(-1,-5,-1,-3),Vector4(0,7,7,9),"shell")
	add(walls,Vector4(0,-6,-1,-3),Vector4(48,-5,7,9),"shell")
	add(walls,Vector4(0,7,-1,-3),Vector4(48,8,7,9),"shell")
	add(walls,Vector4(0,-5,-1,-4),Vector4(48,7,7,-3),"shell")
	add(walls,Vector4(0,-5,-1,9),Vector4(48,7,7,10),"shell")
	add(walls,Vector4(0,-5,-1,-3),Vector4(48,7,0,9),"floor")
	add(walls,Vector4(0,-5,6,-3),Vector4(48,7,7,9),"ceiling")
	add(walls,Vector4(48,-5,-1,-3),Vector4(49,7,7,9),"shell")
	partition(walls,8,2.6,3,2.15,"bulkhead")
	partition(walls,22,0.75,3,2.6,"slot")
	# A safe -X support wall, away from the transport lane at Y=0.
	add(walls,Vector4(25,2.5,0,-3),Vector4(25.3,6,5,9),"gravity_wall")
	# A compact folded service dogleg: first move out in W, then return in W
	# and cross Y to reach the second opening. No scripted switch flags.
	offset_partition(walls,28.5,-2.5,6.4,"fold_out")
	offset_partition(walls,32,2.5,3.0,"fold_back")
	for light in (lights() if lighting.is_empty() else lighting): add(walls,light.housing_low(),light.housing_high(),"light_housing")
	partition(walls,43,2.6,3,2.6,"bulkhead")
	add(walls,Vector4(42.79,-2.6,0,0.4),Vector4(43.21,2.6,4.2,5.6),"final_gate")
	return walls
static func partition(out:Array[Dictionary],x:float,y_radius:float,w:float,w_radius:float,role:String)->void:
	var panel:=Builder.box(Vector4(x-0.2,-5,-1,-3),Vector4(x+0.2,7,6,9))
	var hole:=Builder.box(Vector4(x-0.3,-y_radius,0,w-w_radius),Vector4(x+0.3,y_radius,4.2,w+w_radius))
	for slab in Builder.carve(panel,[hole]): add(out,slab.min,slab.max,role)
static func offset_partition(out:Array[Dictionary],x:float,y:float,w:float,role:String)->void:
	var panel:=Builder.box(Vector4(x-0.2,-5,-1,-3),Vector4(x+0.2,7,6,9))
	var opening:=Builder.box(Vector4(x-0.3,y-1.8,0,w-1.8),Vector4(x+0.3,y+1.8,4.2,w+1.8))
	for slab in Builder.carve(panel,[opening]): add(out,slab.min,slab.max,role)
static func add(out:Array[Dictionary],low:Vector4,high:Vector4,role:String)->void:
	out.append({"low":low,"high":high,"role":role,"cell":0})
