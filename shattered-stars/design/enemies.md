# Enemies

Ten enemy types, introduced over five sectors. This is a design proposal. Only the Clawer and Rifleman exist in the game so far, as Forge's chaser and shooter.

**The idea behind the roster:** walls and other enemies are the player's best weapons. Most types either make a straight shot less useful, or become a danger to their own side when handled well.

## At a glance

Distances are in metres and times in seconds. For comparison, the player has 10 health, moves at 7, and fires a 1-damage shot every 0.22 seconds.

| Enemy | First sector | Job | Health | Speed | Damage | Attack timing |
|---|---|---|---|---|---|---|
| Clawer | 1 | Pushes you out of position | 3 | 3.5 | 2 | Swipe every 0.8 |
| Rifleman | 1 | Steady direct fire | 3 | 3.5 | 2 | 1 shot every 1.95 |
| Skitter | 1 | Fast pack | 1 | 5.5 | 1 | Bite every 0.8 |
| Brute | 2 | Charges, smashes the group apart | 16 | 2.5, charge 11 | 4 | Charge every 4 |
| Bulwark | 2 | Reflects your shots | 6 | 2.0 | 2 | Shove every 1.5 |
| Burster | 2 | Walking bomb | 4 | 3.0 | 1 per bullet | 8 bullets, once |
| Bank Gunner | 3 | Hits you behind cover | 4 | 3.0 | 2 | 1 shot every 2.8 |
| Sentry | 3 | Fills the room with slow shots | 8 | 2.0 | 1 per bullet | 8 bullets every 3.3 |
| Stalker | 4 | Dodges direct aim | 4 | 6.0 | 2 | Swipe every 1.0 |
| Amplifier | 5 | Gives enemy shots extra bounces | 10 | 2.0 | none | Always on |

- Clawer and Rifleman use Forge's current numbers. The rest are starting guesses to tune by playing.
- Attack timing includes the warning before each attack.
- Rooms get harder through new types and combinations, not by adding health to old types.
- **Assumption:** the number of sectors isn't settled, so I used five. With a different number, keep the order and spread it out.

## Rules for every enemy

- **Warn first.** Every attack has a visible warning of at least 0.35 seconds, and a sound.
- **No shots from off screen.** Ranged enemies walk into view before they fire.
- **At most three ranged enemies warm up at once.** The others keep moving. This keeps a room of 20 fair.
- **Arrive in groups.** About 8 to 10 at the start, then one or two more groups through the doors. All 25 at once would crowd the room.
- **Enemies don't avoid each other's fire.** Tricking them into crossfire is the point. A Rifleman's shot does 2 damage, so two of them kill a Clawer.
- **Shape before colour.** Each type needs its own outline from above. All use red and orange, following `assets/STYLE.md`.

## The enemies

### 1. Clawer (sector 1)

- **Look:** Palette's clawed creature.
- **Movement:** straight at you, sliding around cover.
- **Attack:** a swipe within 1.3 m. It should gain a 0.35-second raised-claw warning; the current chaser hits instantly.
- **Bouncing bullets:** ignores them, so it walks into your bounced shots and Rifleman fire.
- **Weak point:** predictable path. Lead it between you and a gunman.
- **Works with:** everything. It makes you move while others shoot.

### 2. Rifleman (sector 1)

- **Look:** Palette's enemy gunman.
- **Movement:** stays about 7 m away, and closes in when it can't see you.
- **Attack:** stops for 0.35 seconds, then fires one shot at speed 9 that bounces once.
- **Bouncing bullets:** its missed shots come back off the wall behind you.
- **Weak point:** stands still to fire, and can't hit you behind cover. Bank a shot around the corner.
- **Works with:** Clawers in front, which also block its shots.

### 3. Skitter (sector 1)

- **Look:** a small version of Rival's red walking machine, about 0.6 m across.
- **Movement:** packs of 3 to 6, weaving from side to side as they run.
- **Attack:** a bite within 1 m.
- **Bouncing bullets:** any hit kills one. A pack near a wall is a good target for wild bounces.
- **Weak point:** 1 health, and the pack bunches up in doorways.
- **Works with:** Bursters, which can wipe out the whole pack, and Bulwarks, which hide it.

