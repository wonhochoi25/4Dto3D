extends RefCounted
## Authoritative 4D fixture and finite 4D influence sphere. Godot lights are
## derived 3D rendering proxies, never the source of its shape or position.
var position:Vector4
var color:Color
var energy:=1.8
var radius:=14.0
var housing_half:=Vector4(0.3,0.08,2.65,1.5)
var emitter_half:=Vector4(0.2,0.035,2.5,1.3)
func _init(p:Vector4,tint:Color)->void:
	position=p; color=tint
func housing_low()->Vector4: return position+Vector4(0,0.16,0,0)-housing_half
func housing_high()->Vector4: return position+Vector4(0,0.16,0,0)+housing_half
func emitter_low()->Vector4: return position-emitter_half
func emitter_high()->Vector4: return position+emitter_half
func intersects_emitter(normal:Vector4,origin:Vector4)->bool:
	return absf(normal.dot(position-origin))<normal.abs().dot(emitter_half)
func section(normal:Vector4,origin:Vector4,rows:Array[Vector4])->Dictionary:
	var delta:=position-origin
	var hidden:=absf(normal.dot(delta))
	var range_squared:=radius*radius-hidden*hidden
	var visible:=range_squared>0.0001
	return {"visible":visible,"position":Vector3(rows[0].dot(delta),rows[1].dot(delta),rows[2].dot(delta)),"range":sqrt(maxf(range_squared,0.0)),"energy":energy*maxf(0.0,1.0-hidden*hidden/(radius*radius))}
