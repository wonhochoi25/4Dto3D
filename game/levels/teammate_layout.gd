extends RefCounted
## Standing-player adaptation of the original b3770fa Survey School / Missing Span.
## X is the long corridor; Z is up. The original receiver-along-W topology stays.
const Builder=preload("res://scripts/core/geometry/box_carver_4d.gd")
const Light4D=preload("res://game/runtime/light_4d.gd")
static func add(out:Array[Dictionary],low:Vector4,high:Vector4,role:String)->void:
	out.append({"low":low,"high":high,"role":role,"cell":0})
static func shell(out:Array[Dictionary],low:Vector4,high:Vector4)->void:
	for axis in range(4):
		var a:=low-Vector4.ONE; var b:=high+Vector4.ONE; b[axis]=low[axis]
		add(out,a,b,"floor" if axis==2 else "shell")
		a=low-Vector4.ONE; b=high+Vector4.ONE; a[axis]=high[axis]
		add(out,a,b,"ceiling" if axis==2 else "shell")
static func partition(out:Array[Dictionary],x:float,low:Vector4,high:Vector4,y_radius:float,w:float,w_radius:float,role:String)->void:
	var panel:=Builder.box(Vector4(x-0.2,low.y,0,low.w),Vector4(x+0.2,high.y,high.z,high.w))
	var hole:=Builder.box(Vector4(x-0.3,-y_radius,0,w-w_radius),Vector4(x+0.3,y_radius,4.2,w+w_radius))
	for piece in Builder.carve(panel,[hole]): add(out,piece.min,piece.max,role)
static func fixture(p:Vector4,warm:bool)->RefCounted:
	return Light4D.new(p,Color("ffcd91") if warm else Color("8bcce2"))
static func rail(a:Vector4,b:Vector4,color:=Color("d7aa65"))->Array:
	return [a,b,color]
static func build(tutorial:bool)->Dictionary:
	var low:=Vector4(-14,-5,0,-2) if tutorial else Vector4(-16,-5,0,-3)
	var high:=Vector4(18,5,6,15) if tutorial else Vector4(20,5,6,9)
	var cradle:=Vector4(15.2,0,0.652,10.1) if tutorial else Vector4(8.8,0,1.052,3)
	var start:=Vector4(-12,0,0.852,0)
	var key:=Vector4(5.0,-2.5,1.002,6) if tutorial else Vector4(-9,0,1.002,0)
	var walls:Array[Dictionary]=[]; shell(walls,low,high)
	if tutorial:
		partition(walls,0,low,high,2.6,6,2.1,"bulkhead")
		partition(walls,8,low,high,0.75,6,2.6,"slot")
		# Receiver remains sideways along W after the delivery slot.
		add(walls,Vector4(low.x,low.y,0,12.5),Vector4(high.x,high.y,6,12.7),"final_gate")
	else:
		partition(walls,0,low,high,0.75,3,1.8,"slot")
		partition(walls,15.6,low,high,2.6,3,2.6,"bulkhead")
		add(walls,Vector4(15.39,-2.6,0,0.4),Vector4(15.81,2.6,4.2,5.6),"final_gate")
	# Brass jaws, outside the conductor's real Y extent, bound the receiver.
	for side in [-1,1]:
		var center:=cradle+Vector4(0,side*1.8,0.25,0)
		add(walls,center-Vector4(1.2,0.1,0.85,1.3),center+Vector4(1.2,0.1,0.85,1.3),"jaw")
	var lights:Array=[]
	for p in ([Vector4(-7,3,2.9,0),Vector4(3,3,2.9,6),Vector4(11,3,2.9,6),Vector4(14,3,2.9,10.1)] if tutorial else [Vector4(-11,3,2.9,0),Vector4(-4,3,2.9,3),Vector4(5,3,2.9,3),Vector4(14,3,2.9,3)]):
		var light=fixture(p,lights.size()%2==1); lights.append(light); add(walls,light.housing_low(),light.housing_high(),"light_housing")
	var decor:Array=[]
	var band_w:=6.0 if tutorial else 3.0
	decor.append(rail(Vector4(-12,-0.08,0.02,-0.08),Vector4(-4,0.08,0.06,0.08)))
	decor.append(rail(Vector4(-5,-0.08,0.02,0),Vector4(-4.8,0.08,0.06,band_w+0.1),Color("66dbc5")))
	decor.append(rail(Vector4(-5,-0.08,0.02,band_w-0.08),Vector4(cradle.x,0.08,0.06,band_w+0.08)))
	if tutorial: decor.append(rail(Vector4(13.0,-0.08,0.02,6),Vector4(13.2,0.08,0.06,13.6),Color("66dbc5")))
	var slot_x:=8.0 if tutorial else 0.0
	for y in [-0.78,0.78]: decor.append(rail(Vector4(slot_x-0.25,y-0.035,0,band_w-2.6),Vector4(slot_x-0.23,y+0.035,4.2,band_w+2.6),Color("66dbc5")))
	var board_w:=band_w if tutorial else 0.0
	# Near-surface board repeats the slot's width, placed safely beside its lane.
	decor.append(rail(Vector4(slot_x-0.27,-3.3,0.8,board_w-1.3),Vector4(slot_x-0.23,-1.7,3.4,board_w+1.3),Color("65c6ce")))
	if tutorial:
		# One start plate and two distinct pads. Only the far pad meets the
		# courier's 4D route; both pads are visible in the current XZW slice.
		decor.append(rail(Vector4(9.8,-1.1,0.02,9.35),Vector4(11.2,1.1,0.07,10.85),Color("7af0d7")))
		for x in [12.4,15.2]: decor.append(rail(Vector4(x-0.65,-1.1,0.02,9.35),Vector4(x+0.65,1.1,0.07,10.85),Color("d9ac65")))
	else: decor.append(rail(cradle-Vector4(2.2,1.4,cradle.z-0.02,1.8),cradle+Vector4(2.2,1.4,0.06-cradle.z,1.8),Color("d9ac65")))
	var anchors:Array=[Vector4(-5,0,3.5,0),Vector4(5 if tutorial else -5,-2.5,3.6,band_w),Vector4(11 if tutorial else 4,0,3.6,band_w),cradle+Vector4(0,0,3.2,0)]
	return {"walls":walls,"player":start,"key":key,"cradle":cradle,"lights":lights,"low":low,"high":high,"display":{"pip_positions":[Vector4(-5,0,1.8,0),Vector4(4 if tutorial else -4,-2.5,2.0,6 if tutorial else 0),Vector4(11 if tutorial else 4,0,2.0,6 if tutorial else 3),cradle+Vector4(-1.1,0,2.5,0)],"decor":decor,"rims":[],"anchors":anchors,"texts":["FOLLOW PIP / THE HIDDEN DOOR","SIZING BOARD / G shrinks · T carries","TRANSFER LANDING / carry along W" if tutorial else "INSTRUMENT BAY / enlarge again","COURIER TRIAL / STEP ON THE LIGHT" if tutorial else "THE MISSING SPAN / two contacts"]}}