### 4. Brute (sector 2)

- **Look:** Palette's horned brute, about 2 m across.
- **Movement:** walks slowly, then charges in a straight line.
- **Attack:** lowers its horns for 0.8 seconds, locks its direction, then charges at speed 11. The charge does 4 damage to anything it hits, including enemies.
- **Bouncing bullets:** its body stops shots, so you can use it as moving cover.
- **Weak point:** hitting a wall or cover stuns it for 1.5 seconds, and it takes double damage while stunned.
- **Works with:** crowds. Leading it through its own side is the reward. Use one per room, two at most.

### 5. Bulwark (sector 2)

- **Look:** a heavy trooper behind a flat shield about 1.6 m wide.
- **Movement:** advances slowly and turns slowly, about 90 degrees a second.
- **Attack:** a shield shove within 1.5 m.
- **Bouncing bullets:** its shield is a moving wall. Your shots bounce off it, and can then hurt you. Enemy shots bounce off it too.
- **Weak point:** no protection at the sides or back. Bank a shot behind it, or run round it.
- **Works with:** Riflemen behind it. With a careful angle, its shield becomes your bank shot.

### 6. Burster (sector 2)

- **Look:** a swollen creature with a glowing sac, easy to spot at a glance.
- **Movement:** walks towards you and stops 2.5 m away.
- **Attack:** when killed, or when it gets that close, it swells for 0.6 seconds. Then it fires 8 bullets in a ring at speed 7, each bouncing once.
- **Bouncing bullets:** any bullet can set it off, so Bursters can set off one another.
- **Weak point:** kill it early, from far away, among its friends.
- **Works with:** Skitters and Clawers. Use up to three, spread out.

### 7. Bank Gunner (sector 3)

- **Look:** a gunman with a long angled barrel and a bright visor.
- **Movement:** stays 8 to 10 m away and moves sideways between shots.
- **Attack:** bounces a shot off a wall to hit you behind cover. A thin red line shows the whole path, including the bounce, for 0.6 seconds. The aim is fixed once the line appears, so moving always beats it.
- **Bouncing bullets:** uses the same trick as you, and teaches it by showing the path. If no bank shot is open, it fires directly.
- **Weak point:** stands still during the warning, and its line can be made to cross other enemies.
- **Works with:** Clawers, which stop you waiting out the shot. This is the enemy that ends hiding behind one crate.

### 8. Sentry (sector 3)

- **Look:** Rival's flying machine, recoloured from violet to red and orange.
- **Movement:** drifts slowly and flies over cover.
- **Attack:** stops for 0.5 seconds, then fires a ring of 8 slow bullets at speed 6. Each ring is turned slightly from the last. These bullets don't bounce.
- **Bouncing bullets:** its rings hit its own side as easily as you.
- **Weak point:** slow and large, and it stops to fire. Cover blocks its shots.
- **Works with:** fast melee enemies. Use one in sector 3, and up to three later.

### 9. Stalker (sector 4)

- **Look:** a lean, dark clawed creature with a bright orange spine.
- **Movement:** circles at 6 m. If you aim within about 12 degrees of it, it sidesteps.
- **Attack:** when you aim elsewhere, it crouches for 0.4 seconds, then dashes in and swipes.
- **Bouncing bullets:** it watches your gun, not your bullets. It never sees a bounced shot coming.
- **Weak point:** bank shots, and the 0.8 seconds after its swipe when it stands still.
- **Works with:** anything that holds your attention. Use up to five.

### 10. Amplifier (sector 5)

- **Look:** a walking coil with a tall glowing core.
- **Movement:** keeps away from you, behind other enemies.
- **Attack:** none. While it lives, every enemy shot fired gets two extra bounces, up to three in all. It pulses with each shot, so the cause is clear.
- **Bouncing bullets:** makes the whole room more dangerous, for enemies as well.
- **Weak point:** slow and unarmed. Kill it first, or leave it alive and let the crossfire work for you.
- **Works with:** Riflemen and Sentries. Only one per room.

## Example rooms

Health is the total for the room. Live bullets are high estimates, including about 23 from the player.

