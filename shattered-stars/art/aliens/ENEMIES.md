# Aliens: enemy types

The last faction. Proposed by the alien art thread, from Phil's prompt: "Perhaps multiple enemy spawns? e.g. items which
hatch enemies, or enemies that spawn more when destroyed" and "by the end things should be incredibly chaotic". Not agreed
with Phil yet, and every number is a starting guess.

**Built.** The scripts are in `scripts/aliens/`, the scenes in `scenes/enemies/` and `scenes/aliens/`, and
`tests/aliens_test.gd` checks them. Those hold the real numbers. Health is much higher than first planned: by this act the
player has 15 or more upgrades, and the first version died as fast as it arrived.

**Made much easier on 2026-12-22**, after Phil found the act "unmanageably hard". It is now waves 13 to 16: eggs first, then
splitting, then hiding, laying and Spires together, then the boss. The numbers below are from before that. Eggs now hold
two, a broken plate becomes one trine, and at most 18 to 26 are alive at once. `scenes/enemies/` and `content/waves.gd`
have the current numbers.

**What this act teaches:** choose what to kill first. The room fills itself up, so shooting whatever is nearest makes it
worse. None of them fire bullets: the bullets in the room are your own, plus any Raiders mixed in.

**Everything comes in threes:** eggs open in three, trines split in three, the boss wears three plates. After one wave the
player should be able to guess what a new alien will do.

| Enemy | Health | Speed | What it does | Beaten by |
|---|---|---|---|---|
| **Hatchling** | 5 | 5 | Runs at you. Bite: 1 damage | Any hit. Bounced shots clear a pack |
| **Egg** | 25 | | Sits for 6 s, pulsing faster, then opens and lets out 3 hatchlings. Killed first, it lets out none | Shooting it in time |
| **Trine** | 55 | 2.5 | Spins towards you. Touch: 1 damage. When killed it comes apart into 3 shards, thrown outwards | Killing it when you have room, or near a wall so the shards bunch up |
| **Shard** | 14 | 4.5 | Runs at you in a curve, so three of them come from three sides. Touch: 1 damage | Backing into a corner so they line up |
| **Brooder** | 110 | 1.5 | Keeps away from you and lays an egg every 4 s (at most 4 of its own at once). When killed, its last 3 eggs spill out and hatch after 3 s | Hunting it down early, then clearing the spill |
| **Spire** | 90 | | Stands on a turret post. Every 5 s it opens for 0.6 s, then lobs an egg to land about 3 m from you. A ring shows where for 0.8 s. The egg hatches after 3 s | Hitting it while it is open: double damage |

## Keeping it fair

- **The most alive at once:** 45, set by each wave. At the limit, eggs wait instead of hatching. Only a splitting trine can
  go over it. 60 ran smoothly on a desktop, but nobody has tried it on a Steam Deck.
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
| **Matriarch** | Each plate lost lets out a bigger cloud (scale it by 1.5). She fades out for 3 s and slips away, then comes back into view, and never charges until she has |

Hatchlings, eggs, trines and spires never hide, so there is always something plain to shoot at. A later extra, if this
works: some spire shots burst into ink instead of landing an egg.

**Keeping it fair**

- **Bullets and the player always show.** Bullets are drawn over the ink. The player pushes it aside and can see about
  3 m around themself.
- **Cover stands out of the ink**, so you can still judge a bounce.
- **Ink does no damage.** Goblin poison is olive, lies on the floor and hurts. Ink is dark violet, swirls, and covers things.
- **Clouds last 6 s**, with at most two in the room. A third makes the oldest fade.
- **A hidden boss can always be found.** Phil lost the Matriarch completely when ink was drawn over her, so she is drawn
  on top of it, with a strong outline (`outline` and `shows_through_ink` in her `Hiding` node).
- **Hidden aliens can still be hit**, and a hit brings them back into view.
- **What gives them away:** their violet light stays lit, with a thin teal rim and a ripple running along it. They cast no
  shadow. To someone red-green colour blind the light is a faint pale dot, so for them hidden shards are harder to find.
- **Nothing bites unseen.** A hidden alien comes back into view within 3.5 m of you, and must have been in view for 0.5 s
  before it can bite. Gunmen from other acts can still fire from inside ink, but their bullets show.

**Changing who hides**

Hiding is a node called `Hiding` in an enemy's scene, with the script `scripts/aliens/hiding.gd`. Delete it and that alien
stops hiding. Copy it to another alien and that one starts. Its settings say how long it fades out for and how big its
clouds are. The ink itself is `scripts/aliens/ink_cloud.gd`.

## Boss: the Matriarch

5 m across with her legs, about 2 minutes. 11,000 health, and three plates of 700.

- **Three plates** cover her sides. Bullets bounce off a plate and also wear it down. Her head, and the two egg sacs
  between the plates, take normal damage straight away.
- **All the time:** walks slowly towards you and lays an egg from each sac every 3.5 s. A pack of 8 hatchlings runs in from
  the walls every 8 s, with 3 more in it for each plate she has lost. No pack comes while 12 others are alive.
- **Each plate lost** becomes three trines and a cloud of ink, she slips away unseen, and she gets a little faster. One
  comes off when it is worn down, and also at each quarter of her health. After the first, she charges too (0.8 s warning,
  2 damage) and is stunned for 1.5 s when she hits something.
- **No plates left:** she lays three eggs at a time, their hatchlings run faster, and she charges twice in a row.
- **When she dies** everything else dies with her.
- **She can lose at most 250 health a second**, however strong the gun. The best guns do ten times what the weakest do,
  and without this the fight could be over in ten seconds. A computer player needs 45 to 115 seconds.

## Waves

They are in `content/waves.gd`. With a computer player and random upgrades each takes about a third to a half of its target
time, as the robot waves did.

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
