# SCP Multiplayer

A Godot 4 project targeting Android and Windows from one shared codebase.

## Current milestone

- Initial Godot project configuration.
- Main menu with navigation to room selection.
- Room selection UI with public, join-by-code and create-room controls (local prototype only).
- Generated six-character local room code saved to `user://last_room.cfg`.
- First 3D test facility blockout with a first-person keyboard/mouse controller.
- Expanded modular facility greybox with D block, laboratory, security room, SWAT room and central corridors.
- Facility room signs and collision-enabled floor/wall geometry.
- Data-driven local player classes: D-class, scientist, security, SWAT, rebel and two leader roles.
- Class selector in the room browser for the four standard starting roles.
- Local player profile persistence and class-specific spawn points for D-block, laboratory, security and SWAT.
- Class-specific starting access, health and inventory items.
- Picking up a weapon as D-class changes the player into a rebel in the local prototype.
- Local NPC population spawns D-class, scientists, security and SWAT in their respective room zones.
- NPCs have simple collision-aware wandering patrols and role-colored placeholder models.
- D-block cell doors lock from 00:00 until 06:00; during the night routine, D-class players are automatically guided back toward the nearest cell while a security NPC follows as an escort.
- Android touch controls: directional movement, swipe camera look, jump and interaction buttons.
- Room browser's local test button launches the expanded facility map.
- Local test launch from the room selection screen.
- Local shop scene with a persistent per-save-slot coin wallet.
- Earn 10 coins for every full minute spent in an active local game.
- Shop purchases for Head of Foundation (10,000 coins) and Head of Rebels (5,000 coins), with ownership saved per slot.
- Purchased leader classes become selectable in the room browser.
- Live coin balance shown in the first-person HUD.
- Cosmetic uniform palettes: blue, forest and gold trim; ownership and equipped style persist per save slot.
- Purchasable character accessories: radio pack (350), visor (500), Foundation badge (750); ownership and equipped accessory persist per save slot.
- Procedural character appearance displays the equipped accessory when the facility scene loads.
- First local SCP encounters: SCP-096 tracks how long the player looks at its head and activates after 10 seconds; SCP-173 stays still while directly observed and moves when the player looks away.
- A dedicated containment wing is connected to the SWAT-side passage; the two encounters use line-of-sight obstruction checks and a non-graphic return-to-lab respawn.
- Shop can equip owned cosmetic styles or purchase new ones; the selected style is applied to the player model when the facility loads.
- Three independent save slots with rename and delete controls; deleting a slot also clears its local wallet and purchased-class unlocks.
- Player inventory dictionary, access level, health, position, coins and class unlocks are included in local save data.

## Open in Godot

1. Install Godot 4.3 or a compatible Godot 4 release.
2. Clone or download this repository.
3. In Godot Project Manager, choose **Import** and select this folder's `project.godot`.
4. Run the project.

## Planned milestones

1. Room selection and local test-room flow.
2. Facility blockout and first-person controller.
3. Player classes, inventory and access cards.
4. NPC behaviours and SCP encounters.
5. More shop items, character customization and progression.
6. Android/Windows export configuration.
7. Firebase authentication and online multiplayer (last).

Online services are intentionally postponed until the local game systems are implemented.
