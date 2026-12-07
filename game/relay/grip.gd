extends "res://hybrid/object_interaction/grab_controller_4d.gd"
var body_center := Vector4.ZERO
func _with_player(obstacles: Array[Dictionary], _eye: Vector4) -> Array[Dictionary]:
	var result: Array[Dictionary] = obstacles.duplicate()
	result.append(Placement.bounds(body_center,player_half))
	return result

func try_switch_slice(player: Vector4, slice: Dictionary, forward: Vector3, obstacles: Array[Dictionary]) -> Result:
	var result := super.try_switch_slice(player,slice,forward,obstacles)
	if result != Result.PATH_BLOCKED or held == null: return result
	var half := held.half_extents()
	var direction := _lift(forward.normalized(),slice.axes)
	var near := player+direction*_minimum_carry_distance(direction,half)
	var far := near+direction*_carry_gap(half)
	var constraints := _with_player(obstacles,player)
	if not _clear_path(near,near,half,constraints): return result
	var destination := near.lerp(far,Placement.safe_fraction(near,far,half,half,constraints))
	# Outer elbow route keeps a large object from cutting diagonally through
	# the player's standing body. Both complete segments remain collision checked.
	var corner := held.position+destination-player
	corner[slice.axes[1]]=maxf(held.position[slice.axes[1]],destination[slice.axes[1]])
	if _clear_path(held.position,corner,half,constraints) and _clear_path(corner,destination,half,constraints):
		held.position=destination
		return Result.OK
	return result

func _carry_gap(_half: Vector4) -> float:
	return 0.55

func _carry_toward_aim(player: Vector4, axes: Array, aim: Vector3, delta: float, obstacles: Array[Dictionary]) -> void:
	super._carry_toward_aim(player,axes,aim,delta,obstacles)
	if not carry_limited or held == null: return
	var direction := _lift(aim,axes)
	var half := held.half_extents()
	var target := player+direction*(_minimum_carry_distance(direction,half)+_carry_gap(half))
	var corner := held.position+target-player
	corner[axes[1]]=maxf(held.position[axes[1]],target[axes[1]])
	var constraints := _with_player(obstacles,player)
	if _clear_path(held.position,corner,half,constraints) and _clear_path(corner,target,half,constraints):
		held.position=held.position.lerp(corner,minf(1.0,carry_speed*delta/maxf(held.position.distance_to(corner),0.0001)))
