class_name Music
extends Node
## Plays the songs one after another, on the title screen and in the game.
## It is loaded with the game and stays when the scene changes, so a song is never cut off.
## The volume and mute in scripts/sounds.gd cover the music as well.

const FILE := "res://audio/music/%s.ogg"
const SAVED := "user://music.cfg"
## How loud every song is at full volume, in LUFS. The warning before an enemy attacks is about
## -26, and the music starts out 8 below that so it never hides one.
const LOUDEST := -28.0

## `loudness` is measured from the file, so that all of them can be played equally loud:
##   ffmpeg -i song.ogg -af ebur128 -f null -
## The credits screen lists these. A new one needs its author and licence there and in
## audio/CREDITS.md.
const ALL: Array[Dictionary] = [
	{"file": "a_night_of_dizzy_spells", "title": "A Night Of Dizzy Spells", "loudness": -12.2},
	{"file": "underclocked", "title": "Underclocked (underunderclocked mix)", "loudness": -13.9},
	{"file": "chibi_ninja", "title": "Chibi Ninja", "loudness": -14.7},
	{"file": "all_of_us", "title": "All of Us", "loudness": -16.2},
	{"file": "come_and_find_me", "title": "Come and Find Me", "loudness": -15.4},
	{"file": "searching", "title": "Searching", "loudness": -13.4},
]

## From 0, which is off, to 1. Kept between games. Change it with set_volume().
static var volume := 0.7
static var _playing: Music

var _song := 0
var _player := AudioStreamPlayer.new()


static func set_volume(to: float) -> void:
	volume = clampf(to, 0.0, 1.0)
	if _playing != null:
		_playing._apply()
	# Tests run without a display, and must not touch the player's own settings.
	if DisplayServer.get_name() != "headless":
		var file := ConfigFile.new()
		file.set_value("music", "volume", volume)
		file.save(SAVED)


func _enter_tree() -> void:
	_playing = self


func _exit_tree() -> void:
	_playing = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # so it carries on while paused
	var file := ConfigFile.new()
	if DisplayServer.get_name() != "headless" and file.load(SAVED) == OK:
		volume = clampf(file.get_value("music", "volume", volume), 0.0, 1.0)
	# Browsers would otherwise unpack a whole song into memory before playing it.
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_player.finished.connect(func() -> void: _play(_song + 1))
	add_child(_player)
	_play(randi_range(0, ALL.size() - 1)) # so a short game doesn't always have the same one


func _play(song: int) -> void:
	_song = wrapi(song, 0, ALL.size())
	_player.stream = load(FILE % ALL[_song].file)
	_player.play()
	_apply()


func _apply() -> void:
	_player.stream_paused = volume == 0.0
	# Squared, because that is closer to how loud it seems.
	_player.volume_db = LOUDEST - ALL[_song].loudness + linear_to_db(maxf(volume * volume, 0.0001))
