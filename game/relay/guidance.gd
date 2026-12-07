extends RefCounted
## Guidance describes physical state; it never grants puzzle progress.
static func objective(w: RefCounted) -> String:
	if w.won: return "Relay restored!"
	if w.circuit_on: return "Reach the exit through the last turquoise doorway."
	if w.docked:
		return "Key too small: U removes it for resizing." if w.box.scale<0.83 else "Hold ← / → until both contact lights turn green."
	if w.cell<3: return "Reach the workshop. Follow copper lines and turquoise doorways."
	if w.cell<=5:
		if w.box.scale>0.7: return "Shrink the copper key to 0.55–0.65 for the narrow slot."
		return "Carry the small key through the slot and on to the expansion gallery."
	if w.box.scale<0.9: return "Enlarge the key to 0.95–1.05. The final relay needs its reach."
	if not w.plate_on: return "Release the key over the violet plate, then pick it up again."
	return "Carry the same key to the gold cradle. Release it to dock."

static func handling(w: RefCounted) -> String:
	if w.docked: return "DOCKED · Arrow keys rotate · U removes an unpowered key"
	if w.grip.hold==w.Grip.Hold.RESIZE:
		return "RESIZING · Nearby wall + walk closer = smaller; distant wall = larger. G commits."
	if w.grip.hold==w.Grip.Hold.CARRY:
		return "CARRYING · T puts the key down. To resize: T down → aim at key → G."
	if w.cell>=3 and absf(w.player[w.frame.hidden()]-w.box.position[w.frame.hidden()])>w.box.half_extents()[w.frame.hidden()]:
		return "KEY IN ANOTHER SLICE · Press H twice for help. Use another frame to move the hidden coordinate."
	if w.cell>=3: return "HANDS FREE · Aim + T to carry, or aim + G to resize. Get within 3 units."
	return "1 XYZ: walk X/Y · 2 XZW: walk X/W · Space: jump the steps · F: inspect"

static func hint(w: RefCounted, depth: int) -> String:
	if depth==0: return "H: show a hint · press again for steps, then route coordinates · F: inspect"
	if depth==3:
		var goal:Vector4=w.Layout.anchor(w.cell+1)
		var text:="DOOR %02d: Y ≈ %.0f, W ≈ %.0f, floor Z %.1f.\n1 (XYZ) changes Y; 2 (XZW) changes W. Then advance in X and jump steps." % [w.cell+1,goal.y,goal.w,goal.z]
		if w.cell in [2,5,8]: text+="\nHousing detour: use %s ≈ −2.4, pass its far edge, then return to the door band." % ("W / key 2" if w.cell==2 else "Y / key 1")
		if w.cell==7: text+="\nPlate: X 140, Y 0, W 0. Aim slightly down; T releases."
		if w.cell==10: text+="\nCradle: X 194, Y 4, W 4. Stand back, aim at the pad; T releases."
		return text
	if w.docked:
		if w.box.scale<0.83: return "This key is too small at every angle. Press U, aim at the key, G; aim toward a distant wall to enlarge, then G to commit."
		return "A corner reaches farther than a face. Hold ← / → and watch the diagram.\nWith scale near 1.0, roughly 45° bridges both contacts."
	if w.circuit_on: return "Both contacts are powered. Leave the key docked and follow the last copper route."
	if w.cell<3:
		return "A doorway may be outside your current W slice. Changing frames reveals W; walking changes it." if depth==1 else "Press 1 and move in Y toward the door band. Press 2 and move in W until the opening appears.\nWalk forward in X; jump each raised step. Your coordinates do not teleport when you switch."
	if w.cell<=5 and w.box.scale>0.7:
		return "The key is wider than the slot. G changes its real size; changing dimensions alone does not shrink it." if depth==1 else "Key starts at X 57, Y 4, W 4, on the workshop landing. Use 1 for Y and 2 for W.\n1. Aim + T to carry it near the end wall (X 72); T puts it down. Aim + G.\n2. Face that nearby wall and walk closer; watch KEY SIZE fall to 0.55–0.65.\n3. G commits. Aim + T to carry. Back away before turning or switching frames."
	if w.cell<=5:
		return "The key now fits. Keep its size and carry it onward with T." if depth==1 else "If resizing, G commits first. Aim at the key and press T.\nUse 1 for Y and 2 for W; line up with the turquoise slot. Strafe while looking along the passage."
	if w.box.scale<0.9:
		return "The small key clears the slot, but cannot reach the final contacts. Restore its size here." if depth==1 else "T puts the key down. Aim at it and G starts resizing.\nAim toward a distant wall, slightly upward to clear the floor; watch SIZE rise to 0.95–1.05.\nG commits; aim at the key and T carries it again."
	if not w.plate_on:
		return "The violet plate opens the service gate and keeps it open. It does not consume the key." if depth==1 else "Carry the key close to the violet pad. Aim toward the pad, slightly down, and T releases.\nPlace its center roughly over the pad in the correct W slice. Green means success.\nAim at the key and T picks it up again; take it through the opened gate."
	return "Bring the reusable key to the gold cradle. Rotation will bridge the two contacts." if depth==1 else "Stand a few steps back from the gold pad. Aim at it and T releases the key into the cradle.\nOnce DOCKED appears, hold ← / → and watch both contact lamps. U removes a wrong-size key."

static func clearance(w: RefCounted) -> String:
	if w.grip.held==null or w.grip.hold!=w.Grip.Hold.CARRY: return ""
	var i:int=w.cell
	var center:Vector4=w.Layout.anchor(i+1)
	if absf(center.x-w.player.x)>6: return ""
	var low:Vector4=w.Layout.door_low(i)
	var high:Vector4=w.Layout.door_high(i)
	var half:Vector4=w.box.half_extents()
	var notes:PackedStringArray=[]
	for axis in [1,2,3]:
		var name:String=w.Frame.AXIS_NAMES[axis]
		var lo:float=low[axis]+half[axis]+0.002
		var hi:float=high[axis]-half[axis]-0.002
		var hidden:=" (hidden)" if axis==w.frame.hidden() else ""
		if lo>hi:
			notes.append("Too large on %s: G resize after putting key down with T." % name)
		elif w.box.position[axis]<lo or w.box.position[axis]>hi:
			var sign_name:="+" if w.box.position[axis]<lo else "−"
			var action:="Lift/lower your aim or jump." if axis==2 else "Use 1 / XYZ to adjust Y." if axis==1 else "Use 2 / XZW to adjust W."
			notes.append("Key hits %s%s rim: move %s%s. %s" % [name,hidden,sign_name,name,action])
	if notes.is_empty():
		if (i==7 and not w.plate_on) or (i==10 and not w.circuit_on): return "KEY FITS · Gate is locked; activate its mechanism first."
		return "KEY FITS · Whole key clears Y / Z / W at its current pose."
	return "DOOR CLEARANCE · "+"\n".join(notes)
