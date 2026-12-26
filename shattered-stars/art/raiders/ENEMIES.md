# Raiders

Human pirates who boarded the ship to strip it. They are the first enemies built around guns, so this is where the arena starts to fill with bullets.

All of this is in the game, as waves 5 to 8, with fewer and slower bullets than here. The numbers below are the first guesses; the current ones are in `scenes/enemies/` and `content/waves.gd`. The Shield is called `shieldbearer` there. For scale: the player has 10 health, moves at 7 m/s and does about 4.5 damage a second with the starting gun.

**The idea:** each raider fires a different *shape* of danger. One alone is easy to read. Two or three at once make you find the gap where their patterns cross. Raiders also hit each other, so leading them into crossfire is a real tactic.

## At a glance

| Raider | How you know it from above | What it fires | Health | Speed | Damage |
|---|---|---|---|---|---|
| Gunhand | Slim, one white shoulder, rifle | 3 shots in a row, aimed | 3 | 3.5 | 1 each |
| Scatter | Wide, two spiked shoulders, short fat gun | A fan of 7, short range | 5 | 4.5 | 1 each |
| Shield | A curved striped plate 1.6 m wide in front | 1 slow shot over the plate | 6 | 2.2 | 1 |
| Longshot | Long cloak, a gun longer than they are | 1 very fast shot that bounces twice | 3 | 3 | 3 |
| Lobber | Round mortar mouth pointing up from the back | A shell that bursts into a ring of 12 | 5 | 2.5 | 1 each |
| Spinner | Huge, ammunition drum on the back, spinning gun | A long stream that sweeps across you | 14 | 1.8 | 1 each |
| **The Broadside** (boss) | A 4 m armoured gun wagon | Rings, spirals and heavy shells | about 700 | 1.5 | 1 to 3 |

The file names in `assets/factions/raiders/` are the lower-case names: `gunhand`, `scatter`, `shield`, `longshot`, `lobber`, `spinner`, `broadside`.

## Rules for all of them

- **Warn, then shoot.** At least 0.35 seconds, longer for bigger attacks. The aim is fixed once the warning starts, so moving beats it.
- **Slow bullets, many of them.** Most shots fly at 6 to 8 m/s, about as fast as the player walks. Danger comes from the pattern, not from speed. The Longshot is the one exception, and it warns for longest.
- **Leave a gap.** Every fan, ring and spiral has a space at least 1.2 m wide where it reaches you.
- **Shots bounce once at most,** except the Longshot's. The player's own bounced shots should stay the main source of rebounds.
- **At most four start a warning at the same moment.** The rest keep walking.

## The raiders

### Gunhand
Keeps about 7 m away. Stops, raises the rifle for 0.4 seconds, then fires three shots 0.12 seconds apart, along the same line. Stepping sideways once avoids all three. This is the common enemy; send them in groups of 4 to 8. `shooter.gd` with a burst would do it.

### Scatter
Runs at you, stops at 5 m, and fires 7 pellets across 50 degrees after a 0.45 second warning. The pellets die after 7 m, so backing off is the answer. It punishes standing in a corner, and drives you into the Gunhands' lines.

### Shield
Walks slowly at you behind the plate. **Your shots bounce off the plate and become dangerous to you.** Hit it from the side or behind, or bank a shot off the wall. It turns at 90 degrees a second, so you can walk round one. Three in a row is a moving wall. This is the raider that fits the game's main idea best, so I would introduce it early.

### Longshot
Goes to a spot by the wall and stays. Shows a thin line for 0.9 seconds, including where the shot goes after its first bounce, then fires along it at 22 m/s. The line stops following you for the last 0.3 seconds. Never more than three at once.

### Lobber
Stays behind the others. Lobs a shell over cover onto the spot where you are standing: a ring on the floor shows it for 1.1 seconds, then it lands and throws 12 slow bullets outwards in a ring. It is the one raider that reaches you behind cover.

### Spinner
Plants its feet, spins up the gun for 0.8 seconds, then fires 30 shots over 3 seconds while turning slowly towards you. Keep circling the same way and it never catches up. It can't turn quickly, so get behind it. It also mows down its own side. Use one at a time until the last raider waves.

## Boss: The Broadside

A salvaged cargo hauler with a ring of six guns, a pair of heavy cannons on top, and a captain shouting from the back. Aim for about 2 minutes. The body drives slowly and never stops; the gun ring and the cannons turn separately.

