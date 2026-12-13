# MutCMenu

CMenu is an on-screen menu for drill leaders and admins. It lets you run a drill without memorising console commands: you open the menu, press a number, and things happen. It can also place vehicles, walls, spawn points and even whole objectives, give weapons, move players around, and call in fire support. It also adds to the overhead map: a better view for spectators, players past 32 on a team, and drawing on the map for everyone.

## Contents

1. Getting started
2. Who can do what
3. The menus
4. Fire support
5. Building things (the Builder menu)
6. The overhead map
7. Other features
8. Typing commands instead of using the menu
9. Settings
10. Works with other mods

---

## 1. Getting started

1. Open the game console (the `~` key).
2. Bind a key to the menu: `setbind F1 mutate cmenu` (use any key you like instead of F1).
3. Press that key in game to open the menu.
4. Press the **number keys** (top row or number pad) to pick an entry. **1 to 8** pick an entry, **9** goes to the next page and **0** goes back.
5. Prefer the mouse? Choose **Toggle Mouse Click Mode** in **CMenu Settings**. A message tells you how it works. While a menu is open, a pointer appears and the mouse moves it instead of turning your view; the line under it lights up, and a left click picks it. Commands that need options (a grid, a team, a number) open a small form with a box for each option; leave a box blank to use the default. Hold **Alt** to look around with the mouse again (and, when you are placing something with the Builder, click to place it).

Some entries need a value from you (a player name, a grid square, a time). When you pick one, the menu closes and the console opens with the command already typed and short instructions above it. The instructions name the option to type (for example `--grid E 5 kp 5`), and where the option is already typed for you, you only add the value. The older short form (for example just `E 5 kp 5`) still works and is mentioned too. Press Enter when done. A mistyped fire support command tells you what was wrong and puts the command back so you can fix it.

Long help text (for example `mutate firesupporthelp`) opens in the large console so it does not flood the chat. This works on a server too: long help is sent to you in pieces and shown in one go. Short messages arrive as private chat messages that only you see.

## 2. Who can do what

