# Goblin enemies

Ideas for the goblin waves, for the plan to pick from. Every number is a first guess to tune by playing. They assume
the current arena (22 x 22 m, fixed camera, four blocks of cover) and a player with 10 health.

Phil's brief: "poison, possibly poison the player with specific attacks, leave AoE poison on the ground which makes the
arena more difficult to play in".

**The idea:** robots and raiders fill the air, goblins take away the floor. Poison pushes you out of the safe corner and
into the path of your own ricochets. Where you kill a goblin matters as much as how fast.

## Poison on the ground

There is one kind of pool, in two sizes. Everything that leaves poison uses it, so the player learns one rule.

| | Small pool | Large pool |
| --- | --- | --- |
| Radius that hurts | 1.2 m | 2.4 m |
| Lasts | 6 s | 8 s |
| Left by | Runt, Puffcap pot, Bilger, Chief's trail | Sporeback, Chief's slam |

- **Damage:** 1 when you have stood in poison for 0.4 s, then 1 a second. Overlapping pools do not add up. The short
  grace lets you dash across a small pool.
- **Harmless while it spreads:** a pool takes 0.5 s to reach full size and only then hurts. It fades over its last
  second, and stops hurting when the fade starts.
- **Who it hurts:** the player and other factions. Goblins are immune. Luring robots into poison is a good trick for
  mixed waves.
- **Bullets ignore it.** They fly over at 1.2 m.
- **Limit:** at most 24 small pools' worth of floor (a large one counts as four), about a quarter of the arena. Past
  that, the oldest pool fades early, so there is always somewhere to stand.
- Pools clear at the end of the wave.

## Being poisoned

Only the Bilger's spray and the Chief's breath do this, so it stays special. Poisoned means 1 damage every 1.5 s, three
times, with a green tint on the health display. Being sprayed again restarts it and never stacks. A health pickup cures it.

## The enemies

| Enemy | Health | Speed | Poison | Art |
| --- | --- | --- | --- | --- |
| Runt | 1 | 5.5 m/s | Small pool where it dies | `runt`, new |
| Grunt | 4 | 3 m/s | None | `grunt` |
| Puffcap | 8 | Rooted | Lobs pots that leave small pools | `puffcap`, `spore_pot`, `landing_mark` |
| Bilger | 8 | 2.5 m/s | Sprays a cone that poisons you | `bilger`, `poison_spray`, new |
| Sporeback | 12 | 2 m/s | Large pool where it dies | `sporeback` |
| Chief (boss) | about 2 minutes' worth | 3 m/s, 11 when charging | All of it | `chief`, new |

**Runt.** The swarm enemy, in groups of 6 to 12. It runs straight at you with a pot of spores on its back. The pot bursts
when it reaches you (1 damage) or when it is shot, and leaves a small pool either way. Shoot them early and far away, or
you pave your own floor with poison.

**Grunt.** The ordinary gunman. Stops, raises the blunderbuss for 0.5 s, fires two badly aimed shots that bounce once, and
moves on. No poison, which gives the wave something to shoot without a cost.

**Puffcap.** The turret. Every 3 s it lobs a pot at where you are standing. The landing spot is marked for 0.8 s, then the
pot bursts into a small pool. Standing still behind cover is what it punishes. The pot flies over cover and cannot be shot.

**Bilger.** A goblin with a tank on its back and a hose. It walks to within 4 m, plants its feet and shakes for 0.6 s, then
sweeps a 4 m cone for 1 s. The spray does no damage itself but poisons you. **The tank is the weak spot:** a hit from
behind does triple damage and leaves a small pool. Bounced shots reach the tank while it faces you, so this enemy rewards
bouncing without requiring it.

**Sporeback.** Slow and tough, claws for 2. Leaves a large pool where it dies. Leave it alive and it herds you; kill it in
the wrong place and you lose that ground for 8 s.

## Boss: the Chief

