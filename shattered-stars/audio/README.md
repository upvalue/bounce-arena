# Audio

Effects are mono 16-bit WAV at 44.1 kHz. The ambient loop is stereo OGG. A short room echo is baked into the effects, because Godot's web build plays no audio effects by default.

| Event | Files (`sfx/`) | Sound |
|---|---|---|
| Player shoots | `player_shot_1` to `_3` | Short falling zap, kept quiet because it repeats 7 times a second |
| Bullet bounces | `bullet_bounce_1` to `_4` | Metallic ping |
| Bullet becomes dangerous to you | `bullet_arm` | Rising double buzz |
| Player is hit | `player_hit` | Heavy thud and falling alarm, the loudest sound |
| Enemy is hit | `enemy_hit_1` to `_3` | Dull metal dent |
| Enemy dies | `enemy_death_1`, `_2` | Growl, burst, falling scraps |
| Door locks | `door_lock` | Slide, clunk, two falling notes |
| Door unlocks | `door_unlock` | Clunk, slide, two rising notes |
| Pickup | `pickup` | Two quick rising notes |
| Upgrade | `upgrade` | Longer rising chord |

`ambient/ambient_station.ogg` is a 24-second station hum with a few distant clanks.

## Using them in Godot

- **Levels are already balanced.** Start every player at 0 dB.
- **First bounce:** play a `bullet_bounce` and `bullet_arm` at the same moment. The buzz starts just after the ping. Later bounces play only the ping.
- **Variations:** pick a random file in code and set `pitch_scale` to between 0.95 and 1.05. Avoid `AudioStreamRandomizer`: in Godot 4.8 it can't use the web build's low-latency playback.
- **Sounds that outlive their node:** bullets and enemies call `queue_free()`, which cuts off a sound player that is their child. Put the player somewhere that stays.
- **Many sounds at once:** cap `max_polyphony` at about 4 for shots and 6 for bounces.
- **The loop:** its `.import` file turns looping on, so keep it with the OGG.

## Rebuilding

Edit `source/build_audio.py`, not the sound files: the script overwrites them. Godot ignores `source/`. From the project folder:

```bash
uv run audio/source/build_audio.py
```

`source/preview_mix.wav` is a 14-second mock fight for checking the balance by ear.
