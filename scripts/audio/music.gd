extends AudioStreamPlayer
# Plays the chosen song on every screen and remembers the sound settings (this is the "Music" autoload).
# To add a song, drop a .wav, .ogg or .mp3 into the songs folder: its file name becomes its title.

const FOLDER := "res://songs/"
const DEFAULT := "default.wav"
const CHRISTMAS := "chikumpao_jingle_all_the_way.wav" # plays in the season, until the player picks a song
const Season := preload("res://scripts/ui/christmas.gd")
# How loud each song is, from tools/song_loudness.py. The game turns them all to the same level.
# shortcut: a song that isn't listed plays as it is; run the tool and add it here.
const LOUDNESS := {"chikumpao_jingle_all_the_way.wav": -16.4, "default.wav": -12.7, "dudu_lullaby.wav": -17.1, "jingalala.wav": -17.2, "popepi.wav": -32.4, "wiwiwiwowowo.wav": -8.9, "wo_de_xiao_bubu.wav": -17.6, "xiao_po_po.wav": -16.2}
const EVEN := -14.0 # low enough that the quiet songs can be turned up without distorting

var save_path := "user://settings.cfg" # tests use another file
var songs: Array[String] = []
var song := DEFAULT
var picked := false # the player chose this song
var christmas := Season.is_season(Time.get_date_dict_from_system())
var volume := 0.7 # 0 to 1
var muted := false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # keep playing while a level is paused
	for file in ResourceLoader.list_directory(FOLDER):
		if file.get_extension() in ["wav", "ogg", "mp3"]:
			songs.append(file)
	finished.connect(play) # for songs that aren't set to loop
	load_settings()


func load_settings() -> void:
	var file := ConfigFile.new()
	file.load(save_path) # a missing file just means nothing was changed yet
	volume = clampf(file.get_value("sound", "volume", 0.7), 0.0, 1.0)
	muted = file.get_value("sound", "muted", false)
	song = file.get_value("sound", "song", DEFAULT)
	picked = file.get_value("sound", "picked", song != DEFAULT) # older settings don't say
	if not picked:
		song = CHRISTMAS if christmas and CHRISTMAS in songs else DEFAULT
	if song not in songs: # it was removed from the folder
		song = DEFAULT if DEFAULT in songs or songs.is_empty() else songs[0]
	_apply()
	_start()


func title() -> String:
	return song.get_basename().capitalize()


func set_volume(value: float) -> void:
	volume = value
	_apply()
	_save()


func set_muted(value: bool) -> void:
	muted = value
	_apply()
	_save()


# 1 for the next song, -1 for the one before.
func change_song(step: int) -> void:
	if songs.is_empty():
		return
	picked = true
	song = songs[posmod(songs.find(song) + step, songs.size())]
	_start()
	_save()


func _start() -> void:
	if song in songs:
		stream = load(FOLDER + song)
		volume_db = EVEN - LOUDNESS.get(song, EVEN)
		play()


func _apply() -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, muted)


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("sound", "muted", muted)
	file.set_value("sound", "song", song)
	file.set_value("sound", "picked", picked)
	if file.save(save_path) != OK:
		push_warning("could not save the settings")
