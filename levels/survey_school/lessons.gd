extends RefCounted

# Name, Pip's instruction, and one optional hint.
const TASKS := [
	["Find Pip’s marker",
	"Follow my light. Look with the mouse and move with WASD.",
	"The turquoise light is straight ahead. Click the room to take control."],
	["Find the doorway",
	"Press F. The W ruler shows where the doorway is. Press F to return, then use 2 to follow the stripe and 1 to see the doorway.",
	"Switching views leaves you in place. In YZW, move along the stripe until W is near 3. Go back to XYZ and walk through."],
	["Resize the tesseract",
	"Grab with G. Aim at the sizing board and step closer until the frame turns green. Press G again to keep that size.",
	"The sizing board is just left of the slot. Walk toward the board with the block under your crosshair."],
	["Carry to the receiver",
	"Grab with T to keep that size. Carry it through the slot. At the painted landing press 2, then release it in the lit cradle.",
	"Face down the marked lane as you press 2. Keep the copper block ahead of you along W and let go with T over the cradle."],
	["Turn and open the exit",
	"Turn with the arrow keys and watch the dial. Each corner moves in X and W while keeping its Y and Z. The tesseract stays the same size, but a corner can reach farther along W as it turns.",
	"Hold Right until the outline reaches the orange dot. The dot turns green when the contact opens the exit."]
]