| Room | Sector | Enemies | Count | Health | Live bullets |
|---|---|---|---|---|---|
| Swarm | 1 | 6 Clawers, 4 Riflemen, 6 Skitters | 16 | 36 | 31 |
| Shield line | 2 | 6 Clawers, 5 Riflemen, 2 Bulwarks, 2 Bursters, 3 Skitters | 18 | 56 | 33, plus 16 from Bursters |
| Bull ring | 2 | 1 Brute, 6 Clawers, 3 Bursters, 6 Skitters | 16 | 52 | 23, plus 24 from Bursters |
| No safe cover | 3 | 3 Bank Gunners, 1 Sentry, 4 Riflemen, 6 Clawers, 4 Skitters | 18 | 54 | 44 |
| Look behind you | 4 | 5 Stalkers, 2 Bulwarks, 5 Riflemen, 2 Bursters, 6 Skitters | 20 | 61 | 33, plus 16 from Bursters |
| Amplified | 5 | 1 Amplifier, 3 Sentries, 2 Bank Gunners, 6 Riflemen, 1 Brute, 6 Clawers, 4 Skitters | 23 | 98 | 78 |

- The starting gun does about 4.5 damage a second if every shot hits. The first room needs at least 8 seconds of perfect fire, and the last about 22. Upgrades and crossfire should keep later rooms from dragging.
- Forge's current rooms are up to 24 x 16 m. Rooms with 15 or more enemies probably need about 28 x 20 m.
- Introduce each new type in a small room with one or two of them before mixing it in.

## Performance

**The roster fits easily.** Even the heaviest example has about 80 live bullets, so most of the 500 is left for player upgrades.

I timed Forge's current code in a scratch copy, on this M4 Mac without graphics. One frame at 60 frames per second is 16.7 ms.

| Enemies | Bullets | Bullet code | Enemy code |
|---|---|---|---|
| 25 | 100 | 0.8 ms | 0.2 ms |
| 25 | 250 | 2.1 ms | 0.2 ms |
| 25 | 500 | 4.3 ms | 0.2 ms |
| 0 | 500 | 0.6 ms | 0 |

Enemy behaviour is cheap. Most of the bullet cost is every bullet checking every enemy. That is fine at 100 bullets, but 500 could be too slow on the Deck or in a browser, which I haven't measured. Before upgrades add many bullets, it would help to have each bullet check only nearby enemies.

To keep behaviour cheap:

- Check line of sight about 5 times a second, at different moments for different enemies.
- Move straight at the target and slide along cover. If stuck for 0.3 seconds, sidestep for half a second. No route finding.
- The Bank Gunner reflects your position across each of the four outer walls and aims at the reflection. That is at most 8 ray checks, once per shot.
- The Stalker compares one angle per frame and never looks at bullets.
- The Amplifier changes one number when a shot is fired.

## Suggestions for Forge

Three to prototype first, each in its own test room with a few Clawers and Riflemen:

1. **Bank Gunner.** Does being hit behind cover feel fair when the path is shown?
2. **Bulwark.** Is bouncing shots around a shield satisfying or annoying?
3. **Burster.** Does setting off crowds make crossfire a real tactic?

If those three aren't fun, the Stalker and Amplifier probably won't be either, since they lean on the same ideas.

What the current code would need:

| For | Change |
|---|---|
| Bulwark | A collision layer for shields that bullets and the aim line both check. Using the wall layer would also block movement. Keep the shield about 0.9 m in front, outside the body's hit circle. |
| Burster | A delay between dying and being removed, so it can swell and fire. |
| Brute, Skitter | A hit size for each type. `HIT_RADIUS` in `scripts/enemy.gd` is one fixed value for all. |
| Amplifier | A bonus-bounce setting on `scripts/bullets.gd` for enemy shots. |
| Bank Gunner | Nothing in the bullet code. It needs the room size and a warning line, and must allow for bullets turning 0.12 m before the wall. |

An enemy's own shot can already hurt it after a bounce, just like yours. I'd keep that.

## Not covered

- **Bosses.** Worth deciding separately whether each sector ends with one.
- **Snipers and healers.** Snipers overlap with the Bank Gunner, and healers make fights longer without using bounces.
- **Multiplayer.** Enemies already target the nearest player. The Stalker would need to watch every player's aim.
