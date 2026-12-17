extends RefCounted
const Light4D=preload("res://game/runtime/light_4d.gd")

static func lights()->Array:
	var result:Array=[]
	for x in [26.0,35.0,45.0,51.0]:
		result.append(Light4D.new(Vector4(x,1.5,3.2,3),Color("ffca83") if x<35 else Color("82dfd4")))
	return result

static func add(out:Array[Dictionary],low:Vector4,high:Vector4,role:String)->void:
	out.append({"low":low,"high":high,"role":role,"cell":0})

static func build()->Array[Dictionary]:
	var walls:Array[Dictionary]=[]
	add(walls,Vector4(22,-5,-1,0),Vector4(54,7,0,7),"floor")
	add(walls,Vector4(22,-5,6,0),Vector4(54,7,7,7),"ceiling")
	add(walls,Vector4(22,-5,0,0),Vector4(54,-4.8,6,7),"shell")
	add(walls,Vector4(22,6.8,0,0),Vector4(54,7,6,7),"shell")
	add(walls,Vector4(22,-5,0,0),Vector4(54,7,6,0.2),"shell")
	add(walls,Vector4(22,-5,0,6.8),Vector4(54,7,6,7),"shell")
	add(walls,Vector4(22,-5,0,0),Vector4(22.2,7,6,7),"shell")
	add(walls,Vector4(53.8,-5,0,0),Vector4(54,7,6,7),"shell")
	add(walls,Vector4(30,-5,0,0),Vector4(30.25,7,5.7,7),"projection_gate")
	add(walls,Vector4(40,-5,0,0),Vector4(40.25,7,5.7,7),"phase_gate")
	add(walls,Vector4(51,-5,0,0),Vector4(51.25,7,5.7,7),"final_gate")
	for light in lights(): add(walls,light.housing_low(),light.housing_high(),"light_housing")
	return walls
