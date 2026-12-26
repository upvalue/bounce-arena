class_name Sounds
extends Node
## Plays every sound. From anywhere:  Sounds.play("bomb_fuse")
## Every gun's shots and every enemy's death already make their sounds.
## The files are in audio/sfx/. To add one, put it there and add a line to ALL.
## It is loaded with the game and stays when the scene changes, so nothing is cut off.

const FILE := "res://audio/sfx/%s.wav"
const SAVED := "user://sound.cfg"
## Each repeat in quick succession is this much quieter, down to QUIETEST. In decibels.
const QUIETER := 1.5
const QUIETEST := -12.0
## Repeats a second that count as normal, and don't get quieter.
const CALM := 4.0

## Few on purpose: each one warns of something, or makes a shot or a kill feel solid. Bounces,
## hits, enemies' shots, menus and waves are silent. Phil asked for this, so check before adding.
## `versions`: how many files there are, ending in _1, _2 and so on. One is picked at random.
## `most`: how many can be heard at once. After that, a new one replaces the oldest.
## `gap`: seconds before it can play again. Any sooner is skipped, so ten at once sound like one.
## `level`: louder or quieter than the file, in decibels.
const ALL: Dictionary[String, Dictionary] = {
	"player_shot": {"versions": 3, "most": 3, "gap": 0.05, "level": -6.0},
	"player_hit": {"most": 2, "gap": 0.1, "level": -3.0},
	"player_death": {"level": -3.0},
	"enemy_warn": {"most": 2, "gap": 0.15, "level": -2.0},
	"enemy_death": {"versions": 2, "most": 3, "gap": 0.08, "level": -5.0},
	"boss_death": {"level": -3.0},
	"bomb_fuse": {"most": 2, "gap": 0.15, "level": -2.0},
	"bomb_blast": {"versions": 2, "most": 3, "gap": 0.08, "level": -5.0},
}

## From 0 to 1. Kept between games, like `muted`. Change them with set_volume() and set_muted().
static var volume := 0.7
static var muted := false
static var _playing: Sounds


class Sound:
	var streams: Array[AudioStream] = []
	var players: Array[AudioStreamPlayer] = []
	var next := 0
	var gap := 0.0
	var level := 0.0
	var last := -1000.0
	## Goes up with each one played and drains away at CALM a second.
	var busy := 0.0


var _sounds: Dictionary[String, Sound] = {}


## `pitch` above 1 is higher and shorter, below 1 is deeper and longer.
static func play(id: String, pitch := 1.0) -> void:
	if _playing != null:
		_playing._play(id, pitch)


static func set_volume(to: float) -> void:
	volume = clampf(to, 0.0, 1.0)
	_apply()
	_save()


static func set_muted(to: bool) -> void:
	muted = to
	_apply()
	_save()


static func _apply() -> void:
	# Squared, because that is closer to how loud it seems.
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume * volume, 0.0001)))
	AudioServer.set_bus_mute(0, muted or volume == 0.0)


## Tests run without a display, and must not touch the player's own settings.
static func _keeps_settings() -> bool:
	return DisplayServer.get_name() != "headless"


static func _save() -> void:
	if not _keeps_settings():
		return
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("sound", "muted", muted)
	file.save(SAVED)


func _enter_tree() -> void:
	_playing = self


func _exit_tree() -> void:
	_playing = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # so sounds finish while paused
	for id in ALL:
		_sounds[id] = _load(id)
	# Keeps many loud sounds together from crackling. Browsers ignore it.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	var file := ConfigFile.new()
	if _keeps_settings() and file.load(SAVED) == OK:
		volume = clampf(file.get_value("sound", "volume", volume), 0.0, 1.0)
		muted = file.get_value("sound", "muted", muted)
	_apply()


func _load(id: String) -> Sound:
	var settings := ALL[id]
	var sound := Sound.new()
	sound.gap = settings.get("gap", 0.0)
	sound.level = settings.get("level", 0.0)
	var versions: int = settings.get("versions", 0)
	# Not AudioStreamRandomizer, which makes sounds late in browsers.
	for i in maxi(versions, 1):
		sound.streams.append(load(FILE % (id if versions == 0 else "%s_%d" % [id, i + 1])))
	for i in settings.get("most", 1):
		var player := AudioStreamPlayer.new()
		add_child(player)
		sound.players.append(player)
	return sound


func _play(id: String, pitch: float) -> void:
	if not _sounds.has(id):
		push_warning("No sound '%s'. They are listed in scripts/sounds.gd" % id)
		return
	var sound := _sounds[id]
	var now := Time.get_ticks_msec() / 1000.0
	var since := now - sound.last
	if since < sound.gap:
		return
	sound.last = now
	sound.busy = maxf(sound.busy - since * CALM, 0.0)
	var player := sound.players[sound.next]
	sound.next = (sound.next + 1) % sound.players.size()
	player.stream = sound.streams.pick_random()
	player.volume_db = sound.level + maxf(-sound.busy * QUIETER, QUIETEST)
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.play()
	sound.busy += 1.0
