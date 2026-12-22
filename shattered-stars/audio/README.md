# Audio

Effects are mono 16-bit WAV at 44.1 kHz. The ambient loop is stereo OGG. A short room echo is baked into the effects, because Godot's web build plays no audio effects by default.

| Event | Files (`sfx/`) | Sound |
|---|---|---|
| Player shoots | `player_shot_1` to `_3` | Short falling zap, kept quiet because it repeats 4 or 5 times a second |
| Bullet bounces | `bullet_bounce_1` to `_4` | Metallic ping |
| Bullet becomes dangerous to you | `bullet_arm` | Rising double buzz |
| Player is hit | `player_hit` | Heavy thud and falling alarm, the loudest sound |
| Enemy is hit | `enemy_hit_1` to `_3` | Dull metal dent |
| Enemy dies | `enemy_death_1`, `_2` | Growl, burst, falling scraps |
| Pickup | `pickup` | Two quick rising notes |
| Upgrade chosen | `upgrade` | Longer rising chord |
| Enemy shoots | `enemy_shot_1` to `_3` | Rough bark, lower than yours |
| Enemy is about to shoot or charge | `enemy_warn` | Whine winding up |
| Boss dies | `boss_death` | Small bursts, then a big one |
| Bomb is about to go off | `bomb_fuse` | Five rising beeps, in step with its flashes |
| Bomb goes off, or cover is smashed | `bomb_blast_1`, `_2` | Deep burst |
| Player dies | `player_death` | Thud, then everything running down |
| Ability is ready again | `ability_ready` | Two soft notes |
| Ability is used | `ability_shield`, `ability_warp`, `ability_pulse` | Hum swelling; sucked in and out; push outwards |
| Wave starts | `wave_start` | Two blasts of a ship's horn |
| Wave is cleared | `wave_clear` | Three rising notes |
| Last wave is cleared | `win` | A longer version of that |

Not used yet: `door_lock` and `door_unlock`, from when the game had rooms, and the ambient loop.

`ambient/ambient_station.ogg` is a 24-second station hum with a few distant clanks.

## In the game

`scripts/sounds.gd` plays everything. From any script: `Sounds.play("enemy_warn")`. A second number changes the pitch: `Sounds.play("bomb_blast", 0.8)` is deeper.

**These happen by themselves, for every enemy and gun:** a bullet being fired or bouncing (`scripts/bullets.gd`), an enemy being hit or killed (`scripts/enemy.gd`, deeper for bigger ones), and a bomb's beeps and blast (`scripts/bomb.gd`). Bigger bullets sound deeper.

**These need a line:** an enemy's warning before it attacks, unless it calls `_start_warning()`, which makes the sound. Also a new ability, in its `_use()`, and anything that isn't a bullet, such as a shell landing.

**To add a sound:** put the file in `sfx/` (or add it to the script below), then add a line to `ALL` in `scripts/sounds.gd`, which explains the settings. The smoke test catches a misspelt name.

- **Many at once:** each sound has a most that can play together, and a gap before it can play again. One that repeats quickly also gets quieter, so call it as often as it happens.
- **Levels are already balanced** between the files. Change the loudness of one in the script below.
- **Volume and mute** are on the pause screen and are remembered between games.
- **Avoid `AudioStreamRandomizer`:** in Godot 4.8 it can't use the web build's low-latency playback.
- **The loop:** its `.import` file turns looping on, so keep it with the OGG.

## Rebuilding

Edit `source/build_audio.py`, not the sound files: the script overwrites them. Godot ignores `source/`. From the project folder, with or without the names of the ones to make:

```bash
uv run audio/source/build_audio.py bomb_fuse win
```

`source/preview_mix.wav` is a 14-second mock fight for checking the balance by ear.
