# Level 1 with Pip

Build one tutorial room under `levels/`. The goal is to bring a copper tesseract to the receiver and open the exit. Aim for four minutes of active play and give the player unlimited time to read Pip's cards.

## The room

Pip lights a marker at the entrance. Ahead, a divider looks solid in the starting XYZ slice. Its doorway sits farther along W. A turquoise stripe gives the player a route once they switch to YZW. On the other side is a tesseract and a sizing board beside a low delivery slot. The slot opens into a landing with a painted switch marker at the receiver's X coordinate. From that marker, the receiver is a short walk along W in YZW.

The receiver has one visible contact and an X–W wheel. Docking the tesseract puts it beside the contact. At its delivery size, the flat face falls short and a corner can reach the contact as the player turns the wheel. The contact lights and the exit opens at the first valid angle. The player can see the receiver, contact, and exit together.

| Beat | Player action and completion | Pip's card |
| --- | --- | --- |
| 1. Move and look · 20 seconds | Reach Pip's marker using mouse look and WASD. | “Follow my light. Look with the mouse and move with WASD.” |
| 2. Inspect and change axes · 50 seconds | Press **F** to inspect the divider. Compare the player's W marker with the doorway's W band. Return to first person, press **2** for YZW, follow the stripe to the band, then press **1** and walk through the doorway in XYZ. | “Press F. The W ruler shows where the doorway is. Press F to return, then use 2 to follow the stripe and 1 to see the doorway.” |
| 3. Resize · 55 seconds | Aim at the tesseract and grab with **G**. Aim at the sizing board and approach until its frame shows a fit. Release with **G** to commit that size. | “Grab with G. Aim at the board and step closer until the tesseract fits the frame. Press G again to keep that size.” |
| 4. Carry and dock · 60 seconds | Grab with **T**, carry the tesseract through the slot, and switch to YZW on the open landing while still holding it. Follow the lit receiver marker and release with **T**. | “Grab with T to carry it at this size. Take it through the slot, press 2 at the landing, and release it in the lit cradle.” |
| 5. Rotate and exit · 35 seconds | Turn the docked tesseract with **←/→**. Pip points out how the corner gains reach along W as it turns. The lamp lights on contact and the player walks through the exit. | “Turn with the arrow keys and watch the dial. Each corner moves in X and W while keeping its Y and Z. The tesseract stays the same size, but a corner can reach farther along W as it turns.” |

Allow about 20 seconds of slack for looking around and recovering from a missed attempt. The fourth beat demonstrates that a fixed-size grip can survive an axis change. The fifth demonstrates that X–W rotation changes a solid's reach while the player's position, visible axes, and the tesseract's size stay fixed.

## Third-person inspection

**F** opens an orbitable view of the current three-dimensional slice. Color-coded axis arrows on the player show the three visible directions. A compact ruler beside the view shows the fourth axis, labeled with its name and its actual coordinate values. For example, in **XYZ**, the arrows show **X, Y, Z** and the ruler shows **W**. In **YZW**, the arrows show **Y, Z, W** and the ruler shows **X**. Use the same axis colors and X, Y, Z, W order in both cameras' coordinate readouts.

At the divider, the ruler shows **You** at the player's current W and a **Doorway** band where the entire player can fit. That makes the doorway discoverable while it is outside the current slice. Once the player switches to YZW, W becomes a direction in the room, and the floor stripe leads along it to the same band. Returning to XYZ shows the doorway in place. Orbiting and zooming leave the player's position and active slice unchanged.

Use the ruler for the nearby puzzle landmark only. At the cradle, show a small X–W outline of the mounted tesseract and the contact so players can see the corner approach even when the probe lies outside the current slice. Draw the outline and light the contact from the same geometry that opens the exit.

## Pip and recovery

- Show one short card per beat. Keep it visible until the player chooses **Continue** or presses **Enter** after completing the action. **Back** rereads previous cards without undoing progress.
- **Ask Pip** gives one practical hint per beat. Light the slot rim when it catches the tesseract. If docking needs another attempt, let the player recover it from the landing.
- Keep **Resume**, **Retry**, **Controls**, and **Exit Tutorial** in the pause menu. **Exit Tutorial** saves progress and returns to the lab. The controls include **Q/E** for vertical movement and the inspection camera controls. The exit offers **Continue to The Missing Span**.

## Implementation and verification

Replace the long station sequence in the current tutorial entry scene. Reuse Pip's reader, the existing slice views and coordinate display, both tesseract grips, and the X–W wheel. Build the inspection ruler from the real 4D bounds of the puzzle landmark and the player. Size the board, slot, cradle, and contact together so every size accepted by the fit indicator can traverse the slot and reach the contact at some wheel angle. Give the landing enough swept clearance for a held axis transfer from the marked position.

Verify the route with ordinary keyboard, mouse and collision input. Check that an oversized tesseract stops at the slot, that T preserves its size across the switch, and that the shutter opens only on actual contact after docking. Verify the inspection ruler against both views and confirm that changing view alone preserves all four player coordinates. During playtesting, aim for roughly four minutes of active play. Ask new players to point out where the doorway is along W, when they would use each grip, and why turning the tesseract touched the contact.
