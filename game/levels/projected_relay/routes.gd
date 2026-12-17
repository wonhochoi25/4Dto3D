extends RefCounted
## Three projected ribbons. Their XYZ silhouettes are similar, but only B has
## a continuous copper path in the source four-dimensional geometry.
const HEIGHTS=[0.8,1.6,2.4]
const CORRECT:=1

static func anchor(index:int)->Vector4:
	return Vector4(27,0,HEIGHTS[index],3)

static func carriers()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for z in HEIGHTS:
		result.append({"low":Vector4(25.25,-0.18,z-0.17,2.05),"high":Vector4(28.75,0.18,z+0.17,3.95),"role":"route_carrier","cell":0})
	return result

static func segments(index:int)->Array[Dictionary]:
	var z:float=HEIGHTS[index]
	var result:Array[Dictionary]=[]
	var points:Array[Vector4]=[]
	if index==CORRECT:
		points=[Vector4(25.40,-0.22,z,2.45),Vector4(26.30,-0.22,z,2.45),Vector4(27.00,-0.22,z,3.00),Vector4(27.70,-0.22,z,3.55),Vector4(28.60,-0.22,z,3.55)]
		for i in range(points.size()-1): result.append({"a":points[i],"b":points[i+1],"copper":true})
	else:
		var first_w:float=2.45 if index==0 else 3.55
		var second_w:float=3.55 if index==0 else 2.45
		result.append({"a":Vector4(25.40,-0.22,z,first_w),"b":Vector4(26.98,-0.22,z,first_w),"copper":true})
		result.append({"a":Vector4(27.02,-0.22,z,second_w),"b":Vector4(28.60,-0.22,z,second_w),"copper":true})
	return result

static func continuous(index:int)->bool:
	var path:=segments(index)
	for i in range(path.size()-1):
		if (path[i].b as Vector4).distance_to(path[i+1].a)>0.02: return false
	return path.size()>0