- **Server admins** (logged in to the server's WebAdmin or admin list) can use everything.
- **Scrim admins** can use everything too. A scrim admin is a name on the Realism Match admin list who has logged in with `mutate scrimadminlogin`, or someone an admin has given **temporary** admin powers. Scrim admin belongs to the player who logged in, not to their name: it stays through a name change, nobody else gets it by taking the same name, and it ends when the player leaves the server.
- **Spectators** can use the Builder too, even without a character: they aim with the camera and place things where it points.
- **Everyone else** sees a smaller menu: General Commands, the Builder, the Weapon menu (for themselves only), CMenu Settings and, if the server allows it, Fire Support.

Anything marked "admin only" below is hidden or refused for everyone else.

## 3. The menus

### Main menu
The starting point. It lists General Commands, Builder, Weapons, CMenu Settings and, for admins, the Realism Match, Paradrop and Manage Players menus. Fire Support appears for admins, and for players when the server allows it.

### General Commands (everyone)
| Entry | What it does |
| :--- | :--- |
| Respawn | Puts you back in the game after you die |
| Kill Self | Kills your character |
| Drop At Objective / Drop At Grid | Moves you to an objective or a map grid square |
| Change Name | Changes the name shown for you (the server remembers the original) |
| Safety On / Safety Off | Turns your own weapon safety on or off |
| Check AITs | Shows how many of the special AIT roles each team is using |
| Switch Team | Moves you to the other team |
| Set Team Ready / Not Ready | Tells the match system your team is ready |
| Admin Toggle Fly | (Admins) fly around freely |
| Admin Stop Players Drawing On The Map / Admin Let Players Draw On The Map | (Admins) turns map drawing off or back on for players (see section 6) |
| Admin Clear Every Map Drawing | (Admins) clears every drawing on the map for everyone. It asks first: pick it again within 5 seconds to clear |

### Manage Players (admin only)
Pick a player, then choose what to do to them:

| Entry | What it does |
| :--- | :--- |
| Drop At Objective / Drop At Grid | Moves that player to an objective or grid square |
| Teleport To Me | Brings that player to where you are |
| Change Name / Find Original Name | Renames them, or looks up the name they had before |
| Switch Team | Moves them to the other team |
| Change Unit Patch / Change Rank Patch | Changes the unit and rank patch on their helmet (for example `DP2S4`, `cpl`) |
| Safety On / Safety Off | Forces their weapon safety |
| Respawn / Kill | Respawns them or kills them |
| Give / Revoke Temporary Scrimmage Admin Powers | Lets someone use the admin menus until you take it back |

### Weapon menu
| Entry | What it does |
| :--- | :--- |
| Give Weapon (Self) | Gives you a weapon. Type a short name such as `BHP` or `L1A1`, or a full weapon path |
| Give Weapon North / South / All | (Admin) gives a weapon to the whole North team, South team or everyone |
| Clear Weapons (Self) | Removes your weapons |
| Clear Weapons North / South / All | (Admin) removes weapons from a team or everyone |
| Copy Held Weapon To Clipboard | Remembers the weapon you are holding so you can give it or turn it into a pickup |

### CMenu Settings (everyone)
Changes how the menu looks for you: text colour, background colour, border colour, whether the background shows, and whether the menu **stays open** after you pick something. Out of the box the menu stays open, the background shows, the text is orange, the background dark grey and the border green; your own choices are saved in your `MutCMenu_Client.ini`. In every menu the line numbers sit in their own column, so all the lines start in the same place. **Toggle Mouse Click Mode** is here too (see section 7); turning it on sends you a message saying how to use it: point and click lines, fill in forms, and hold Alt to look around or use the map without picking menu lines. **Set Drop Flag Key** picks the key that drops (or plants) a Capture the Flag flag you carry: pick it, then press the key you want (Escape keeps the old one). It is **X** until you set another, and is saved on your computer.

**Toggle RS2 Style** gives the menus the game's own look, using the game's HUD art: the menu sits in the game's steel frame, each line is on a soft dark bar like the game's own lists, the title is in capitals with a line under it (and a little room before the first line), and all text has a drop shadow. The line under the mouse pointer lights up in the menu's text colour, and a click anywhere on its bar picks it. The forms and the map drawing toolbar change too: the box you are typing in and the selected tool light up, Run is green and Cancel red. Your text colour is used for the title, the line numbers and the highlight; the steel frame takes the place of the border colour. Pick it again to go back to the plain look. Your choice is remembered. *How it looks can only be checked in game.*

| Setting (in your client ini) | What it does |
|---|---|
| `bStyledUI` | On: RS2 style (what **Toggle RS2 Style** switches). Off or missing: the plain look |

### Realism Match menu (admin only)
Controls the match system from the menu. It splits into:

| Submenu | What is in it |
| :--- | :--- |
| Match Control | Enable or disable match mode, go live, countdown to live, cancel the countdown, reset live, restart the round, end the round, respawn all dead players |
| Round Settings | Round timer, **respawn deployment time**, friendly fire, automatic respawns, reinforcement tickets for each team. (The round length is not here: it is the `RoundDuration` mutator setting in WebAdmin, and `mutate setroundduration` still works for admins.) |
| Objectives | Open or close an objective, open one **at random**, set who owns an objective (or all), set minimum capture time, **Objective Boundaries** (see **Objective boundaries** in section 6) |
| Teams and Weapons | Swap the teams, swap just one team, weapons hold (safeties on) and weapons free (safeties off) |
| Scrimmage Admin Help | Shows the list of admin commands |

### Paradrop menu (admin only)
Moves players instantly to an objective or a grid square: everyone, only the North team, or only the South team. The menu uses the Paradrops mutator.

## 4. Fire support

Fire support lets an admin (or any player, if the server allows it) call in artillery, mortars, rockets, napalm and more on any spot, without the commander's normal limits.

**Types you can call**

| Type | What you get |
| :--- | :--- |
| Mortar Barrage | Mortar shells |
| Artillery Barrage | Heavy artillery shells |
| Airburst Artillery | Shells that burst in the air |
| Rocket Barrage | Rockets |
| White Phosphorus Barrage | WP mortar shells |
| Mixed Barrage | Like the NLF's barrage: each shell is picked at random from artillery, rockets, mortars and white phosphorus |
| Napalm Strike | A napalm bombing run |
| Canberra Bombing Run | A bomber run (one or two planes) |
| AC-47 Gunship | A gunship circling the target |
| Cancel Fire Support (My Team) | Stops your team's fire support (see below) |
| Cancel All Fire Support | (Admin) stops every team's fire support |

**Choosing the target:** a map grid square such as `E 5 kp 5` (or `E5`), the spot you are **looking at** (`--look`), or a **mark**. With `--mark` a squad leader's call uses their own squad's mark and the commander's call uses the mark they selected on their map. `--mark SL3` (or `--SL 3`) picks squad 3's mark and `--mark CMD` picks the commander's. Squad leaders can only pick their own squad; admins and the commander can pick any.

**Options** (everyone who can call fire support can use all of these, except `--persist`):

| Option | Short | What it does |
| :--- | :--- | :--- |
| `--salvos` | `-s` | How many salvos a barrage fires (1-20). For napalm, Canberra and gunship runs, how many times the run is repeated (1-10) |
| `--shells` | `-n` | Shells per salvo (1-100). Barrages only |
| `--spread` | `-r` | How far the shells scatter, in meters (0-200). Barrages only |
| `--interval` | `-i` | The time between strikes **after the first**: seconds between salvos for a barrage (1-120), or seconds between repeated runs for aircraft (1-300, 30 if left out) |
| `--delay` | `-d` | Waits 10-300 seconds before the first strike |
| `--direction` | `-b` | Napalm and Canberra only: the way the aircraft flies, as a compass point (`N`, `SW`, `ESE`...) or a bearing from 0 to 360 |
| `--suppress` | `-q` | Skips the server-wide announcement for this call. You still get a private confirmation |
| `--look` | `-k` | Targets the spot you are looking at, instead of a grid or mark: the first bit of ground or building your view line hits (players and vehicles in the way don't count). This is how a spectator marks a target. Your own game works out the spot and sends it, so a spectator watching someone gets the strike where they look |
| `--team` | | Which side the call is for: `--team north` or `--team south`. Spectators have no side, so they must give one. Admins can use it to call for the other team. Everyone else's call is for their own team |
| `--persist` | `-p` | **Admins only.** Saves the settings you used as the new default for that barrage type |

Examples:
- `mutate firesupport --type mortar --grid E 5 kp 5`
- `mutate firesupport --type mixed --grid D 4 --salvos 4 --interval 8`
- `mutate firesupport --type napalm --grid E 5 --direction SW --salvos 3 --interval 45`

**Cancelling fire support**
- `mutate cancelfiresupport` stops your team's fire support: barrages (and the shells already in the air), aircraft in flight, and strikes still waiting for their delay or their turn. Anyone who can call fire support can do this for their own team. The Fire Support menu has **Cancel Fire Support (My Team)**.
- `mutate cancelfiresupport --all` (short `-a`) stops **every team's** fire support. Admins only. The menu has **Cancel All Fire Support** for admins.
- It only stops fire support started with this command. A commander's own strike from the game is left alone, and the commander's ability timers are not changed.
- The cancel is announced to everyone (unless the server is set to silent), and tells you if there was nothing to cancel.

**Spectators and map**
- **Spectators can call fire support:** when the server allows players to (`bFSPlayersCanCall`) or for admins. A spectator picks the side with `--team` and the target with `--grid` or `--look`, for example `mutate firesupport --type mortar --look --team north`. Their strikes have no owner, so nobody gets kill credit.
- **It shows on the map like the commander's:** the target, the salvos left, the heading and the aircraft appear on the overhead map of the team the strike is for, or of **both teams** when a spectator called it. It disappears when the strike is over or cancelled. A commander's own strike is never overwritten.
- **Always available:** fire support works at any time, including between rounds and in the briefing. (The game's own artillery is thrown away when no round is active; CMenu uses its own version that is not.)

**Rules**
- Players can only call fire support if the server turns it on (`bFSPlayersCanCall`). When they can, they can use every option above except `--persist`.
- Player calls have a cooldown per team (`FSPlayerCooldown`). Admins ignore the cooldown.
- Players cannot target "no artillery" zones (there are none while Realism Match mode is on). Admin strikes can, including the area outside the combat area. Admin aircraft are not removed for flying outside the map.
- Strikes follow the server's friendly fire, like any weapon: they hurt the caller's team when friendly fire is on (for example after Realism Match goes LIVE) and not when it is off (for example in the briefing). The caller is always hurt by their own strike. A server can make strikes never hurt the caller's team with `bFSNoFriendlyFire`.
- Calls are announced to the whole server unless the server is set to silent (`bFSSilent`) or the caller uses `--suppress`.
- Warnings (wrong grid, cooldown, no permission) come back to the caller as private messages.

## 5. Building things (the Builder menu)

Open **Builder Menu** from the main menu. You aim at the spot you want, and confirm to place the item.

| Builder section | What you can do |
| :--- | :--- |
| Vehicles | Place vehicles: Cobra, Loach, Huey, Bushranger, plus lists for WW2, Winter War and GOM (Gameplay Overhaul Mutator) vehicles and the GreenMen (GM) helicopters when those mods are loaded, plus the 29th's own helicopters the flyable O-1 Bird Dog plane, the drivable Plymouth sedan, and the M102 howitzer (from MutExtras; see its README). MutExtras' vehicles still in development (the M48A3 and T-54 tanks, the M113A1 ACAV, the M35A2 truck and the Land Rover) are left out of the list until they are finished; **Custom** still places them by class name, for example `MutExtras.ACVehicle_M48_Tank`. The WW2 list is every vehicle WW2 has that can be placed: Crusader Mk III, Ha-Go, LVT, M13, Panzer III, Panzer IV F, SdKfz 251 halftrack, Semovente, Sherman II and III, Stuart, StuG III G, T-34, T-70, and the Universal Carrier with and without its Bren. (Its Churchill can't be placed, and the Kubelwagen, SdKfz 222, Valentine and Willys entries are gone: WW2 doesn't have them.) **Custom** types `mutate cmenu --menu CMenuBVehicles --item ` for you to add any vehicle path. **Delete Vehicle** removes the one you aim at. A placed vehicle is set down just above the ground, so it doesn't drop and bounce or roll over, and it settles at once instead of hanging in the air. A mod's vehicle whose model isn't on the server is refused with a message instead of appearing invisible |
| Structures | Copy buildings or whole areas you are aiming at and paste them somewhere else. Select several meshes, copy the selection, remove the last one, or clear the selection. See **Copying and pasting structures** below |
| Static Meshes | The pieces to build with, in lists: **Sandbags**, **Barbed Wire**, **Bunkers**, **Wood Walls**, **Log Walls** and **Other** (see **The piece catalogue** below). Pick a list, then a piece; **0** goes back to the lists. Also copy, paste and delete single objects. Admins also get **Toggle Collision (Builder Pieces)**, which turns a placed piece's collision off and on again for every player, and **Delete Any Placed Object** |
| Pickups | Turn a weapon into a pickup on the ground: **Custom** (types `--item ` for you to add the weapon path) or **Copy Held Weapon** (the one in your hands) |
| Actors | In this order: **Mark Corner**, **Mark Floor** and **Mark Roof** (how high an objective reaches, see section 6), then **Spawn Obj** to build a brand new capture objective of your own from the corners or **Make Boundary** to make them a boundary (see section 6), with **Clear Corners**, **Delete Obj** and **Clear Objs** to take them away again; **Obj Boundaries**, which turns objective boundaries on or off (section 6); an M2 turret, a DShK turret and an ammo resupply point; **Clear All**, which removes everything you placed, flags included; and last the team spawn points (North and South) and their delete entries |
| CTF Flags | Capture the Flag flags, for everyone: a flag for each team (for example "CTF Flag: PAVN (North)"), a **Neutral** flag, the switches for the next flags' options, and **CTF Flag: Command Line**, with **Reset Flags** and **Remove Flags** for admins (see **Capture the Flag flags** below) |

**Placing keys** (while a preview is showing; click to place it, or Alt-click in mouse click mode)

| Key | What it does |
| :--- | :--- |
| Up / Down arrows | Raise or lower the item |
| **Shift** + Up / Down | Move it forward or back |
| Left / Right arrows | Slide it sideways (always to your right or left, level, whichever way you face) |
| C, X, Z | Turn, tilt and roll it. **Tab** reverses the direction of all three |
| Mouse wheel | Make it bigger or smaller (not vehicles or actors) |
| Keypad + and - | Meshes and structures: the piece's **health** (how much damage it takes before it is destroyed), in steps of 100 up to 5000. It starts at "can't be destroyed", unless the catalogue gives the piece its own health, and never goes below that. Pickups: how long before a taken weapon comes back |
| **Page Up / Page Down** | Make each key press move and turn it by more or less. The steps are 1, 5, 10, 20 (where it starts), 50 and 100 units for moving and raising, and 1, 2.8, 5.6, 11.25 (where it starts), 22.5 and 45 degrees for turning. It is kept for the next item |
| **G** | Grid: the item snaps to a grid on the ground. Each press goes to the next size: 25 units (half a meter), 50 (1 m), 100 (2 m), then off |
| **K** | Angle snap: the item faces in whole steps of 15, 45 or 90 degrees, then off. While it is on, **C** turns it by one step |
| **L** | Lock facing: the item keeps facing the way it does now, wherever you look. Press again to let it follow your view |
| **P** | Place next (single meshes): the preview goes right beside the last piece you placed, at its far end, facing the same way and as high above the ground. Click to place it, and the preview moves on to the next spot, so a wall goes up piece by piece. **Shift + P** puts it at the near end instead. Press P again to stop |

**While placing**, a small panel under the menu lists these keys and how they are set (grid, angle snap, lock facing, place next, step, size, health). It shows what the last key did for a few seconds, instead of a chat line for every key press.

**Green or red preview:** the preview is green when the item can go there, and red when it can't, with the reason on the panel in red. A click on a red preview places nothing. It is red when you aim at the sky (except with place next), and for meshes when a soldier stands where it would go.

**Nothing is placed on a soldier.** A mesh that would trap a living soldier or a vehicle is refused by the server, with a message, for everyone (admins too). A wall built right up against someone is fine.

**Rules for matches.** The **Builder** tab of the settings page sets how the Builder works in a match. Left alone, everyone builds anything, anywhere. The server checks every rule. The preview turns red and says why, and the hints panel shows the team's points and when building closes.

| Setting | What it does |
| :--- | :--- |
| Who can build (`BuilderMode`) | **Everyone** (the default). **Players only in the match briefing**: players build while a Realism Match is in its briefing, and building closes when the match goes LIVE (admins can build any time; with no match on, players can't build). **Admins only**. **Nobody**: the Builder places nothing, not even for admins (they can still remove and clear) |
| Pieces only (`bBuilderPiecesOnly`) | Players place only pieces from the Static Meshes lists (and structures made of them). No vehicles, pickups, turrets, resupply points, spawns or other meshes. Each piece gets the health its list gives it, and the keypad can't change that |
| Team budgets (`bBuilderBudgets`, `BuilderTeamPoints`) | Each piece costs build points (shown next to it on the lists), and a team's standing pieces can cost up to `BuilderTeamPoints` together (100 when 0). Removing a piece with the Builder gives its points back, and so does a destroyed piece once its wreck is gone (20 seconds). Admins build for free. A mesh that isn't on the lists costs 5 |
| Build zones (`bBuilderZones`) | Players build only inside a build zone drawn for their team, or for everyone. Admins draw them with the map's **Restrict** tool switched to **Draws: build zones** (see section 6) |

With team budgets or build zones on, a player who isn't on a team can't build. With any of these on, players can only remove their own team's pieces. Admins can remove anything.

**Layouts.** An admin can save every Builder piece on the map as a named layout, and build it again later: for the next match on that map, or after a round. In the **Structures** menu (admins) use **Save Layout**, **Load Layout**, **List Layouts** and **Delete Layout**, or type the commands below. A layout belongs to the map it was saved on. Loading one replaces the Builder pieces on the map with the layout's pieces: where they were, turned and sized the same, with the health they were placed with and the team that built them. A piece that would land on a soldier is left out, and you are told how many. Everyone is told when a layout is loaded. Layouts are kept on the server in `ROMutCMenu_Layouts.ini`.

With **Build the loaded layout again at every round start** (`bRebuildLayoutEachRound`, off by default) on, every new round starts with the loaded layout, every piece whole, and anything else built during the last round is gone. With it off, pieces stay as they are between rounds (a destroyed piece stays gone).

| Command | What it does |
| :--- | :--- |
| `mutate savelayout --name Alpha` | Saves the Builder pieces on this map as "Alpha" (replacing a layout of that name). `-n` or just the name works too |
| `mutate loadlayout --name Alpha` | Replaces the Builder pieces on the map with "Alpha" |
| `mutate layouts` | Lists this map's layouts, with how many pieces each has, and the one loaded |
| `mutate deletelayout --name Alpha` | Deletes the layout (the pieces on the map stay) |

**The Bird Dog plane.** MutExtras' flyable O-1 Bird Dog can be placed from the Vehicles list, or with a command. The Builder's rules decide who may place it, as for any vehicle. It needs MutExtras on the server.

| Command | What it does |
| :--- | :--- |
| `mutate spawnplane` | Places a Bird Dog on the ground where you look, facing the way you look |
| `mutate spawnplane --fly` (`-f`) | Puts you in a Bird Dog as its pilot, already flying level at cruise speed 300 m above you. For maps with nowhere to take off. You need to be alive and on foot |

**What players and admins may do:**
- Only admins can clear all meshes, vehicles, pickups or actors, and change collision.
- Players can delete pieces placed with the Builder, and vehicles placed with the Builder while nobody is in them. Admins can delete any placed object.
- Nobody can delete a soldier or a part of the map.
- A mesh or vehicle that doesn't exist is refused with a message.

**Every player sees the same pieces,** including meshes from a map package or another map's set.

**Copying and pasting structures:**
- **Copy Area** takes every mesh within 5 meters of where you aim. The mouse wheel makes that bigger or smaller, and you are told how many meshes it copied and how far it reached.
- **Copy Selection** takes the meshes you selected. Selected meshes show in the green placeable look.
- **Pasting:** the first mesh goes where you aim, and the structure faces the way you look. **C** turns it and the mouse wheel makes the whole structure bigger or smaller. The preview is green, so you can tell it from the real thing.
- Every piece comes back where it was, turned the same way (also when tilted or rolled) and the same size on each axis.
- Meshes this game doesn't have are left out, and you are told how many.

**Clear All Meshes takes only Builder mesh pieces.** Resupply points, team spawns and the corner poles of custom objectives stay.

**The piece catalogue.** The Static Meshes menu offers these pieces, all from the base game, so every player has them:

| List | Pieces |
| :--- | :--- |
| Sandbags | Sandbag Wall, Sandbag Wall (Rough), Sandbag Wall Low, Corner Left, Corner Right, Curve, Wall Wide, Wall Wide and Long, Pyramid Low, Pile |
| Barbed Wire | Wire Fence, Wire Fence Long, Wire Fence with Posts, Wire Coil, Wire Coil Tall, Wire Post |
| Bunkers | Sandbag Bunker Wall Long and Short, Metal Matting, Bunker Roof, Bunker Post, Wood Walkway |
| Wood Walls | Wood Wall, Long, Half Height, Half Width, with Window, with Door |
| Log Walls | Log Wall, Log Wall Long, Log Stack, Log Stack Long, Single Log |
| Other | F4 Phantom |

The server loads all of them when the map starts, so placing one doesn't make the server stall in the middle of a match. A server can use its own list instead: add `BuilderCatalogue` lines under `[MutCMenu.MutCMenu]` in `MutCMenu_Server.ini`. With even one line, the built-in list is replaced (not added to), and every player gets the server's list when they join. Each line is one piece:

```
BuilderCatalogue=(Category="Sandbags",Label="Sandbag Wall",Mesh="ENV_VN_Sandbags.Mesh.S_ENV_Sandbags_112uu",Cost=2,Health=600)
```

| Part | What it means |
| :--- | :--- |
| `Category` | The list it is in on the menu. Lists appear in the order they first come up |
| `Label` | Its name on the list |
| `Mesh` | The mesh's full name (package, group and name). Use **Copy Mesh** on something in a map to get one. A mesh the game doesn't have is named in the server log |
| `Cost` | Build points it takes from the team, with team budgets on |
| `Health` | The health it starts with when picked (keypad + and - still change it, except for players with pieces only on). 0 or left out: it can't be destroyed |

Up to 120 pieces. The built-in list has a cost for each piece, and no health (pieces can't be destroyed unless the player gives them health).

**Placing:**
- The nudges move the piece right, forward and up from where you face.
- Aiming at the sky keeps the preview at the last spot you aimed at, shown red: aim at the ground or a wall to place it.
- Keypad - stops at zero health.
- The preview never lands on your own soldier or a teammate.

**Actors in the Builder**
- **The preview looks like what you place:** a flag shows its small pole and cloth where it will land, the resupply point shows all its crates, a turret shows that turret. Spawn points and corners are flagpoles in the game, so they preview as one.
- **Turrets start raised:** the DShK starts 60 units (about 1.2 m) up and the M2 20 units up, preview included, so their legs are not in the ground. The Up and Down arrow keys still move them from there. The next item starts back on the ground.
- **No scaling:** actors are always placed at their own size; the mouse wheel says "This cannot be scaled."
- **Resupply points:** every player sees them. Standing within about 5 meters of the crates resupplies players of both teams the way a map's own resupply area does: ammo, grenades and the like once a minute, a squad leader's equipment, and the game's resupply indicator shows. It also shows as a resupply area on everyone's map. It stops when it is blown up or removed. Explosives wait longer than elsewhere: rounds for grenade launchers (the M79, the MAS-49's rifle grenades) and rocket launchers (the RPG) fill up, then not again for a minute, and grenades come back once a minute. Rifle magazines keep coming while the grenades wait.
- **Spawn points on the deploy map:** a North or South spawn you place is listed with that team's spawns, so it shows on the deploy map with a number and a button, and players can pick it. With several of your spawns for a team, players spawn at the one they picked (or the first one placed). Removing it takes it off the deploy map.
- **Full detail:** everything the Builder places (meshes, structures, spawn poles, resupply crates, flags, the M2) draws at its best detail with sharp textures.

Admins also get "Clear All Vehicles / Meshes / Pickups / Actors" entries to wipe what has been placed. Custom objectives you create appear on the map with their borders drawn (see Custom objectives). Placed spawn points are used for the team that owns them, and show on that team's deploy map.

### Capture the Flag flags

Anyone can place real flags on a pole for capture the flag drills, from the Builder's **CTF Flags** menu or with `mutate spawnflag`. Only admins can reset or remove them. Players who are not admins can have up to 4 flags out at once and wait 5 seconds between flags (the settings `CTFMaxFlagsPerPlayer` and `CTFPlaceCooldown` change this). Admins have no limit.

- **Picking it up:** any player of either team picks a flag up by walking onto it. They carry it on their back, and everyone else sees it there, including a dead player or spectator watching them in third person. It is only hidden when you look through the carrier's own eyes (the carrier, or someone spectating them in first person), so it does not block the view. One flag per player.
- **Carrier banner and drop key:** while you carry a flag, a gold banner at the top of your screen says "You are carrying the DAK flag" and which key drops it. The banner is a modest size and scales with your screen resolution. Press **X** to drop it at once. The key does nothing else while you carry no flag. To use another key, pick **Set Drop Flag Key** in **CMenu Settings** and press the key you want.
- **Dropping it:** the carrier drops it on purpose with the drop key above or with `mutate dropflag` (you can also bind that to a key, for example `setbind G mutate dropflag`). It is thrown a short way forward. Whoever dropped it has to wait 3 seconds before they can pick it up again.
- **In a vehicle:** the carrier keeps the flag when they get into a vehicle. Where they can be seen in their seat (a helicopter's doors, for example) it stays on their back; where they can't (inside a tank or an APC) it stands on the vehicle's roof above them, so everyone can see who has it. The drop key and `mutate dropflag` work from the vehicle too; the flag falls from where it rode. A flag is only picked up on foot: driving over one does not take it.
- **It drops by itself** where the carrier dies (teamkills too, and in a vehicle) or leaves the server.
- **Flag item in your inventory:** when you pick up a flag placed with **Flag Item In Inventory** on, you also get a **CTF Flag** item in your equipment. Select it like an ammo crate or a trap: a preview of the flag's pole shows where it will stand, white where it fits and red where it doesn't (the game's own rules for placing: fairly flat ground, room around it, not prone). Click to plant the flag there, standing; the item is then gone from your inventory. The item shows a flag in the inventory and weapon boxes (this picture comes with CMenu's content package; without it the box shows the ammo crate's). The banner tells you the item is there. The drop key still throws the flag as usual, and if the flag leaves you any other way (thrown, dropped when you die, sent home or removed) the item goes with it.
- **Given to a random player:** a tie breaker for a flag nobody has taken. A flag placed with **Give To Random Player** set is an ordinary flag that anyone can pick up. If nobody is carrying it once the match has been **LIVE** that long, it goes straight from wherever it lies to a random living player, of the team picked with **Given To** or of either team, who is told in chat. If someone is carrying it then, it stays with them. A flag placed after LIVE counts that long from when it was placed. This happens once; when the flag goes back to where it was placed (round restart or Reset Flags) the time starts again. An admin can also give the flags out at any time with **Give Flags Out Now** in the CTF Flags menu (to the team picked with **Given To**) or `mutate giveflag`: every flag lying on the ground goes at once to a random living player who isn't carrying one.
- **It never disappears.** A flag that falls out of the map goes back to where it was placed. Every flag also goes back there when the round restarts, or when an admin uses **Reset Flags** (`mutate resetflags`).
- **Whose flag it is:** every flag belongs to one faction, chosen when it is placed, and keeps it whoever carries it. Anyone can place either team's flag, whichever team they are on.
  - `mutate spawnflag` places your own team's flag.
  - `--team` places a team's flag: `north`/`south`, `axis`/`allies`, `finnish`/`soviet` or `0`/`1`. `--team neutral` places the neutral flag. A spectator has no team, so they must use `--team` or `--flag`.
  - `--flag` places exactly the flag you name, even if no team on the map has it (for example `mutate spawnflag --flag dak`). The names are in the table below.
- **A team's flag** comes from the map. On Vietnam maps it is the map's forces: US Army, USMC, Australian Army, ARVN, PAVN or NLF. On WW2 maps it is the faction most of the team's roles belong to, so a DAK map gives the DAK flag even though it uses Wehrmacht riflemen. On Winter War maps it is the Finnish Army and the Red Army.
- **The neutral flag** belongs to no team, for a flag in the middle that either team can take. It is plain white until someone picks it up, then shows the flag of the carrier's team, and keeps the last carrier's flag after it is dropped. It is white again when it goes back to where it was placed (round restart, Reset Flags, or falling out of the map). It stays "the Neutral flag" in chat. On the map it is white at home and takes the colour of the team whose flag it shows.
- **Team names follow the game:** North and South on Vietnam maps, Axis and Allies on WW2 maps, Finnish and Soviet on Winter War maps. The Builder's entries show the faction and the team, for example "CTF Flag: DAK (Axis)".
- **Command line entry:** the CTF Flags menu's **CTF Flag: Command Line** entry skips the preview. It types `mutate spawnflag ` in the console (or opens a form in mouse click mode) and lists every option below, with every flag name and examples, so you can add them and press Enter. The flag lands where you are looking when you press Enter. Use it for any flag the menu's entries can't make.
- **WW2 and Winter War flags on other maps:** placing a WW2 flag needs `bLoadWW2`, and a Winter War flag needs `bLoadWW`, unless the map is from that mod (then its content is already loaded). Vietnam flags never need a setting.
- **Chat:** placing, resets and removals are announced with the faction's name, for example "Smith placed the DAK flag". Pickups and drops are only announced for a flag placed with **Announce Pickups** on ("Smith picked up the DAK flag"). Turn `bCTFSilent` on (settings page) to stop every flag announcement.

**Each flag's options.** Every flag is placed with its own options. All of them are **off** unless you turn them on. In the CTF Flags menu they are switches: pick one to change it, and the menu stays open and shows the new setting. They go back to off whenever a new map loads, and apply to the next flags you place from the menu (not to flags already out). On the command line they are options of `mutate spawnflag`.

| Menu switch | Command option | What it does |
| :--- | :--- | :--- |
| Beam | `--beam` / `-b` | A beam stands above the flag so it can be found from a distance, carried or on the ground |
| Announce Pickups | `--announce` / `-a` | Tells the whole server when the flag is picked up or dropped |
| On Map For | `--map` / `-m` | Which team's players see the flag on their overhead map: nobody (`none`), the North (`north`), the South (`south`) or both teams (`both`). The map's own team names (`axis`, `allies`, `finnish`, `soviet`) and `0` / `1` work too. Spectators always see every flag on their map |
| Map Timer | `--timer` / `-d` | How long after the match goes **LIVE** before players first see the flag on their map. The menu steps through none, 30 seconds, 1, 2, 5 and 10 minutes; the command takes any number of seconds. With Realism Match's match mode on, LIVE is Realism Match's LIVE; otherwise it is the start of the round. It starts again each round. With no timer the flag shows straight away |
| On Map While Carried | `--carried` / `-c` | Players also see the flag on their map while someone carries it. Off: they only see it while it is on the ground |
| Give To Random Player | `--give` / `-g` | On: the flag, if nobody carries it, is given to a random player once the match has been **LIVE** for the Give Timer (or that long after it is placed, if that is later; see **Given to a random player** above). Off unless switched on. On the command line, `--give` takes the seconds |
| Give Timer | (the seconds of `--give`) | How long Give To Random Player waits. The menu steps through 10, 20 and 30 seconds, then every minute from 1 to 10 minutes; 1 minute unless changed. The command takes any number of seconds |
| Given To | `--giveto` / `-o` | Who it can be given to: `north`, `south` (or the map's own team names) or `anyone`. Anyone unless set |
| Flag Item In Inventory | `--place` / `-p` | Its carrier gets a CTF Flag item to plant it with, like a trap (see **Flag item in your inventory** above) |

For example: `mutate spawnflag --team neutral --beam --map both --timer 120` places a neutral flag with a beam that both teams see on their map two minutes after LIVE, only while it is on the ground. Beams are off unless asked for (`--nobeam` is still accepted).

| `--flag` name (other names that work) | Chat name | Flag |
| :--- | :--- | :--- |
| `usarmy` (`us`, `usa`) | US Army | US (50 stars) |
| `usmc` (`marines`) | USMC | US (50 stars) |
| `aus` (`australia`, `australian`) | Australian Army | Australian |
| `arvn` (`southvietnam`, `svn`) | ARVN | South Vietnamese |
| `pavn` (`nva`, `northvietnam`) | PAVN | North Vietnamese |
| `nlf` (`vc`, `vietcong`) | NLF | Viet Cong |
| `france` (`french`) | French Army | French |
| `redarmy` (`soviet`, `sov`, `ussr`) | Red Army | Soviet |
| `usarmy48` (`us48`, `ww2us`) | US Army | US (48 stars), WW2 |
| `usmc48` (`ww2usmc`) | USMC | US (48 stars), WW2 |
| `cw` (`commonwealth`, `british`, `britain`, `uk`) | Commonwealth | British, WW2 |
| `nra` (`chinese`, `china`) | NRA | US (48 stars), WW2: the game has no Chinese flag |
| `wehrmacht` (`wh`, `heer`, `german`, `germany`) | Wehrmacht | Iron Cross war flag, WW2 |
| `dak` (`afrikakorps`) | DAK | Iron Cross war flag, WW2 |
| `fallschirmjaeger` (`fallschirmjager`, `fj`, `fmj`) | Fallschirmjaeger | Swastika national flag, WW2 |
| `ss` | SS | Swastika national flag, WW2 |
| `italy` (`italian`, `ita`) | Italian Army | Italian, WW2 |
| `ija` (`japan`, `japanese`) | IJA | Japanese, WW2 |
| `snlf` | SNLF | Japanese, WW2 |
| `finland` (`finnish`, `fin`) | Finnish Army | Finnish, Winter War |
| `wwredarmy` (`wwsoviet`, `wwussr`) | Red Army | Soviet, Winter War |
| `neutral` (`white`, `none`) | Neutral | Plain white, no team's |

## 6. The overhead map

CMenu adds these to the overhead map. None of them replaces the game's screen (its HUD), so they work with WW2, Winter War and GOM (Gameplay Overhaul Mutator), which bring their own.

**What goes on top of what:** the map picture at the bottom, then the custom objective borders, then the game's objective areas and icons and the map drawings, then every player, vehicle, death and flag icon (CMenu's go in the same layer as the game's own player icons), then the name and measurement labels next to the cursor, and the cursor on top. So a player is never hidden under an objective or a drawing.

### Spectator view

Spectators normally only see players near them. With CMenu, spectators get:

- **Everyone on the overhead map:** a marker for every living player, using the game's own player and vehicle icons (tank, truck, each helicopter) in the team colour. Squad and team leaders get the leader icon.
- **Empty vehicles on the map:** vehicles nobody is in are shown too, with the game's icon for that kind of vehicle in its team's colour (grey if it has no team), a little faded so they stand apart from vehicles with a crew.
- **Deaths on the map:** someone who dies shows the game's death icon where they fell, in their team's colour, like the base game does for teammates. It stays for 2 seconds, then fades out over 3.
- **Capture the Flag flags on the map:** every flag is shown, whichever team could normally see it, as a small flag in the colour of the team whose flag it shows (white for the neutral flag at home), with no text beside it.
- **Triangles over players:** a small triangle in the team colour sitting just above the head of every player in view. When that player is hit, the triangle **strobes white** for about two and a half seconds, like in Arma. A player in a vehicle has their triangle and name over the vehicle.
- **Warning strobe for near misses:** when bullets fly close to a player (within about 3 meters, other than their own), their triangle **strobes amber** for as long as the shots keep coming, plus a moment after, so you can see who is under fire before anyone is hurt. When they are actually hit it strobes white instead, so amber means "shots nearby" and white means "damaged". It is part of the spectator view, so `bDisableEnhancedSpectator` turns it off. Only bullets count, not shells or grenades.
- **Death icon over the body:** someone who dies gets the game's death icon over their body instead of the triangle, in their team's colour, fading out after a few seconds.
- **Names when you look at someone:** the player nearest the middle of your screen shows their **name in their team colour** instead of the triangle. When that player is close (within about 40 meters), the **role icon they picked** is shown under the name in the team colour, like the base game does for friendlies. Within **15 meters** the name and role icon show **through walls and objects** too; further away, only for a player you can actually see. While you hold the show-every-name key (below), the player you look at always shows their role too, however far away they are.
- **Hold to see every name:** hold **Left Alt** to show the name and role icon of every player on your screen at once, through walls, at any distance. Let go and it goes back to the one you look at. **Hold Shift and press Left Alt** to leave every name on; do the same again to switch it off, like the tracers key. The one you look at keeps its bigger name and role icon, at any distance. The camera strip at the bottom names the key and says when every name is left on. Left Alt is prone for players, which a spectator doesn't use, and the game still gets the key as normal. To use another key, set `ShowNamesKey` under `[MutCMenu.CMMapInteraction]` in `MutCMenu_Client.ini` (for example `ShowNamesKey=G`).
- **Camera strip:** low in the middle of the screen, a strip shows your camera mode (first person, third person, third person with a free camera, free roam or map camera), who you are watching (with their vehicle, if they are in one), and the two players "previous" goes back to and the two "next" goes on to, in their team colours. Next and previous are worked out on the server the same way the game picks them. They are left out in free roam and the map cameras, where next and previous do not go to players.
- **The game's own name display is turned off** while you spectate, so the two do not double up, and put back when you stop spectating. Your saved setting is never changed.
- **Bullet and shell paths (tracers):** hold the tracers key to see the path of every bullet, rocket, tank shell, artillery shell, bomb and grenade, drawn in the world as a line in the colour of the team that fired it (white if it is not known), live as it happens. Artillery, mortars, rockets, bombs and napalm (the commander's and CMenu's fire support) are in the colour of the team that called them in, even when the caller was a spectator or an admin calling for the other team. The **AC-47 gunship's** fire shows too: while it fires, lines run from the plane into its target area (the game only shows those shots as an effect, so they are drawn from the plane to where it is shooting, one line for the burst). They point slightly (about half a degree) below where it aims, to match the angle of the plane's own tracers. A new stretch burns white for a moment, then fades: bullets after about 2 seconds, grenades after 4 and shells and rockets after 5. Bullets are thin, grenades a little thicker, shells and rockets thickest. When a projectile hits something, its line runs on to the spot it hit. In a very big firefight some bullets are left out so shells and grenades always get through. Tracers are **off until you ask for them**, so a firefight does not cover the screen in lines.
  - **Hold Right Control** to see them for as long as you hold it. **Hold Shift and press Right Control** to switch them on and leave them on; do the same again to switch them off. The camera strip says which key to use, and when they are on.
  - To use another key, set `TracersKey` under `[MutCMenu.CMMapInteraction]` in `MutCMenu_Client.ini` (for example `TracersKey=G`).
  - `mutate tracers on` and `mutate tracers off` do the same from the console.
  - **Shots up close are shown.** The game's rifles, SMGs and machine guns check the first 25 to 50 meters (it depends on the gun) instantly, and only fire a real bullet when nothing is that close. A shot that hits something close is never a bullet, so the server only learns where it hit. Its line runs from the gun straight to that spot. This works for every player, bots and the host included.
  - **Shots from other players' computers are shown too.** The server does not see their bullets fly, it only hears that they fired. So their paths are drawn from the gun to the first thing in the way, up to 400 meters. They do not bend for bullet drop or go through what they penetrate. A bot's bullet (or the host's) that hits something before the server looks again gets its line the same way.
  - **They do not wash the screen out:** lines thin out when there are a lot at once, never reach full strength and glow less white when new. A line that runs off the screen is cut at the edge. A line right next to the camera only fades a little, so the shots of the player you watch in first person still show.
  - **Light on the server:** the server only works out other players' shot paths for spectators who have tracers on, or where a shot could have passed close to someone (for the warning strobe), and at most 64 shots each twentieth of a second. The line follows where the gun pointed; the real shot's random spread is not known to the server.
  - Servers can turn them off for everyone with `bDisableSpectatorTracers`.
- **A clean map:** while the map is open, the names, triangles, tracers and the camera strip are hidden.
- **Joining a team from spectating:** everything the spectator view keeps (tracers, hit flashes, death icons, the tracer key) is dropped the moment you join a team, the server stops your tracers, and a map snapshot meant for spectators is never drawn as your teammates.
- **Your own camera at round end:** spectators keep their own camera through the end of a round, instead of the game's panning map view. This works even with the spectator view turned off.

Turn it off with `bDisableEnhancedSpectator`.

**In server demos:** while the server records a demo, the hidden camera the demo is recorded from gets the spectator view too, so it goes into the demo. Someone watching the demo with MutDemoRec's spectator camera gets the same view: every player on the map, the triangles, tracers and the rest. Only that one goes to the viewer, not the views of the players in the demo.

### Players past 32 on a team

The game's map has room for 32 players per team. With more on a team (MaxPlayersMutator), the 33rd and later never show on their teammates' maps. CMenu shows them with the game's own icons, in the squad colour for your own squad and the team colour for the rest. Squad leaders get the squad leader icon and their "SL" label, and a player who dies stays on the map as a dead marker for a few seconds, as the game does for everyone else.

### Custom objectives

Admins can build their own capture objectives in the Builder's **Actors** menu: stand at each corner of the area and pick **Mark Corner**, then pick **Spawn Obj** (you need at least three corners). Spawn Obj asks for the objective's **name**, its **capture time** in seconds and **who holds it at the start** (North, South or nobody). In mouse click mode this is a form with a box for each; otherwise the command is typed in the console for you. Leave a box blank for its default: "Custom Objective" and its letter, 30 seconds, and nobody. The objective stands at the height of the corner poles. Only admins can mark corners. The same corners can be made a boundary instead, with **Make Boundary** (see **Boundaries from marked corners** below). Each **Mark Corner** stands a flagpole on the spot for everyone to see, and you are told which corner it was ("Corner 2 marked") and how many more you need. Marking the same spot twice counts once. While you mark corners you see the border the objective will have: an amber line along the ground between your corners, and a dashed one from the last corner back to the first. While the Builder holds out the pole for the next corner, white lines run from your last corner to it and on to the first, so you see the shape before you click. The lines show through walls and hills, and on your map too. Only you see them. The poles are taken away when the objective is built. An objective can have up to 32 corners. **Clear Corners** (or `mutate clearcorners`) takes your poles away so you can start again. The area can be any shape, a square, an L or a triangle. The new objective gets the next free letter, and:

- **It captures by itself, on any server.** It works in every Territories game mode, including WW2, Winter War and GOM, not only in CMenu's own game modes. Players, vehicle crews and turret gunners standing inside the area capture it, with the same rules as the map's own objectives: more people capture faster, squad mates and leaders count for more, it drains when nobody is inside, and the capturing team gets the points. It reaches any height, unless you mark a floor or a roof (below).
**Drawing the area on the map instead.** Open the map, pick the **Restrict** tool and switch it to **Draws: objectives**, then draw the area: a box, a circle, or lines clicked point by point (close them on the first point, or end them with a right click, a double click or Enter; at most 32 points). The area becomes your marked corners, in place of any you had marked: a pole stands on the ground at each corner (a circle gets 16, round its edge), with the same preview as above, and you are told how many corners it made. Then build it with the boxes under **Draws: objectives** in the toolbar: **Name** and **Capture time** (click a box and type; Enter or a click elsewhere keeps it; the time takes digits only), **Held by** (click to switch between nobody, North and South), and **Spawn Obj**, which builds the objective from the area with them. Leave a box blank for its default. The button shows how many corners the area made, and is greyed out until there is an area. The Builder's **Spawn Obj** (or `mutate spawnobj`) works on the area too, and **Make Boundary** makes it a boundary instead. Only admins can do this.

**Floor and roof.** An objective reaches any height unless you mark how high it goes: **Mark Floor** and **Mark Roof** in the Builder's **Actors** menu, placed like a corner (aim at the floor or the ceiling, nudge the pole up or down, click). A pole stands at each, and while you place one a white outline of your corners shows at that height; once marked, a light blue outline at the floor and the roof, with uprights at the corners, shows the space the objective will take. Players count as inside only between the two (a soldier lying on the floor still counts; one on the storey below doesn't). Mark only a floor, and it has no limit upwards; only a roof, none downwards. Mark them before or after the corners, or before drawing the area on the map; marking one again moves it. They go into the next objective you build, and **Clear Corners** takes them away. Objective boundaries keep to the same heights.

- **It matches its border.** The area you marked is the area that captures, and the border drawn on the map is that same area. Corners clicked in a crossing order (a "bow tie") are put in outline order. A corner clicked twice counts once.
- **It sits in the middle of its area.** The map's letter, "drop at objective" and the paradrops go to the middle of the area (to the widest part inside it for a curved shape), not to wherever you stood when you picked Spawn Obj.
- **Everyone sees it.** The objective, its letter and its capture progress show on every player's map and HUD, and players who join later get it too. The border is drawn on the overhead map in the colour of the team that holds it (white while nobody does), and fainter while the objective is closed. The colours are the game's team colours as each player has them set: the ones the game uses for the teams on that map (WW2's and Winter War's included), and with the game's friend and foe option on, your own side blue and the enemy red. The inside of the border has a very faint shade of the same colour, so the area stands out without hiding the map. Adding or removing one leaves the map's own objective areas, names and letters drawn as they should be.
- **Realism Match works on it.** `openobj`, `closeobj`, `setobjnorth`, `setobjsouth`, `setobjneutral` and the capture time apply to it by its letter, like the map's own objectives.
- **Admins only.** The server checks that you are an admin, and tells you if the objective could not be built (too few corners, corners too close together, or all 16 objective slots in use). When it is built you are told its letter, name, capture time and owner.
- **Spawning on the squad leader:** players and bots can spawn on their squad leader while a custom objective is open. The North commander's **ambush respawn** is not available while a custom objective is open, and the North team is told so.
- **Taking them away (admins).** **Delete Obj** (`mutate deleteobj`) removes the objective you name by its letter or name (`--obj B`, `--obj Village`). Only objectives placed with CMenu can be removed; naming one of the map's own objectives is refused. **Clear Objs** (`mutate clearobjs`) removes all of them. Either way their letters are freed. **Clear All** removes them too, with everything else you placed. A removed objective goes from every player's map, its letter and area included.
- **Steady objective icon.** While you stand in a custom objective, the objective icon at the bottom of the screen stays steady.

### Objective boundaries

Objective areas can keep players in the same way as a drawn boundary, so you don't have to draw one over each objective. Turn it on with **Obj Boundaries** in the Builder's **Actors** menu, **Objective Boundaries** in the Realism Match **Objectives** menu, or `mutate objboundaries`. It works on the map's own objectives (their capture area) and on the ones built with the Builder (the area you marked).

While it is on and the match is **LIVE** (Realism Match's match mode on and LIVE; without match mode nobody is held, round started or not), a player held by an objective who is inside it can't leave: step or drive out and you are put back just inside, with "You can't leave this area while the match is live." The rest works as for a drawn boundary: a player outside every objective is free until they walk into one, a teleport or a new life frees you, and before the match is live nobody is held.

| Choice | Who objectives keep in |
| :--- | :--- |
| `everyone` (or `on`) | Both teams |
| `north` / `south` | Only that team |
| `holders` | Only the team that holds each objective; an objective nobody holds keeps nobody in. When an objective changes hands it keeps in its new owners |
| `off` | Nobody (the default) |

Only logged in admins can change it, and everyone is told when they do. `mutate objboundaries` on its own says whether it is on. It lasts until the map changes, through new rounds, and starts off on every map.

### Boundaries from marked corners

Instead of drawing a boundary on the map, an admin can walk the area: mark its corners with **Mark Corner** in the Builder's **Actors** menu, as for a custom objective, then pick **Make Boundary**. You see the same preview while you mark: poles on the corners, an amber line along the ground and on your map between them, and a white line from your last corner to where the Builder would put the next one. Make Boundary asks who the boundary keeps in: **everyone** (the default), **north** or **south**. It becomes a red boundary drawn for everyone, so all players see it on their map and painted on the ground, and it works like one drawn with the Restrict tool: erase it, move it or clear it on the map like any other. Corners clicked in a crossing order are put in outline order. You need at least 3 corners (up to 32). The corner poles go once it is made. Only logged in admins can make one (`mutate makeboundary --holds south`).

The same corners can make the other things the Restrict tool draws. Make Boundary's **draws** box (`--draws`) picks **boundary** (the default), **restriction** (a movement restriction) or **buildzone** (a build zone). For a restriction or a build zone, **holds** says who it is for: everyone (the default), North or South, as "Draw for" does on the map (`mutate makeboundary --draws restriction --holds north`).

### Names on the map

Point the map cursor at a player's icon and their **name** appears next to it. Players see this for their teammates, and spectators for everyone (in the team colour). The **Names** button in the toolbar's **Map icons** menu turns it off for you; the game remembers your choice. The names work whether or not map drawing is on (the toolbar itself only shows when map drawing is on).

### Drawing on the map

Anyone can draw on the overhead map, like the map tools in Arma or Squad. Whatever you draw is sent to the players it is for, and they see it on their own map straight away. Players who join later get everything that is already drawn.

**Opening the tools:** open the overhead map and press **T** (the game's tactical display key, or whatever you bound it to) to show the map cursor; press it again to hide it. A **toolbar** appears to the right of the map, clear of the grid letters down the left side (on a narrow screen it sits just inside the map's right edge). "Hide drawing tools" folds it away to one small button; the game remembers which you chose. The toolbar's text is slightly bold so it reads well over the map.

**Picking a tool with the keyboard:** while the map cursor is up, the keys along the top of the keyboard pick the tools, in the order they are on the toolbar: **1** Pointer, **2** Move, **3** Pen, **4** Line, **5** Arrow, **6** Circle, **7** Box, **8** Marker, **9** Text, **0** Eraser, **-** (minus) Ruler and **=** Restrict. Each button shows its key. With the cursor hidden (or a CMenu open, or while typing a label) the keys work as normal, so you can still change weapons with the map open.

**Shooting with the map open:** while the map cursor is hidden, the left mouse button fires as normal. (Without CMenu, a click with the map open only shows the cursor.) While you can't shoot (Realism Match's weapon safety is on, for example), a click on the open map shows the map cursor as it does without CMenu, so you can still draw.

**Tools**

| Tool | How to use it |
| :--- | :--- |
| Pointer | The map works as normal (squad leader orders, the commander's map clicks). Pick this when you are not drawing |
| Move | Hold the left mouse button on a drawing and drag it somewhere else. It moves for everyone who sees it. You can move the drawings you could erase (see "Who can erase what"). The drawing is highlighted when the cursor is over one you can move |
| Pen | Hold the left mouse button and draw freehand |
| Line | Hold and drag a straight line |
| Arrow | Hold and drag a line with an arrow head where you let go, for movement and attacks |
| Circle | Hold on the centre and drag out to the edge |
| Box | Hold on one corner and drag to the other |
| Marker | Click to place the marker picked below the colours: attack, defend, rally, enemy, enemy armour, enemy vehicle, enemy helicopter, artillery target, landing zone, X or a point. They use the game's own map icons |
| Text | Click where the label goes, type it (up to 40 characters), press Enter. Escape cancels |
| Eraser | Click a drawing to erase it. The drawing it would take is highlighted first |
| Ruler | Drag to measure distance in meters and the compass bearing. Only you see it |
| Restrict | (Logged in admins) Marks a movement restriction (see below). Pick **Lines**, **Box** or **Circle** under the colours |

While you drag a line, arrow, circle or box, its length, bearing or size in meters is shown next to the cursor. Right mouse still drags the map and the mouse wheel still zooms.

**Middle-click menus**

With the map cursor up, click the **middle mouse button** on the map for a small menu next to the cursor. What it offers depends on what is under the cursor. Pick an entry with a left click; Escape, a right click or a click anywhere else closes it.

| Middle click on | The menu |
| :--- | :--- |
| An empty spot | **Mark this spot:** click a marker icon to put that marker there (it also becomes the Marker tool's icon), change the colour, or **Text label here** to type a label there. For whoever "Draw for" is set to |
| A drawing (marker, line, label, restriction...) | Its name and who drew it, then **Move** (it follows the cursor until your next click puts it down), **Erase**, **Change icon** (markers) and **Change colour**. Greyed out unless you may erase it (see "Who can erase what"); the server checks too |
| A player's icon (scrim admins only) | Their name (with "(bot)" for a bot), then **Teleport To Me**, **Drop At A Spot...** (click on the map where they should go: they are dropped in that grid square and keypad), **Switch Team** and **Kill** (each asks "sure?" and needs a second click within 4 seconds), **Respawn**, **Safety On**, **Safety Off**, **Find Original Name**, and **More...** to open the full Manage Players menu for them. Only scrim admins get this menu; for anyone else a middle click on a player opens the menu for the drawing or spot under it |

**Bots:** Teleport To Me, Drop At A Spot and Kill work on bots; the server does them itself. The other entries are greyed out for a bot, because they are carried out by the player's own game, which a bot does not have. Typed as commands on a bot, they say "only works on players, not on bots". A name nobody has is reported too. An admin playing on a team can only pick the players their map shows (their teammates); a spectating admin can pick anyone. The menus are drawn above the player icons on the map. The menus need map drawing to be on.

**Movement restrictions (the Restrict tool)**

Use it to show players where they may or may not go. The button under the shapes switches what it draws: **Draws: restrictions** (movement restrictions, as below), **Draws: boundaries (live)** (see **Boundaries** below) or **Draws: build zones**, the areas where a team may build when the Builder's build zones are on (see **Rules for matches** in section 5). With **Draws: objectives** the area you draw becomes a custom objective's corners (see **Custom objectives** above). Draw a build zone for a team ("Draw for: North" or "South") or for everyone. A build zone must be an area: a box, a circle, or lines that are closed on their first point. It is shown like a restriction, and its name on the map is "Build zone". **Only logged in admins** (scrim admins and server admins) can use it: for everyone else its button is greyed out and the `=` key does nothing, and the server refuses a restriction from anyone else too. Only admins can erase, move, recolour or clear restrictions as well, so a squad leader's or commander's clear leaves them alone. What you mark with it shows on the map as a **dashed** line, and in the game itself as a line **on the ground**, in the colour you picked, for the same people who see your other drawings ("Draw for").

| Shape | How to use it |
| :--- | :--- |
| Lines | Click point after point; each is joined to the last by a straight line. Click the first point again to close the shape, or end it where it is with a right click, a double click or Enter. Backspace takes the last point back, Escape stops without sending. Draw separate lines by ending one and starting the next |
| Box | Hold on one corner and drag to the other |
| Circle | Hold on the centre and drag out to the edge |

- **Painted on the ground:** the line is painted onto the ground like a decal, 40 cm wide, following the ground (checked every 2 meters, in pieces of up to 6 meters) over hills and onto the tops of small things in the way (crates, sandbags, rocks), and onto roofs if it crosses a building. Steep faces (more than about 60 degrees off level, like the sides of curbs and crates) are left bare, so the paint doesn't smear down them. Each piece is turned along its stretch of the line. Because it is on the ground, anything in front of it hides it: walls, hills, soldiers, your own weapon. It is not painted on soldiers. **Hide drawings** takes the paint off. It uses the game's poster decal material with a plain texture, tinted the drawing's colour. The paint can be changed in `MutCMenu_Client.ini` under `[MutCMenu.CMMapInteraction]` with `ZoneDecalTexture=` (for example `EngineResources.Gray`) and `ZoneDecalMaterial=`. If the game has decals turned off in its settings, or the paint cannot be loaded, the lines are drawn over the view instead.
- **Stays until erased:** like markers, restrictions stay through new rounds and are never pushed out by newer drawings. Erase, move, undo and the clear buttons work on them as on any drawing; a moved one moves on the ground too.
- **Boundaries:** a restriction drawn with **Draws: boundaries (live)** keeps players in. While the match is **LIVE** (Realism Match's match mode on and LIVE; with match mode off nobody is held; on a server without Realism Match, once the round has started), a player of the team it holds who is inside it cannot leave: step or drive over the line and you are put back just inside, with "You can't leave this area while the match is live." A vehicle is put back with everyone in it. Players outside every boundary when the match goes live are free until they walk into one. Being teleported or dropped somewhere else by an admin, or a new life, also frees you until you walk into one. Before the match is live nobody is held. A boundary must be an area: a box, a circle, or lines closed on their first point. Its name on the map is "Boundary", or "Boundary (North)" for one set to hold one team. Like other restrictions, only logged in admins draw, move or erase them.
  - **Which team it holds:** with **Draws: boundaries (live)** picked, a **Holds** button under it sets who the next boundaries keep in. **Holds: team drawn for** (the default) keeps in the team it is drawn for ("Draw for: North", "South", your team, or everyone for both teams). **Holds: North** or **Holds: South** keeps in only that team, whoever sees the drawing, so you can draw a South boundary that both teams see on their map ("Draw for: Everyone"). The button uses the map's own team names.

**The rest of the toolbar**

| Button | What it does |
| :--- | :--- |
| Colour row | Picks the colour: red, blue, green, yellow, orange, purple, white or black |
| Draw for | Who sees what you draw next. Click to change (see below) |
| Undo | Takes away your newest drawing |
| Clear mine | Takes away all of your drawings |
| Clear all for ... | Clears every drawing in the group picked under "Draw for". Squad: only the squad leader. Team: only the commander. Scrim admins: any group. Everyone sees the button, but it is greyed out and does nothing for those who may not use it |
| Clear every drawing | Scrim admins only: clears the map for everyone |
| Hide drawings | Hides all drawings on your own map (nothing changes for anyone else) |
| Opacity | A slider for how solid the drawings are on your own map: drag (or click) along it, from 10% at the left to 100% (solid) at the right, in steps of 5%. Only the drawings fade; the map, players and icons don't. Your setting is kept for next time and changes nothing for anyone else |
| Keypad grid | Draws the keypads over your own map: each grid square cut into 3 by 3 smaller squares, numbered like a number pad (7 8 9 along the square's north edge, 1 2 3 along its south edge), the same keypads the drop and call-in commands use. Zoom in and each keypad shows its number. Click again to turn it off. Your setting is kept for next time and changes nothing for anyone else |
| Map icons | Folds open a small menu of what the map shows besides the drawings. Each button has a gold frame while that kind is shown; click it to hide or show it. Your choices are kept for next time (see the table below) |

**The Map icons menu**

| Button | What it does |
| :--- | :--- |
| Players | Spectators: every player's icon on the map (and their name under the cursor) |
| Vehicles | Spectators: vehicles nobody is in |
| Flags | The Capture the Flag flags, each as a small flag icon in the colour of the team whose flag it shows. Spectators see every flag; players see the flags placed to show on their team's map (see **Each flag's options** in section 5) |
| Deaths | Spectators: the death icons where players fell |
| Teams shown | Spectators: show both teams' drawings, or only North's or only South's (the button uses the map's own team names). Drawings for everyone, for spectators and your own always show |
| Names | The name shown when the cursor is over a player |
| Borders | The borders of custom objectives built with the Builder |

**Clearing asks first:** every clear button (Clear mine, Clear all for, Clear every drawing) turns red and asks "Are you sure?" on the first click. Click it again within 4 seconds to clear. Clicking anything else, or waiting, cancels it.

**Spectators can tell the teams apart:** a spectator sees both teams' drawings, each with a soft edge in the colour of the team it was drawn for (a wider line under lines and shapes, a square under markers, a box under text).

**The cursor stays on top:** the map cursor is drawn above the toolbar, the drawings, the player icons and the middle-click menus.

**If the toolbar doesn't appear:** the game's log (`ROGame\Logs\Launch.log`) gets a line starting `[MutCMenu] Map tools:` saying why, for example that map drawing is off on this server or that the map wasn't ready.

Holding the mouse over a drawing shows who drew it and who it is for, up and to the right of the cursor, in the same place as a player's name.

**Who sees a drawing, and who can draw it**

| Draw for | Who sees it | Who can draw for it |
| :--- | :--- | :--- |
| Only me | Only you | Everyone |
| Squad | Your squad, and your team's commander | Everyone in a squad |
| Team | Your whole team | Everyone on a team |
| Spectators | Spectators only | Spectators and scrim admins |
| North / South | One team, wherever the admin is | Scrim admins |
| Everyone | Both teams and spectators | Scrim admins |

The other team never sees your team's drawings. Spectators see every drawing except what someone drew only for themselves. A scrim admin is a server admin or someone logged in with `scrimadminlogin` (see section 2).

**Stopping players drawing:** a scrim admin can turn drawing off for players with `mutate mapdrawing off`, or **Admin Stop Players Drawing On The Map** in General Commands. Everyone is told. Players then cannot draw anything, not even for themselves, until a scrim admin turns it back on (`mutate mapdrawing on` or **Admin Let Players Draw On The Map**). Drawings already on the map stay, and players can still undo and clear their own. Scrim admins can always draw. It is back on after a map change.

**Who can erase (and move) what:** everyone can erase or move their own drawings. Squad leaders can also erase or move their squad's, the commander the whole team's, and scrim admins anything. While a scrim admin has stopped players drawing, players can't move drawings either. Clearing a whole group follows the same rule: only the squad leader clears the squad's drawings, only the commander the team's.

**Limits:** each player can have 60 drawings at once (the server can change this); when you go over, your oldest one goes. A freehand line holds up to 200 points; a longer one carries on as a new line. Drawing very fast is slowed down so nobody floods the map. Drawings are cleared when a new round starts, unless the server keeps them, and what you drew only for yourself goes when you leave.

**Markers stay until erased:** map markers are never taken away by themselves. They stay through new rounds, and going over your limit takes your oldest drawing that isn't a marker. If everything you have is markers, you are told to erase one before you can draw more. Erasing, undo and the clear buttons still remove them.

The map on the spawn selection screen does not show the drawings. Turn the feature off with `bDisableMapDrawing`.

## 7. Other features

- **Tank entry for tank crew (or everyone):** tank crew can climb into any tank of their team (or one nobody is in): Vietnam's tanks, GOM's, and WW2 and Winter War tanks. Other roles get no prompt unless the server turns on `bTankPromptForAll`, and then anyone can. Stand close to it and face it, and an enter prompt appears with your use key (F unless you changed it); press it to get in. All the normal rules still apply: a free seat, no enemies inside, not lying down, the tank standing still. WW2 tanks only let in a role the game's own crew roles have, which no 29th role has, so even tank crew couldn't get in; Winter War tanks let in only tank crew. CMenu gets you past that for the moment of getting in only, and your role is left as it was.
  - **Getting out of a WW2 tank on any other map** puts your soldier back as they were (out of the crew pose, with footsteps), for everyone watching.
- **Scales with your screen:** the menu takes up the same part of the screen at any resolution. Its size is set for 1440p; at 1080p it is three quarters of that, at 4K half as big again. The clickable lines in mouse click mode scale with it.
- **Same size menus:** every menu is the same width and height, so they line up and Next and Exit are always in the same place. A few long entries were shortened to fit (for example "Give Temp Scrim Admin" and "Admin Stop Map Drawing").
- **Mouse click mode:** while a menu is open the mouse moves a pointer (the same arrow the map uses) instead of the view, the line under the pointer lights up, and a left click picks it, including Next and Previous/Exit. The pointer stays where you left it when you move to another menu. The click does not fire your weapon.
  - **Alt to look and place:** hold **Alt** and the mouse looks around again; while you have a Builder preview up, a click with Alt held places it, and a click without Alt picks a menu line as usual. Alt does not make you go prone while the menu is open. The menu tells you when a preview is up.
  - **Option forms:** a command that needs options (for example **Drop At Grid**, **Set Friendly Fire Modifier** or **CTF Flag: Command Line**) opens a small form instead of typing in the console. Each option has a box: click it and type. Switch options (like `--nobeam`) are buttons you click on and off. Anything left blank uses the command's default. **Run** (or Enter) sends the command, **Cancel** (or Escape) goes back, and Tab moves to the next box. The command that is sent is the same one you would have typed. Every menu's commands use it, the Builder's **Custom** pickup and vehicle included. A form with many options (fire support) moves up, and gets smaller if it has to, so it always fits on the screen. The console key and the F keys still work while a form is open.
  Turn it off from the main menu to get the normal mouse back. The menu draws the pointer itself, like the map tools do, so it works on Winter War, WW2 and GOM too.
- **Private messages and help in the console:** short replies go to you only; long help opens in the large console.
- **Loading mod content:** if the server turns it on, CMenu loads extra content packages (MutExtras, GOM 3 and 4, Winter War, WW2) so their weapons and vehicles can be used in the Builder and weapon menu. It switches on Winter War content by itself on Winter War maps and WW2 content on WW2 maps (it goes by the start of the map name: `WWTE`/`WWSU` for Winter War, `RRTE`/`RRSU`/`RRSK`/`DRTE`/`DRSU` for WW2).
  - **Only what is on:** the server refuses to load a mod's content by name (load lists, vehicle spawns, layout pieces) unless that mod is on for the map, because anything the server loads is something every joining player has to download. Winter War and WW2 count as on for their own maps; GreenMen for GreenMen maps. The server also checks for strays every 30 seconds: if a mod's package or an actor from it is loaded without the mod being on, it is written to the server log and sent once to the admins. `mutate auditpackages` (admins) runs the check now and lists everything found.
  - **Loaded up front:** a second after the map starts, the server loads everything in the list of each mod that is on (`ExtrasToLoad`, `GOM3ToLoad`, `GOM4ToLoad`, `WWToLoad`, `WW2ToLoad` in `MutCMenu_Server.ini`) into the map's shared content list, which keeps it loaded for the map. A vehicle is only loaded ahead if it is in one of these lists. Players' games don't load anything ahead.
- **Spawn points from the Builder:** custom spawn points are respected when players spawn, show on the team's deploy map, and can be picked there. When there is no room to stand around one (something built over it, for example), the player spawns at the team's normal spawns instead.
- **Its own game modes:** CMenu lists its own Territories and Supremacy game mode entries for servers that use them. Custom objectives and spawn points work in whatever game mode the server runs.
- **Experimental tank physics:** an optional setting (`bNewTankPhys`).
- **Vehicles and actors keep their size:** the mouse wheel still scales walls and objects in the Builder, but not vehicles or actors (spawns, turrets, flags, resupply points), which are always placed at their own size.
- **Spectators can build:** the Builder works for spectators, who have no character. The preview and the placing follow the spectator camera. (Copying a held weapon needs a weapon, so it is refused for a spectator.)
- **Placing with Keep Open off:** picking an item to place keeps the menu up until you place it; placing it closes the menu.
- **Builder preview stops when you pick something else:** choosing an entry that is not an item to place (Clear All, a Delete entry, Reset Flags, ...) ends placing and hides the preview, even with the menu kept open. Turning the page keeps the preview.

## 8. Typing commands instead of using the menu

Commands can be typed in the console as `mutate <command> --option value` (short form `-o value`, like Linux commands). A value runs until the next option, so names and grid squares can contain spaces. `--option=value` also works. The older spellings still work too (for example `mutate giveweaponnorth L1A1`). If you type an option the command doesn't have (a typo such as `--nmae`), you get a message saying it was ignored and listing the options the command does have; the command still runs without it.

| Command | What it does | Options |
| :--- | :--- | :--- |
| `cmenu` | Opens the menu (or a submenu). For the Builder's vehicles and pickups, `--item` starts placing that vehicle or weapon (`mutate cmenu --menu CMenuBVehicles --item ROGameContent.ROHeli_OH6_Content`; the older `cmenu CMenuBVehicles to ...` still works) | `--menu/-m`, `--player/-p`, `--item/-i` |
| `giveweapon` | Gives a weapon | `--weapon/-w`, `--team/-t` (north, south, all; leave out for yourself) |
| `clearweapons` | Removes weapons | `--team/-t` |
| `setcmenucolor` | Menu colours | `--text/-t R G B A`, `--background/-b R G B A`, `--border/-o R G B A` |
| `firesupport` | Calls fire support (see section 4) | `--type/-t`, `--grid/-g`, `--mark/-m`, `--SL/-l`, and the options in section 4 |
| `firesupporthelp` | Shows the fire support help | none |
| `cancelfiresupport` | Stops your team's fire support, or every team's with `--all` (admins) | `--all/-a`, `--team` (spectators and admins) |
| `killplayer`, `teleporttome`, `forceswitchteam`, `forcerespawn`, `forcesafetyon`, `forcesafetyoff`, `tempadminlogin`, `tempadminlogout` | Admin actions on a player | `--player/-p` |
| `fdao` | Move a player to an objective | `--player/-p`, `--obj/-o` |
| `fdag` | Move a player to a grid square | `--player/-p`, `--grid/-g` |
| `forceunitpatch` | Change a player's unit patch | `--player/-p`, `--unit/-u` |
| `forcerankpatch` | Change a player's rank patch | `--player/-p`, `--rank/-r` |
| `scrimadminlogin` / `scrimadminlogout` | Log in or out as a scrim admin | `--user/-u`, `--password/-p` |
| `spawnobj` | (Admin) Builds a custom objective from the corners you marked | `--name/-n <text>`, `--time/-t <seconds>`, `--owner/-o` (north, south, neutral) |
| `deleteobj` | (Admin) Removes the custom objective you name (not the map's own objectives) | `--obj/-o <letter or name>` |
| `clearobjs` | (Admin) Removes every custom objective | none |
| `makeboundary` | (Admin) Makes a boundary from the corners you marked, or a movement restriction or build zone | `--holds/-h` (everyone, north, south; everyone when left out; for a restriction or build zone, who it is for), `--draws/-d` (boundary, restriction, buildzone; boundary when left out) |
| `objboundaries` | (Admin) Objective areas keep players in while the match is live, like a boundary. On its own it says whether it is on | `off`, `on`, `everyone`, `north`, `south`, `holders` (or `--holds/-h`) |
| `clearcorners`, `delnorthspawns`, `delsouthspawns` | Remove your marked corners or custom spawn points | none |
| `spawnflag` | Places a Capture the Flag flag where you are looking: your team's flag, a team's flag (or the neutral one) with `--team`, or exactly one flag with `--flag` (see the flag table in section 5), with the flag's own options, all off unless given (see **Each flag's options** in section 5). Spectators must use `--team` or `--flag` | `--team/-t` (north, south, axis, allies, finnish, soviet, 0, 1, neutral), `--flag/-f <name>`, `--beam/-b`, `--announce/-a`, `--map/-m` (north, south, both, none), `--timer/-d <seconds>`, `--carried/-c`, `--give/-g <seconds>`, `--giveto/-o` (north, south, anyone), `--place/-p` |
| `dropflag` | Drops the flag you are carrying | none |
| `auditpackages` | (Admin) Checks whether any mod's content (Winter War, WW2, GOM, GreenMen) is loaded although its mod is not on for this map, and lists what it finds | none |
| `giveflag` | (Admin) Gives every flag lying on the ground to a random living player straight away, each to a different player. `--team` or `--flag` gives out only that team's flag (or the neutral one) or that faction's; `--giveto` picks whose players get them | `--team/-t` (north, south, 0, 1, neutral), `--flag/-f <name>`, `--giveto/-o` (north, south, anyone) |
| `resetflags` | (Admin) Sends every flag back to where it was placed | none |
| `removeflags` | (Admin) Removes every flag | none |
| `mapundo` | Takes away your newest map drawing | none |
| `mapclear` | Clears map drawings: `mine` (anyone), `squad` (the squad leader), `team` (the commander), `north`, `south`, `spectators` or `everyone` (scrim admins), `all` or nothing (every drawing; scrim admins). Scrim admins can clear any of them. Typed commands do not ask "are you sure?" | `mine`, `squad`, `team`, `north`, `south`, `spectators`, `everyone`, `all` |
| `tracers` | Spectators: `off` hides the bullet and shell paths for you, `on` shows them again. On its own it says which it is | `on`, `off` |
| `mapdrawing` | `off` stops players drawing on the map, `on` lets them again (scrim admins). On its own it says whether players can draw | `on`, `off` |

Commands shared with the Realism Match and Paradrops mutators (`scrimadminlogin`, `changename`, `whois`, the match commands and the paradrop commands) work through CMenu too.

## 9. Settings

Set in WebAdmin under **Mutators > MutCMenu Settings**, or in `MutCMenu_Server.ini`. The page has a tab for each group of settings. Each setting has a plain label, on/off settings are **On** and **Off** buttons, and settings with a few fixed values (such as the number of Canberra planes) offer just those. The labels and button names come from the mod's text file in `Localization\INT` (`MutCMenu.int`), which a server needs next to the mod; without it the page shows the setting names below and the buttons have no text. The tabs are **Mod content** (the `bLoad` settings, `bDebugStandalone`, `bNewTankPhys`, `bTankPromptForAll`), **Fire support**, **Overhead map** (spectator view and map drawing, each shown as On / Off), **Capture the Flag** and **Builder** (the rules for matches).

| Setting | What it does |
| :--- | :--- |
| `bLoadExtras`, `bLoadGOM3`, `bLoadGOM4`, `bLoadWW`, `bLoadWW2` | Load the content of MutExtras, GOM 3/4 (Gameplay Overhaul Mutator), Winter War or WW2. `bLoadWW2` and `bLoadWW` also allow placing WW2 and Winter War Capture the Flag flags on maps that aren't from those mods |
| `bNewTankPhys` | Experimental tank physics |
| `bTankPromptForAll` | Anyone gets the enter tank prompt. Off (the default): only tank crew roles get it |
| `bDebugStandalone` | For testing: in a standalone (single player) game every `bLoad` option above counts as on, so all the mods' content is loaded. It does nothing on a server and does not change the saved `bLoad` settings |
| `bFSPlayersCanCall` | Let players (not only admins) call fire support |
| `bFSNoFriendlyFire` | Strikes never hurt the caller's own team. Off by default: the server's friendly fire setting decides |
| `bFSSilent` | Never announce fire support calls to everyone |
| `bCTFSilent` | Never announce Capture the Flag flags being placed, picked up, dropped, reset or removed (when this is off, placing, resets and removals are announced, and pickups and drops for flags placed with Announce Pickups) |
| `CTFMaxFlagsPerPlayer` | How many flags a player who is not an admin can have placed at once. 0 means the default, 4 |
| `CTFPlaceCooldown` | Seconds a player who is not an admin waits between placing flags. 0 means the default, 5 |
| `FSPlayerCooldown` | Seconds between player-called strikes for a team (0 = no cooldown). Admins ignore it |
| `FSBomberCount` | Planes in a Canberra run (1-2) |
| `FSGunshipDuration` | How long the gunship circles, in seconds (0 = the map's own time) |
| `bDisableEnhancedSpectator` | Turn the spectator view off (it is on by default) |
| `bDisableSpectatorTracers` | Turn off the bullet and shell paths spectators see (they are on by default) |
| `bDisableMapDrawing` | Turn drawing on the map off (it is on by default) |
| `bKeepMapDrawingsBetweenRounds` | Keep drawings when a new round starts (they are cleared when off; markers are always kept) |
| `MaxMapDrawingsPerPlayer` | How many drawings one player can have at once before their oldest goes (markers never go by themselves). 0 means the default, 60 |
| `BuilderMode` | Who can build: 0 everyone (the default), 1 players only in the Realism Match briefing (until LIVE), 2 admins only, 3 nobody. See **Rules for matches** in section 5 |
| `bBuilderPiecesOnly` | Players place only pieces from the Builder's lists, with their listed health |
| `bBuilderBudgets` | Team budgets: pieces cost build points |
| `BuilderTeamPoints` | Build points per team with team budgets on. 0 means the default, 100 |
| `bBuilderZones` | Players build only inside their team's build zones (drawn with the Restrict tool) |
| `bRebuildLayoutEachRound` | The Builder layout loaded on the map is built again at every round start (off by default). See **Layouts** in section 5 |
| `BuilderCatalogue` (ini only) | The Builder's own list of pieces, replacing the built-in one. See **The piece catalogue** in section 5 |
| `FSProfiles` (ini only) | The default size of each barrage type: salvos, shells per salvo, spread, time between salvos and delay before the first. The defaults are written the first time the server runs. A type added later (like `MIXED`) is added automatically without touching your values |

## 10. Works with other mods

- **WW2 (Black Orchestra):** vehicles and weapons can be placed and given, tank crews are added, tank entry works.
- **Winter War:** Finnish and Soviet forces, tank crews added, tank entry works.
- **GOM (Gameplay Overhaul Mutator):** custom factions work; tank crews are added; its vehicles can be placed.
- **GreenMen (GM):** its Blue Huey, Green Huey and Green Bushranger helicopters can be placed from the Builder.
- Vehicles from all of these mods can be placed from the Builder.
- The spectator view, players past 32, objective borders and map drawing work with all of them: CMenu draws them on top of whatever map the mod uses and replaces no HUD. Team colours on the map are the ones the mod's own screen uses for the teams on that map.

---

*Part of the 29th Infantry Division Mutator Suite*
