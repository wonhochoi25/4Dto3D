extends Node3D
## Shared camera/render resources. Level geometry lives in the concrete renderer.
const Hull=preload("res://scripts/rendering/solid_hull_renderer.gd")
const Shape=preload("res://scripts/core/geometry/generators/tesseract.gd")
const Slice=preload("res://scripts/core/math/slice_4d.gd")
const Transform=preload("res://scripts/core/math/transform_4d.gd")
var camera:=Camera3D.new()
var cargo:=Hull.new()
var marker:=MeshInstance3D.new()
var shape:=Shape.new()
var conductor_material:=ShaderMaterial.new()
var yaw:=-PI/2
var pitch:=0.0
var orbit_yaw:=-0.8
var orbit_pitch:=0.55
var zoom:=25.0
var survey:=false
var xray:=true
var revision:=""
func _ready()->void:
	add_child(cargo); add_child(camera); camera.near=0.04; camera.far=110; camera.make_current()
	var env:=WorldEnvironment.new(); env.environment=Environment.new(); env.environment.background_mode=Environment.BG_COLOR; env.environment.background_color=Color("101a25"); env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; add_child(env)
	var mesh:=BoxMesh.new(); mesh.size=Vector3(0.56,1.7,0.56); marker.mesh=mesh
	var mat:=StandardMaterial3D.new(); mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED; mat.albedo_color=Color("66ddd9"); marker.material_override=mat; add_child(marker)
func forward()->Vector3: return Basis.from_euler(Vector3(pitch,yaw,0))*Vector3.FORWARD
func movement(local:Vector3)->Vector3: return Basis(Vector3.UP,yaw)*local
func look(delta:Vector2)->void:
	yaw=wrapf(yaw-delta.x*0.0022,-PI,PI); pitch=clampf(pitch-delta.y*0.0022,-1.45,1.45)
