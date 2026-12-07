extends "res://game/runtime/animated_world.gd"
const ExhibitLayout=preload("res://game/levels/relay/layout.gd")
func _init()->void:
	lights_4d=ExhibitLayout.lights()
	super({"walls":ExhibitLayout.build(lights_4d),"player":Vector4(2,0,0.852,0),"key":Vector4(13,0,1.002,3),"cradle":ExhibitLayout.CRADLE})
	supports_presets=true
	message="Restore the relay. V opens the slice/projection specimen; M shows the math."
func _update_progress()->void:
	cell=0 if player.x<9 else 1 if player.x<22.5 else 2 if player.x<32 else 3
	if box.position.x-box.half_extents().x>22.2: small_slot_cleared=true
	if cell>section and grounded:
		section=cell; remember(); message="Station checkpoint saved. B recovers the player and key together."
	if player.z < -2 or player.x < -2 or player.w < -3.1 or player.y < -5.1: recover()
	won=circuit_on and player.x>45.5
func bookmark(station:int)->void:
	cancel_transition(); grip.release(); frame.mode=0; frame.gravity=2
	player=[Vector4(2,0,0.852,0),Vector4(10.7,0,0.852,3),Vector4(24,0,0.852,3),Vector4(33,0,0.852,3)][station]
	box.position=[Vector4(13,0,1.002,3),Vector4(13,0,1.002,3),Vector4(27,0,0.652,3),Vector4(35.3,0,0.652,3)][station]
	box.scale=0.65 if station>=2 else 1.0
	velocity=Vector4.ZERO; box_velocity=0; box_gravity=2; grounded=false
	docked=false; circuit_on=false; lamps=[false,false]; angle=0; won=false; section=station; cell=station
	small_slot_cleared=station>=2; preset_used=true; revision+=1; remember()
	message="PRESENTER PRESET %d · authored recovery state, not a played solution" % (station+1)
