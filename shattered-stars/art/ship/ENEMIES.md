# Robots: enemy types

The first faction. Proposed by the robot art thread, from Phil's prompt: "simple mechanics, either directly attack
the player by making contact, leaving simple bombs". Not agreed with Phil yet, and every number is a starting guess.

**What this act teaches:** keep moving, and watch the floor. Almost everything here has to touch you or blow up near
you. Guns belong to the Raiders, so the guard and turret are optional here: a few at most, as a taste of what comes next.

All of these are simple on purpose. The act gets busy through numbers and through bombs setting each other off.

| Enemy | Health | Speed | What it does | Beaten by |
|---|---|---|---|---|
| **Mite** | 1 | 5 | Runs straight at you in packs of 6 to 10. Bite: 1 damage | Any hit. Good for bounced shots into a pack |
| **Scrubber** | 3 | 3.5 | Runs at you and saws. In the game already | Backing off while shooting |
| **Minelayer** | 4 | 3 | Never attacks. Wanders, keeps about 6 m away, and drops a bomb every 3 s (at most 4 of its own at once) | Hunting it down before the floor fills up |
| **Walking bomb** | 2 | 4 | Walks at you. Within 1.5 m, or when killed, it stops, flashes for 0.6 s and explodes | Killing it early, next to its friends |
| **Rammer** | 6 | 2.5, then 14 | Turns to face you, warns for 0.6 s, then charges in a straight line until it hits a wall. Then stunned for 1.2 s. Touching it while it charges: 2 damage | Stepping aside, then shooting it while it is stuck |
| Guard | 3 | | Single shots. In the game already | Optional here |
| Turret | 5 | | Bursts of three. In the game already | Optional here |

## Bombs

One bomb, used by the minelayer, the walking bomb and the boss, so it only has to be learnt once.

- It lies there and blinks slowly. It goes off when you come within 1.2 m, when any bullet hits it, or after 12 s.
- Then it flashes fast for 0.6 s and explodes: a radius of 2.2 m, 2 damage to **everyone**, robots included.
- An explosion sets off other bombs in reach after 0.15 s, so a floor full of them goes off as a chain.
- Show the edge of the blast on the floor as a thin ring during the 0.6 s flash.

This is the fun part of the act: a floor that fills up is a threat, and it is also the player's best weapon.

## Boss: the Hauler

A cargo machine the size of a small truck, 3 m wide and 4 m long. About 2 minutes. Health: start at 150 and tune it.

- **Its plough** covers the front. Bullets bounce off it, so shots at its face come back at you. The sides take normal
  damage, and the **glowing engine at the back takes double**. A bounced shot off the far wall reaches the engine.
- **Charge:** like the rammer, but slower to turn (0.9 s warning, speed 11). It is stunned for 2 s after hitting a wall.
- **Bombs:** while driving around it drops a bomb behind it every 1.5 s. Bombs hurt it too: 5 damage each.
- **Below two thirds:** the hatches on its back open and let out 6 mites, then 6 more every 15 s.
- **Below one third:** it charges three times in a row before it rests.

If bullets cannot bounce off an enemy yet, leave that out: the plough just takes no damage.

The plan has the AI core as the act 1 boss, standing still and firing rings. I suggest the Hauler here because rings of
bullets are closer to what the Raiders introduce. The core would suit the end of the game, when the AI itself turns up.

## Waves to try

| Wave | Length | Enemies | New |
|---|---|---|---|
| 1 | 40 s | 10 scrubbers | Moving and shooting |
| 2 | 50 s | 8 scrubbers, 3 packs of 8 mites | Crowds |
| 3 | 60 s | 3 minelayers, 8 scrubbers, 1 pack of mites | Bombs |
| 4 | 70 s | 8 walking bombs, 4 rammers, 2 minelayers, 2 packs of mites | Chain reactions |
| 5 | 120 s | The Hauler | Boss |

Later acts can reuse mites and walking bombs to add to the crowd.

## Models

All face -Z with their base at the floor, in `assets/factions/ship/<name>/<name>.tscn`. Parts that move are separate
nodes with these exact names.

| Model | Size | Moving parts |
|---|---|---|
| `mite` | 0.8 m | `LegsA`, `LegsB` (swing opposite ways about the upright axis to scuttle) |
| `scrubber` | 1.1 m | `SawL`, `SawR`, `Lamp` |
| `minelayer` | 1.4 m | `Drum` (turns about the upright axis as it drops one), `Drop` (empty: where the bomb appears) |
| `bomb` | 0.8 m | `Lamp` (scale it or hide it to blink) |
| `walking_bomb` | 1.3 m tall | `LegL`, `LegR` (swing forward and back), `Lamp` |
| `rammer` | 1.5 m | `Ram` (slides back along +Z while it warns), `WheelL`, `WheelR` (roll about the sideways axis) |
| `hauler` | 3 x 4 m | `Plough`, `HatchL`, `HatchR` (swing up about the front-to-back axis), `Engine`, `Drop` |
| `guard`, `turret` | | See their `asset.json` |

Orange-red ember lights belong to robots. The bomb's lamp is the same colour, so "ember light on the floor" means danger.