A goblin about 3 m tall in ship plating, with a bubbling cauldron strapped to its back. About 2 minutes. The front plating
takes half damage; the back takes full damage, so bounced bullets are worth more. Tune its health to hit two minutes with
the guns players have by then. The plan's 140 is a fair start.

1. **Full to two thirds. Charges.** Aims for 0.8 s, then charges in a straight line, leaving a trail of small pools.
   Hitting a wall or cover stuns it for 2.5 s, facing away from the wall, and stunned it takes double damage. Teaches
   the player to bait it into a wall. Runts arrive in fours.
2. **Two thirds to one third. The cauldron.** Adds a slam: jumps on the spot and throws six pots in a ring around itself,
   with gaps between them to stand in. Then breathes a poison cone, as the Bilger does but 6 m long. Two Puffcaps grow
   in opposite corners.
3. **The last third. Cracked open.** The cauldron splits (hide the part named `Lid`) and the Chief leaks a small pool every
   1.5 s wherever it goes. Charges come in pairs, the second aimed after the first. Grunts arrive in threes.

The floor limit matters most here. Without it, stage 3 becomes unwinnable.

When it dies all pools vanish at once, and any goblins left run for the walls or drop.

## Models and moving parts

Everything is `assets/factions/goblins/<name>/<name>.tscn`. The poison effects are still being finished; their names will not change.

| Model | Status | Height | Parts code can move |
| --- | --- | --- | --- |
| `grunt` | Ready | 1.4 m | Walker joints without arms; `Blunderbuss` is fixed to `Torso` |
| `sporeback` | Ready | 1.7 m | Walker joints with arms |
| `puffcap` | Ready | 1.7 m | `Head` turns, `Stator` stays |
| `runt` | Ready | 0.9 m | Walker joints with arms |
| `bilger` | Ready | 1.5 m | Walker joints without arms; `Tank` under `Torso`; the hose is `Sprayer`, fixed to `Torso` |
| `chief` | Ready | 3 m | Walker joints with arms; `Cauldron` under `Torso`, `Lid` on it (hide it for stage 3) |
| `spore_pot` | Ready | 0.45 m | None; its origin is its middle, so spin the whole pot |
| `poison_pool` | Being made | Flat | Shader values `grow`, `fade` and `seed`, 0 to 1. Radius 1.2 m; use scale 2 for the large pool |
| `landing_mark` | Being made | Flat | Shader value `progress`, 0 to 1. Radius 1.2 m |
| `poison_spray` | Being made | 4 m long | Shader value `strength`, 0 to 1. Starts at the nozzle, points to -Z |
| `spore_cloud` | Ready | 3 m wide | None. Mist to add over a fresh large pool |

Walker joints are the ones `scripts/character_visual.gd` looks for: `Hips`, `Torso`, `Head`, `LThigh`, `RThigh`, `LShin`,
`RShin`, and for arms `UpperArm`, `UpperArm_001`, `Forearm`, `Forearm_001`.

The goblin look of the arena is `assets/factions/goblins/arena/arena.tscn`.

## How the waves could grow

Each wave adds one thing. Keep to the plan's limit of about 25 alive.

| Goblin wave | Adds | Example |
| --- | --- | --- |
| 1 | Runts and pools | 18 Runts in three groups, 6 Grunts |
| 2 | Sporebacks | 12 Grunts, 4 Sporebacks, 10 Runts |
| 3 | Puffcaps | 3 Puffcaps, 14 Grunts, 12 Runts |
| 4 | Bilgers, everything together | 4 Bilgers, 4 Sporebacks, 2 Puffcaps, 24 Runts |
| Boss | The Chief | Chief, with Runts, Grunts and Puffcaps by stage |

Later, in mixed waves, Runts and Puffcaps give the most trouble for the least effort: pools under a room already full of
other factions' bullets.

## If time is short

Build in this order: pools, Runt, Sporeback, Grunt, Puffcap, Chief stage 1, Bilger, Chief stages 2 and 3. The Runt is close
to the existing `chaser.gd`, the Grunt to `shooter.gd` and the Puffcap to `turret.gd`.
