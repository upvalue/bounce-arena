# Aliens: enemy types

The last faction. Proposed by the alien art thread, from Phil's prompt: "Perhaps multiple enemy spawns? e.g. items which
hatch enemies, or enemies that spawn more when destroyed" and "by the end things should be incredibly chaotic". Not agreed
with Phil yet, and every number is a starting guess.

**What this act teaches:** choose what to kill first. The room fills itself up, so shooting whatever is nearest makes it
worse. None of them fire bullets: the bullets in the room are your own, plus any Raiders mixed in.

**Everything comes in threes:** eggs open in three, trines split in three, the boss wears three plates. After one wave the
player should be able to guess what a new alien will do.

| Enemy | Health | Speed | What it does | Beaten by |
|---|---|---|---|---|
| **Hatchling** | 1 | 5 | Runs at you. Bite: 1 damage | Any hit. Bounced shots clear a pack |
| **Egg** | 3 | | Sits for 6 s, pulsing faster, then opens and lets out 3 hatchlings. Killed first, it lets out none | Shooting it in time |
| **Trine** | 6 | 2.5 | Spins towards you. Touch: 1 damage. When killed it comes apart into 3 shards, thrown outwards | Killing it when you have room, or near a wall so the shards bunch up |
| **Shard** | 2 | 4.5 | Runs at you in a curve, so three of them come from three sides. Touch: 1 damage | Backing into a corner so they line up |
| **Brooder** | 12 | 1.5 | Keeps away from you and lays an egg every 4 s (at most 4 of its own at once). When killed, its last 3 eggs spill out and hatch after 3 s | Hunting it down early, then clearing the spill |
| **Spire** | 8 | | Stands on a turret post. Every 5 s it opens for 0.6 s, then lobs an egg to land about 3 m from you. A ring shows where for 0.8 s. The egg hatches after 3 s | Hitting it while it is open: double damage |

## Keeping it fair

- **The most alive at once:** count hatchlings and shards as a third of an enemy each. With the plan's limit of 25, that
  is up to 75 small ones. Try 40 bodies first and raise it. At the limit, eggs wait instead of hatching.
- **A wave has to end:** brooders and spires stop laying after 6 eggs each, so hiding never makes a wave endless.
- **Eggs block nothing.** Everyone can walk through them, but bullets hit them.
- **New arrivals wait:** 0.4 s after hatching or splitting before they move or can hurt you.

## Hiding

From Phil's suggestion: "aliens go temporarily invisible, or release clouds that obscure vision". Which aliens do it, and
all the numbers, are proposals. It makes the act's question harder: you still choose what to kill first, but now you have
to remember where it was.

| Enemy | What it hides |
|---|---|
| **Shard** | When a trine splits, its three shards fade out over 0.4 s and stay hidden for up to 2 s while they curve round you. They are back in full view 0.5 s before they can hurt you |
| **Brooder** | Lets out a cloud of ink the first time it is hit, and another when it dies, which covers the eggs it spills |
| **Matriarch** | Each plate lost lets out a bigger cloud (scale it by 1.5). She fades out inside it for 3 s, moves, then comes back into view 0.8 s before she attacks |

Hatchlings, eggs, trines and spires never hide, so there is always something plain to shoot at. A later extra, if this
works: some spire shots burst into ink instead of landing an egg.

**Keeping it fair**

- **Bullets and the player always show.** Bullets are drawn over the ink. The player pushes it aside and can see about
  2.3 m around themself.
- **Cover stands out of the ink**, so you can still judge a bounce.
- **Ink does no damage.** Goblin poison is olive, lies on the floor and hurts. Ink is dark violet, swirls, and covers things.
- **Clouds last 6 s**, with at most two in the room. A third waits, or replaces the oldest.
- **Hidden aliens can still be hit**, and a hit brings them back into view.
- **What gives them away:** their violet light stays lit, with a thin teal rim and a ripple running along it. They cast no
  shadow. To someone red-green colour blind the light is a faint pale dot, so for them hidden shards are harder to find.
- **Nothing attacks unseen.** Anything hidden, or standing in ink, shows itself 0.5 s before it can hurt you.

**Using the effects**

