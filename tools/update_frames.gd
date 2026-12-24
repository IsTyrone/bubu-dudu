extends SceneTree
# Loads the strips in assets/characters/ into characters/bubu_frames.tres and the same for everyone in SPEEDS.
# Changes nothing else, so it is safe to re-run after adding a GIF:
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path . --import
#   tools\godot\Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tools/update_frames.gd

# Frames per second. Idle matches the speed of the original GIFs.
const SPEEDS := {
	"bubu": {idle = 14.0, walk = 12.0, run = 10.0, jump = 1.0, fall = 8.0, hurt = 9.0, fight = 11.0},
	"dudu": {idle = 10.0, walk = 9.0, run = 14.0, jump = 1.0, fall = 8.0, hurt = 10.0, fight = 11.0},
	"kuku": {walk = 10.0, punch = 8.0},
	"duo": {idle = 8.0, run = 16.0, jump = 1.0, fall = 8.0, hurt = 9.0, fight = 11.0},
	"duoxmas": {idle = 8.0, run = 12.0, jump = 1.0, fall = 8.0, hurt = 9.0, fight = 11.0},
	"febri": {walk = 14.0, fart = 8.0},
}


func _init() -> void:
	for who: String in SPEEDS:
		var path := "res://characters/%s_frames.tres" % who
		var frames: SpriteFrames = load(path) if ResourceLoader.exists(path) else SpriteFrames.new()
		for anim: String in SPEEDS[who]:
			var sheet: Texture2D = load("res://assets/characters/%s_%s.png" % [who, anim])
			var size := sheet.get_height()
			if not frames.has_animation(anim):
				frames.add_animation(anim)
			frames.clear(anim)
			frames.set_animation_speed(anim, SPEEDS[who][anim])
			for i in sheet.get_width() / size:
				var frame := AtlasTexture.new()
				frame.atlas = sheet
				frame.region = Rect2(i * size, 0, size, size)
				frames.add_frame(anim, frame)
			print(who, " ", anim, ": ", frames.get_frame_count(anim), " frames, mipmaps ", sheet.get_image().has_mipmaps())
		if ResourceSaver.save(frames, path) != OK:
			push_error("could not save " + path)
	quit()
