extends "res://game/world.gd"
## Isolated free-switch calibration for the Folded Relay integration.
func switch_mode(target: int = -1) -> bool:
	if target < 0: target = (frame.mode + 1) % Frame.MODES.size()
	if target == frame.mode or target < 0 or target >= Frame.MODES.size(): return false
	var old_axis := frame.gravity
	var old_velocity := velocity
	var ok := change_frame(target, Frame.priority_axis(target))
	if ok:
		# Preserve falling speed when the gravity axis survives; never grant jump eligibility.
		velocity = old_velocity if frame.gravity == old_axis else 0.0
		grounded = motor.sweep_blocked(player, frame.gravity, -0.035, player_obstacles())
		message = "Free frame change: all player coordinates preserved."
	else:
		message = "Not enough clearance for the new standing orientation."
	return ok