1. **Rings (100% to 65%).** The six guns fire together every 1.2 seconds while the ring turns 15 degrees between volleys. The cannons fire two aimed shells every 4 seconds. Two Gunhands arrive every 20 seconds.
2. **Spiral (65% to 30%).** The ring spins steadily and fires all the time, making six curling arms. It changes direction every 8 seconds, with a 0.6 second pause as the warning. Shields arrive in pairs.
3. **Everything (below 30%).** The captain is thrown off. The ring runs twice as fast with every other gun jammed, so three arms with wider gaps, and the cannon shells burst into 8 bullets where they hit a wall.

The engine at the back is a weak spot and takes double damage. It faces away from you most of the time, so banked shots off the back wall are the best way to reach it.

## Suggested waves

Five waves and the boss, about 6 minutes:

| Wave | Raiders | What it teaches |
|---|---|---|
| 1 | 6 Gunhands, then 4 more | Bursts, and that they hit each other |
| 2 | 5 Gunhands, 4 Scatters | Being pushed out of position |
| 3 | 3 Shields in front of 6 Gunhands | Banking shots |
| 4 | 2 Longshots, 2 Lobbers, 6 Scatters | Cover isn't safe |
| 5 | 1 Spinner, 3 Shields, 6 Gunhands, 1 Lobber | All of it at once |
| Boss | The Broadside | |

Later factions can borrow a few: a Shield in front of goblins would be nasty.

## Their shots

All enemy shots stay red, as agreed in `art/PROMPT.md`. Raiders change the **shape** so you can tell what is coming:

| Shape | Used by | Size | Reads as |
|---|---|---|---|
| Slug | Gunhand, Shield, Spinner, boss ring | normal | the usual red plasma |
| Pellet | Scatter, Lobber's ring | 0.7 | a small round ball, no tail |
| Lance | Longshot | 1.4 long | a thin bright needle |
| Shell | Boss cannon, Lobber | 2 | a big ball with a dark ring round its core |

`assets/factions/raiders/raider_shots/` draws all four in one go from a MultiMesh, so it can go straight into `scripts/bullets.gd`. See "For the game thread" below.

## For the game thread

| Raider | Scene, in `assets/factions/raiders/` | `muzzle` for `character_visual.gd` | Moving parts besides the walking joints |
|---|---|---|---|
| Gunhand | `gunhand/gunhand.tscn` | (0.14, 0.2, -1.12) | none |
| Scatter | `scatter/scatter.tscn` | (0.1, 0.2, -0.82) | none |
| Shield | `shield/shield.tscn` | (0.42, 0.2, -1.06) | `Plate`: drop or remove it on death |
| Longshot | `longshot/longshot.tscn` | (0.12, 0.2, -1.8) | none |
| Lobber | `lobber/lobber.tscn` | none, the mortar points up | `Tube`: slide it down to recoil |
| Spinner | `spinner/spinner.tscn` | (0.2, -0.104, -1.1) | `Barrels`: turn about its long axis while firing |
| The Broadside | `broadside/broadside.tscn` | see right | `Ring` (turns; holds `Muzzle1` to `Muzzle6`), `Cannons` (turns; holds `MuzzleL`, `MuzzleR`), `Captain` (can be removed), `Engine` (weak spot, at the back) |

- The six walkers have the joints `scripts/character_visual.gd` looks for: `*Hips`, `*Torso`, `*Head`, `*LThigh`, `*LShin`, `*RThigh`, `*RShin`. They can use it the way the Guard does.
- Look muzzles up with a star, such as `*Muzzle*`: some are called `Muzzle_002` in the file.
- The Broadside is 3.6 x 4.6 m, too wide to pass between some cover and the walls. I suggest it flattens the cover it drives into, which also takes away hiding places as the fight goes on.
- The Shield needs its plate to bounce bullets, which is new: a moving box on the wall layer in front of it would do that.
- The arena is `assets/factions/raiders/arena/arena.tscn`, built to the shared layout. Its cover is where the plain arena's is.
- `raider_shots/raider_shots.tscn` draws every shot from one MultiMesh. The instance colour is the bullet's colour. The first custom number is the shape (0 slug, 1 pellet, 2 lance, 3 shell) and the second is any number, so that they don't all flicker together.
