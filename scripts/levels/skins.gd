class_name Skins
# The outfits, the diamonds that buy them, and what each bear owns and wears. Saved together with the scores.
# The shop shows the user's own GIF: skin_<name>.png, cut out by tools/make_skins.py, playing the pictures in "still".
# In a level the bear wears it on its normal animations: wear_<name>.png, made by tools/dress_bears.py.
# shortcut: the shop fits eight cards for each bear, "Plain" included; add a page for more.

const NONE := "none"
const ANIMS := ["idle", "walk", "run", "jump", "fall", "fight", "hurt"] # their order in wear_<name>.png
const COLUMNS := 8
const ROOM := 64 # px above each picture, for ears and feathers
const LIST := {
	bow = {who = "bubu", name = "Bow", price = 3, still = [0, 1, 2, 3, 4, 5, 6, 7], speed = 10.0},
	doll = {who = "bubu", name = "Doll", price = 6, still = [0, 0, 0, 0, 0, 1, 2, 3], speed = 6.0},
	lunar_bubu = {who = "bubu", name = "New Year", price = 10, still = [0, 1, 2, 2, 3, 3], speed = 5.0},
	tiger = {who = "bubu", name = "Tiger", price = 15, still = [0, 1, 2, 3, 4, 5, 6, 7, 8], speed = 7.0},
	dino = {who = "bubu", name = "Dino", price = 20, still = [0, 3, 4, 7, 8], speed = 5.0},
	wukong = {who = "bubu", name = "Wukong", price = 25, still = [0, 1, 2, 3, 4, 5], speed = 8.0},
	office = {who = "dudu", name = "Office", price = 3, still = [0, 1, 2, 3], speed = 5.0},
	formal = {who = "dudu", name = "Butler", price = 6, still = [0, 1, 2, 2, 0], speed = 4.0},
	lunar_dudu = {who = "dudu", name = "New Year", price = 10, still = [0, 1, 2, 3, 4, 5, 6, 7], speed = 7.0},
	piggy = {who = "dudu", name = "Piggy", price = 15, still = [0, 1, 2, 3, 2, 1], speed = 8.0},
	bunny = {who = "dudu", name = "Bunny", price = 20, still = [0, 1], speed = 4.0},
	bee = {who = "dudu", name = "Bee", price = 25, still = [0, 1, 2, 1], speed = 12.0},
}

static var unlimited := OS.is_debug_build() # on this computer everything can be bought; never in the published game
static var made := {} # outfits already put together


static func diamonds() -> int:
	return 999 if unlimited else Levels.stored("skins", "diamonds", 0)


static func earn(count: int) -> void:
	if not unlimited:
		Levels.store("skins", "diamonds", diamonds() + count)


static func owns(skin: String) -> bool:
	return skin == NONE or skin in Levels.stored("skins", "owned", [])


static func wearing(who: String) -> String:
	var skin: String = Levels.stored("skins", who + "_wears", NONE)
	return skin if LIST.has(skin) else NONE


# Buys the skin if it isn't owned yet, and puts it on. False if there aren't enough diamonds.
static func choose(who: String, skin: String) -> bool:
	if not owns(skin):
		if diamonds() < LIST[skin].price:
			return false
		earn(-LIST[skin].price)
		Levels.store("skins", "owned", Levels.stored("skins", "owned", []) + [skin])
	Levels.store("skins", who + "_wears", skin)
	return true


# The bear's own animations, in the outfit it wears. Bubu and Dudu together have no outfits.
static func dress(frames: SpriteFrames) -> SpriteFrames:
	var who := frames.resource_path.get_file().get_slice("_", 0)
	var skin := wearing(who)
	return frames if skin == NONE else outfit(skin)


static func outfit(skin: String) -> SpriteFrames:
	if made.has(skin):
		return made[skin]
	var who: String = LIST[skin].who
	var frames: SpriteFrames = load("res://characters/%s_frames.tres" % who).duplicate()
	var sheet: Texture2D = load("res://assets/characters/wear_%s.png" % skin)
	var first := 0
	for anim: String in ANIMS:
		for i in frames.get_frame_count(anim):
			var plain: AtlasTexture = frames.get_frame_texture(anim, i)
			var at := first + int(plain.region.position.x) / 320
			var part := AtlasTexture.new()
			part.atlas = sheet
			part.region = Rect2(at % COLUMNS * 320, at / COLUMNS * (320 + ROOM), 320, 320 + ROOM)
			part.margin = Rect2(0, 0, 0, ROOM) # as much below, so the bear stays in the middle
			frames.set_frame(anim, i, part, frames.get_frame_duration(anim, i))
		first += load("res://assets/characters/%s_%s.png" % [who, anim]).get_width() / 320
	made[skin] = frames
	return frames


# What the shop shows.
static func picture(skin: String) -> SpriteFrames:
	return strip("skin_" + skin, LIST[skin].still, LIST[skin].speed)


# An animation called "idle", made of pictures from a strip in assets/characters.
static func strip(file: String, pictures: Array, speed: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("idle")
	frames.set_animation_speed("idle", speed)
	for picture_number: int in pictures:
		var part := AtlasTexture.new()
		part.atlas = load("res://assets/characters/%s.png" % file)
		part.region = Rect2(picture_number * 320, 0, 320, 320)
		frames.add_frame("idle", part)
	return frames
