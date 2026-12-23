extends AudioStreamPlayer
# Plays the chosen song on every screen and remembers the sound settings (this is the "Music" autoload).
# To add a song, drop a .wav, .ogg or .mp3 into the songs folder: its file name becomes its title.

const FOLDER := "res://songs/"
const DEFAULT := "default.wav"

var save_path := "user://settings.cfg" # tests use another file
var songs: Array[String] = []
var song := DEFAULT
var volume := 0.7 # 0 to 1
var muted := false


func _ready() -> void:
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
	song = songs[posmod(songs.find(song) + step, songs.size())]
	_start()
	_save()


func _start() -> void:
	if song in songs:
		stream = load(FOLDER + song)
		play()


func _apply() -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, muted)


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "volume", volume)
	file.set_value("sound", "muted", muted)
	file.set_value("sound", "song", song)
	if file.save(save_path) != OK:
		push_warning("could not save the settings")
