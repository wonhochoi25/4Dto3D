extends RefCounted
## Adapted from the teammate tutorial's Pip teaching approach. Physical state,
## never lesson flags or mode locks, determines what the player may do.
static func goal(w:RefCounted)->String:
	if w.has_method("goal"): return w.goal()
	if w.won: return "Relay restored."
	if w.circuit_on: return "Leave the key mounted and walk through the exit."
	if w.docked: return "Rotate the conductor to reach both contacts."
	return ["Find a doorway in another slice.","Make the copper key fit the turquoise slot.","Carry the key out through W, then back through the service loop.","Restore the key's size and dock it in the crown."][w.cell]
static func brief(w:RefCounted)->String:
	if w.experience_id!="pip": return text(w,0)
	if w.transitioning: return "The slice is turning; your 4D coordinates stay fixed."
	if w.won: return "Delivery complete. Try The Missing Span from the menu."
	if w.circuit_on: return "Pulse connected. Press 2 for XZW, then follow the green W rail past W 13.3." if w.frame.mode!=1 else "Pulse connected. Follow the green W rail past W 13.3."
	if w.courier_started: return "Press 2 for XZW and follow W into the last room first." if w.player.w<8.5 else "Track the moving cube in Q. Left click when it meets the receiver ghost."
	if w.grip.hold==w.Grip.Hold.RESIZE: return "Move toward the gauge until the key fits; press G to keep that size."
	if w.cell==0:
		if w.player.x<-5.5: return "Follow the copper rail to Pip's marker."
		if w.frame.mode==1:
			return "Follow the lit W rail toward the doorway, then return to XYZ with 1." if w.player.w<3.9 or w.player.w>8.1 else "You reached the doorway band. Press 1 for XYZ, then walk through."
		if w.player.w>=3.9 and w.player.w<=8.1: return "The doorway is open in this slice. Walk through."
		return "The doorway is farther along W. Use Q to preview XZW, then press Enter to enter it."
	if w.cell==1:
		return "Put the key by the sizing gauge. Use G to make its outline fit." if w.box.scale>0.7 else "The key fits. Carry it through the turquoise slot with T."
	if w.cell==2: return "Press 2 for XZW so you can walk along W. Carry the cube to W about 10." if w.frame.mode!=1 else "Follow the turquoise W rail to about 10, then put down the cube with T."
	return "Press 2 for XZW, then put down the cube near W 10." if w.frame.mode!=1 else "Put down the cube near W 10 with T. Open Q to track it."
static func text(w:RefCounted,depth:int)->String:
	if w.has_method("pip_text"): return w.pip_text(depth)
	if w.transitioning: return "Same world, same player position. The slice is rotating; movement resumes at its checked endpoint."
	if w.won: return "Both contacts are powered. You changed the view, the key's size and its orientation—all in one four-dimensional world."
	if w.circuit_on: return "Leave the key here. Walk around the cradle and through the open shutter." if depth<2 else "Move Y toward −2.4, walk past the key toward X42, return Y toward 0, then walk through the exit."
	if w.docked:
		if w.box.scale<0.83: return "Even the corners fall short. Press U to remove the key, then use G toward a distant surface to enlarge it."
		return "The orange A/B dots are contacts. Hold an arrow key and watch the key's corners reach them." if depth<2 else "Hold Right toward 45°. Both hints turn green when the actual solid reaches them. Rotation does not change size."
	if w.cell==0:
		return ["I'm Pip, your survey instrument. The rail continues along W. Press F to inspect; press 2 to make W a walking direction.","A frame change leaves your coordinates unchanged. Walk along W, then return to XYZ to see the doorway.","Facing forward: 2 selects XZW, D moves along +W, and 1 returns to XYZ. Then W walks through the opening.","Aim for W≈3. The ruler shows the doorway band; you do not need one exact coordinate. 1=XYZ, 2=XZW, 3=XYW, 4=YZW."][depth]
	if w.grip.hold==w.Grip.Hold.RESIZE:
		return "G holds apparent size. A nearby wall makes it smaller; a distant wall lets it grow. G again commits." if depth<2 else "For the slot, commit near 0.6. For the crown, aim slightly up toward a distant wall and commit near 1.0. Then aim at the key and T to carry."
	if w.cell==1:
		if w.box.scale>0.7:
			return ["The carrier fits; the key does not. T picks up at fixed size. G is the resizing grip.","Bring the key to the cyan sizing board. Put it down with T, aim at it and press G, then step toward the board.","Carry near X18 / Y2.5 / W3. T down → aim + G → walk toward the board → G commit at 0.55–0.65 → aim + T.","The board matches the slot. After shrinking, back away to X18, move Y toward 0, and carry through X22 with W near 3."][depth]
		return "Good fit. Carry with T, keeping that size. Follow the turquoise slot." if depth<2 else "If G is active, G commits first. Aim + T to carry; return Y near 0 and keep W near 3 while crossing X22."
	if w.cell==2:
		if w.player.x<29:
			return "This opening lies farther along W. Align with its side lane, then change frames while carrying." if depth<2 else "Use 1 to reach Y≈−2.5, then 2 to reach W≈6.4. Face forward while strafing. Pass the first opening into the turning pocket."
		return "Now return along W. Your earlier W progress was useful, but this next leg needs a different band." if depth<2 else "Stay facing forward. In 2 return W toward 3; press 1 and move Y toward +2.5. Pass the second opening, then return Y toward 0."
	if w.box.scale<0.9:
		return "The slot needed it small. The relay needs its reach back. This bay gives a resize grip room to grow." if depth<2 else "T down → aim at key + G → aim toward a distant wall slightly upward → G commit at 0.78–1.05 → aim + T."
	return "Release the key over the gold pad. Step back so the docking path is clear." if depth<2 else "Stand around X36.4 / Y0 / W3, aim slightly down toward the pad at X39 and T releases. Arrow keys turn it once docked; U removes it."