- **Ink:** `assets/factions/aliens/ink_cloud/ink_cloud.tscn`, about 7 m across. Set these on it with
  `set_instance_shader_parameter`: `grow` 0 to 1 over 0.4 s, `fade` 0 to 1 over the last 1.5 s, `seed` (0 to 1, so two
  clouds differ), and `player_at` (the player's position, **every frame**, or the player cannot see out).
- **Fading out:** put `alien_enemies_cloak.tres` (or `alien_boss_cloak.tres`) in `material_override` on each mesh, then
  move `cloak` from 0 to 1. Clear the override afterwards. `_cloak()` in `art/aliens/scene.gd` does this.
- **To bring an alien out of the ink before it attacks**, raise its `render_priority` above the ink's 5, on its own copy
  of the material. This has not been tried yet.

## Boss: the Matriarch

5 m across with her legs, about 2 minutes. Health: 3 plates of 50, then 100 for the body. Tune it.

- **Three plates** cover her sides. Bullets bounce off a plate and also wear it down. Her head, and the two egg sacs
  between the plates, take normal damage straight away.
- **All the time:** walks slowly towards you and lays an egg from each sac every 5 s.
- **Each plate lost** falls off and becomes two trines, and she gets a little faster. After the first, she also charges
  (0.8 s warning, 2 damage) and is stunned for 1.5 s when she hits a wall.
- **No plates left:** she lays three eggs at a time, and hatchlings already in the room run faster.
- **When she dies** every egg in the room hatches at once. The run ends when those are dead too.

If bullets cannot bounce off an enemy yet, leave that out: the plates just take the damage.

## Waves to try

| Wave | Length | Enemies | New |
|---|---|---|---|
| 1 | 60 s | 12 eggs in four groups of three, 6 hatchlings | Shooting eggs in time |
| 2 | 70 s | 6 trines, 6 eggs | Splitting |
| 3 | 80 s | 3 brooders, 4 trines, 8 hatchlings | Hunting the source |
| 4 | 90 s | 3 spires, 2 brooders, 6 trines | Eggs landing near you |
| 5 | 120 s | The Matriarch | Boss |

**For the last stretch of the game**, mix in the others: raiders firing through a crowd of hatchlings, or a goblin poison
pool with eggs in it. One more idea, which needs no new model: a hatchling that reaches a wrecked robot climbs in and
starts it up again.

## Models

All face -Z with their base at the floor, in `assets/factions/aliens/<name>/<name>.tscn`. Parts that move are separate
nodes with these exact names. They sit below the model's own root, so find them with `find_child("Sac", true, false)`.
`art/aliens/scene.gd` moves every one of them, in `_animate()`, and can be copied from.

| Model | Size | Triangles | Moving parts |
|---|---|---|---|
| `hatchling` | 0.9 m | 400 | None. Bob and rock the whole model |
| `egg` | 0.9 m, 1.2 m tall | 1,000 | `Petal1` to `Petal3` (`rotation.x` from 0 to -1.3 opens them), `Yolk` (scale it to pulse, hide it once open) |
| `shard` | 1.7 m | 350 | None. Bob and rock the whole model |
| `trine` | 2 m | 1,500 | `Core`, `Shard1` to `Shard3`. Spin the whole model. The three are the real `shard` model, so on death put three shards exactly where they are |
| `brooder` | 2 x 2.3 m | 2,500 | `Head`, `Sac` (swell it before laying), `LegsA`, `LegsB` (swing in turn), `Vent` (empty: where the egg appears) |
| `spire` | 2.2 m, 2.2 m tall | 1,600 | `Blade1` to `Blade3` (`rotation.x` to -0.35 opens them), `Throat`, `Muzzle` (empty: where the egg leaves) |
| `matriarch` | 5 m | 6,200 | `Plate1` to `Plate3` (hide or drop them one at a time), `Head`, `SacL`, `SacR`, `LegsA`, `LegsB`, `VentL`, `VentR` (empties) |

Teal shell with a violet-pink inner light belongs to the aliens. The light marks what to shoot: egg, sac, throat, core.

## Arena

`assets/factions/aliens/arena/arena.tscn`, for `"faction": "aliens"`. Three pods and three ridges stand in a ring, at
angles rather than square to the walls, so shots come back differently from the other arenas. The middle and all six turret
posts are clear. The sealed pods on the walls are scenery, but they are good places for a wave to start from.
