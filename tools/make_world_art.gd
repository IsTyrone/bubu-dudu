extends SceneTree
# Draws the ground, blocks, coin, particles, plants and background. Never touches the Bubu and Dudu sprites.

const LINE := "#52301e"
const HEART := "M0 26 C-44 -4 -26 -34 0 -14 C26 -34 44 -4 0 26 Z"
const T := 96 # tile size
const SHINE_FRAMES := 8

var rng := RandomNumberGenerator.new()
var defs := "" # gradients and clips for the picture being drawn
var ids := 0
var theme := "" # added to file names, for example "_snow"
var palette := {} # colours to swap while drawing a theme

const SNOW := {
	"#8be35f": "#ffffff", "#47ae47": "#d5e8f7", "#2f8a3e": "#7fa9cf", "#c9f58d": "#b9d6ee", "#d8fb9c": "#ffffff", # turf
	"#cf9259": "#a3a9c4", "#9a6239": "#6f76a0", "#b87a45": "#8e95b5", "#8f5a34": "#6b7196", "#e3b483": "#dbe4f3", # soil
	"#fbe0bd": "#ffffff", "#f0bd88": "#c9d2e6", "#8a5531": "#6b7196", "#7a4a2a": "#56608a",
	"#96dc86": "#f4faff", "#5cb56b": "#bcd6ec", "#cdf5ad": "#ffffff", "#c4f0a4": "#ffffff", "#86d37c": "#e6f3fb", "#4fa862": "#8db9cf", # near hills
	"#a9dfc4": "#dcebf7", "#7fc9ae": "#b3cfe6", "#d3f3dc": "#ffffff", "#7cc4b4": "#c4dcea", "#5fae9f": "#95b8d0", "#5b9a90": "#7f9db5", # far hills
	"#7fd866": "#ffffff", "#3a9a48": "#b4d3ea", "#2b6b38": "#5f86ab", "#c4f59a": "#ffffff", "#66c653": "#dff0fb", # plants
}

const AUTUMN := {
	"#8be35f": "#f9c654", "#47ae47": "#e08a2c", "#2f8a3e": "#a8521f", "#c9f58d": "#ffe48f", "#d8fb9c": "#ffeba6", # turf
	"#96dc86": "#f0c26a", "#5cb56b": "#d08a45", "#cdf5ad": "#ffe3a0", "#c4f0a4": "#ffe9b0", "#86d37c": "#f79a52", "#4fa862": "#cc5630", # near hills
	"#a9dfc4": "#f0d3a0", "#7fc9ae": "#dba878", "#d3f3dc": "#fff0cf", "#7cc4b4": "#eaa273", "#5fae9f": "#cf7c5a", "#5b9a90": "#a87058", # far hills
	"#7fd866": "#ffa14a", "#3a9a48": "#d4552b", "#2b6b38": "#7a3018", "#c4f59a": "#ffd08a", "#66c653": "#f0b03c", # plants
}
const BLOSSOM := {
	"#96dc86": "#bfe8a6", "#5cb56b": "#7cc487", "#86d37c": "#ffc6dd", "#4fa862": "#f08fb8", # near hills
	"#a9dfc4": "#f6d5e6", "#7fc9ae": "#e3b0d0", "#d3f3dc": "#fff0f7", "#7cc4b4": "#f9bad5", "#5fae9f": "#e394bb", "#5b9a90": "#b0789a", # far hills
	"#7fd866": "#ffb8d4", "#3a9a48": "#ec7aa8", "#2b6b38": "#9c3a68", "#c4f59a": "#ffe4ee", # bush
}
const DESERT := {
	"#8be35f": "#ffe6a6", "#47ae47": "#efbf6a", "#2f8a3e": "#b57a35", "#c9f58d": "#fff4cf", "#d8fb9c": "#fff6d8", # sand
	"#96dc86": "#f9d992", "#5cb56b": "#e0a45c", "#cdf5ad": "#fff0c0", "#c4f0a4": "#fff0c0", "#86d37c": "#a3cf70", "#4fa862": "#639c56", # near hills
	"#a9dfc4": "#f5cf9c", "#7fc9ae": "#e2a676", "#d3f3dc": "#ffe9c8", "#7cc4b4": "#b8c088", "#5fae9f": "#93a06c", "#5b9a90": "#8a7a58", # far hills
	"#2b6b38": "#8a6a2c", "#66c653": "#e6c766", # tufts
}

func _init() -> void:
	rng.seed = 7
	_tiles()
	_small_things()
	_plants()
	_sky()
	_clouds()
	_mountains()
	_hills()
	_flag()
	_christmas_tree()
	_other_skies()
	for look: Array in [["_snow", SNOW], ["_autumn", AUTUMN], ["_blossom", BLOSSOM], ["_desert", DESERT]]:
		theme = look[0]
		palette = look[1]
		if theme != "_blossom": # grows on ordinary grass
			_tiles()
		_plants()
		_hills()
		if theme in ["_autumn", "_snow"]:
			_road()
	theme = ""
	palette = {}
	_cactus()
	_petal()
	_icons()
	_diamond()
	_bird()
	_dragon()
	_toilet()
	_racing()
	quit()


# ---------------------------------------------------------------- ground and blocks

# Row 0: grass, dirt, then the block's shine animation. Row 1: grass edges and variations. Row 2: the same for dirt.
# Row 3: the question block's animation, then the empty block it turns into.
func _tiles() -> void:
	var s := _grass(0, 0, false, false, 0) + _dirt(1, 0, false, false, 0, false)
	for i in SHINE_FRAMES:
		s += _block(2 + i, 0, i)
	for i in 6: # plain variations, left edge, right edge, both
		s += _grass(i, 1, i in [3, 5], i in [4, 5], i)
		s += _dirt(i, 2, i in [3, 5], i in [4, 5], i, false)
	for i in 4: # the bottom row of the level fades darker: plain, left, right, both
		s += _dirt(6 + i, 2, i in [1, 3], i in [2, 3], i + 6, true)
	for i in 3: # more plain bottom tiles, so the pebbles don't repeat
		s += _dirt(6 + i, 1, false, false, i + 10, true)
	for i in 8: # the question mark hops once per loop
		var hop := -7.0 * maxf(sin(TAU * i / 8.0), 0.0)
		var mark := ""
		for look: Array in [["#8f1f4c", 3.5], ["#fff6d6", 0.0]]:
			mark += '<g transform="translate(0 %f)"><path d="M35 38 Q35 26 48 26 Q61 26 61 38 Q61 46 53 49.5 Q48 52 48 57" fill="none" stroke="%s" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/><circle cx="48" cy="71" r="6" fill="%s"/></g>' % [look[1] + hop, look[0], look[0]]
		s += _box(i, 3, ["#7a1f45", "#ffa3bd", "#e5427a", "#a82a58", "#ffe6ee"], mark)
	s += _box(8, 3, ["#5c3d26", "#c4a07f", "#a07a5b", "#7d5a3f", "#dcc0a4"], "")
	_save("tiles/tiles", T * 10, T * 4, s)


func _soil(left: bool, right: bool, look: int, deep: bool) -> String:
	var s := '<rect width="96" height="96" fill="%s"/>' % (_down("#cf9259", "#9a6239", 0, 96) if deep else "#cf9259")
	rng.seed = 40 + look
	# soft patches, then a few pebbles; all kept inside the tile so neighbours always match
	for i in 5:
		s += _oval(rng.randf_range(18, 78), rng.randf_range(16, 82), rng.randf_range(8, 15), rng.randf_range(5, 9), "#b87a45", 0.45)
	for i in 3:
		var x := rng.randf_range(18, 78)
		var y := rng.randf_range(44, 82)
		var r := rng.randf_range(4, 8)
		s += _oval(x, y + 2, r + 1.5, r * 0.8 + 1.5, "#8f5a34", 0.7) + _oval(x, y, r, r * 0.8, "#e3b483") + _oval(x - r * 0.3, y - r * 0.3, r * 0.4, r * 0.25, "#fbe0bd", 0.9)
	if left:
		s += '<rect width="16" height="96" fill="%s"/>' % _across("#f0bd88", "#cf9259", 0, 16, 0.9, 0.0)
		s += '<rect width="5" height="96" fill="#7a4a2a"/>'
	if right:
		s += '<rect x="66" width="30" height="96" fill="%s"/>' % _across("#8a5531", "#8a5531", 66, 96, 0.0, 0.6)
		s += '<rect x="91" width="5" height="96" fill="#7a4a2a"/>'
	return s


func _dirt(col: int, row: int, left: bool, right: bool, look: int, deep: bool) -> String:
	return '<g transform="translate(%d %d)">%s</g>' % [col * T, row * T, _soil(left, right, look, deep)]


func _grass(col: int, row: int, left: bool, right: bool, look: int) -> String:
	var l := 20 if left else 0
	var r := 20 if right else 0
	var body := "M0 %d Q0 0 %d 0 L%d 0 Q96 0 96 %d L96 96 L0 96 Z" % [l, l, 96 - r, r]
	var fringe := "M0 -4 L96 -4 L96 28 Q90 44 79 40 Q71 37 69 30 Q63 50 49 48 Q38 46 36 32 Q30 42 19 40 Q6 38 0 28 Z"
	var s := _soil(left, right, look, false)
	s += '<path d="%s" transform="translate(0 7)" fill="#7a4a2a" opacity="0.45"/>' % fringe
	s += '<path d="%s" fill="#2f8a3e"/>' % fringe
	s += '<path d="%s" transform="translate(0 -5)" fill="%s"/>' % [fringe, _down("#8be35f", "#47ae47", 0, 44)]
	rng.seed = 90 + look
	for i in 5: # blades drawn on the turf
		var x := rng.randf_range(10, 86)
		var y := rng.randf_range(14, 24)
		s += '<path d="M%.1f %.1f q%.1f -5 %.1f -9" fill="none" stroke="#c9f58d" stroke-width="2.5" stroke-linecap="round" opacity="0.75"/>' % [x, y, rng.randf_range(-3, 3), rng.randf_range(-4, 4)]
	s += '<path d="M%d 4.5 H%d" stroke="#d8fb9c" stroke-width="7" stroke-linecap="%s"/>' % [l * 0.7, 96 - r * 0.7, "round" if left or right else "butt"]
	if left:
		s += '<path d="M2.5 40 V20 Q2.5 2.5 20 2.5" fill="none" stroke="#2f8a3e" stroke-width="5"/>'
	if right:
		s += '<path d="M93.5 40 V20 Q93.5 2.5 76 2.5" fill="none" stroke="#2f8a3e" stroke-width="5"/>'
	return '<g transform="translate(%d %d)"><g clip-path="%s">%s</g></g>' % [col * T, row * T, _clip(body), s]


# colors: rim, top, bottom, shade, highlight
func _box(col: int, row: int, colors: Array, picture: String) -> String:
	var s := '<rect x="3" y="3" width="90" height="90" rx="17" fill="%s"/>' % colors[0]
	s += '<rect x="8" y="8" width="80" height="80" rx="13" fill="%s"/>' % _down(colors[1], colors[2], 8, 88)
	s += '<path d="M10 74 Q10 88 24 88 H72 Q86 88 86 74 Q84 80 72 80 H24 Q12 80 10 74 Z" fill="%s" opacity="0.75"/>' % colors[3]
	s += '<path d="M13 24 Q13 12.5 25 12.5 H71 Q83 12.5 83 24" fill="none" stroke="%s" stroke-width="5" stroke-linecap="round" opacity="0.95"/>' % colors[4]
	for x in [16, 80]:
		for y in [22, 76]:
			s += _oval(x, y, 3.2, 3.2, colors[3])
	return '<g transform="translate(%d %d)">%s</g>' % [col * T, row * T, s + picture]


func _block(col: int, row: int, frame: int) -> String:
	var s := '<rect x="3" y="3" width="90" height="90" rx="17" fill="#6e3d12"/>'
	s += '<rect x="8" y="8" width="80" height="80" rx="13" fill="%s"/>' % _down("#ffe07a", "#e88a1f", 8, 88)
	s += '<path d="M10 74 Q10 88 24 88 H72 Q86 88 86 74 Q84 80 72 80 H24 Q12 80 10 74 Z" fill="#b9610f" opacity="0.75"/>'
	s += '<path d="M13 24 Q13 12.5 25 12.5 H71 Q83 12.5 83 24" fill="none" stroke="#fff6c9" stroke-width="5" stroke-linecap="round" opacity="0.95"/>'
	s += '<rect x="20" y="20" width="56" height="54" rx="11" fill="%s" stroke="#c8741a" stroke-width="3.5"/>' % _down("#f7ab38", "#ffcf63", 20, 74)
	for paw: Array in [["#b9610f", 2.5, 0.9], ["#fff0b8", 0.0, 1.0]]: # carved paw print
		s += '<g transform="translate(48 %f)" fill="%s" opacity="%f"><ellipse cy="8" rx="13" ry="10.5"/><ellipse cx="-16" cy="-4" rx="5" ry="6.5"/><ellipse cx="-6" cy="-13" rx="5" ry="7"/><ellipse cx="6" cy="-13" rx="5" ry="7"/><ellipse cx="16" cy="-4" rx="5" ry="6.5"/></g>' % [47 + paw[1], paw[0], paw[2]]
	for x in [15, 81]:
		for y in [15.5, 78]:
			s += _oval(x, y + 1, 3.6, 3.6, "#8f4c10") + _oval(x - 0.5, y, 2.6, 2.6, "#ffe9a3")
	if frame > 0: # a glint slides across
		var x := lerpf(-50, 110, (frame - 1.0) / (SHINE_FRAMES - 2.0))
		s += '<g clip-path="%s"><path d="M%.1f 96 l40 -96 h20 l-40 96 Z M%.1f 96 l40 -96 h7 l-40 96 Z" fill="#ffffff" opacity="0.6"/></g>' % [_clip("M21 8 H75 Q88 8 88 21 V75 Q88 88 75 88 H21 Q8 88 8 75 V21 Q8 8 21 8 Z"), x, x + 28]
	return '<g transform="translate(%d %d)">%s</g>' % [col * T, row * T, s]


# ---------------------------------------------------------------- coin, particles, plants

func _small_things() -> void:
	_save("world/coin", 128, 128,
		'<circle cx="64" cy="64" r="57" fill="%s"/>' % LINE
		+ '<circle cx="64" cy="64" r="51" fill="%s"/>' % _down("#ffe873", "#ee9a12", 13, 115)
		+ '<circle cx="64" cy="64" r="39" fill="%s" stroke="#d07c0c" stroke-width="4"/>' % _down("#f9b52b", "#ffe06a", 25, 103)
		+ '<path d="%s" transform="translate(64 71) scale(0.86)" fill="#c9720a"/>' % HEART
		+ '<path d="%s" transform="translate(64 67) scale(0.86)" fill="#fff3bd"/>' % HEART
		+ '<path d="M22 54 A44 44 0 0 1 50 23" fill="none" stroke="#ffffff" stroke-width="8" stroke-linecap="round" opacity="0.95"/>'
		+ '<circle cx="61" cy="19.5" r="4" fill="#ffffff" opacity="0.95"/>')
	_save("effects/puff", 64, 64, '<g fill="#d9c7ae"><circle cx="24" cy="36" r="18"/><circle cx="42" cy="38" r="16"/><circle cx="34" cy="24" r="16"/></g><g fill="#ffffff"><circle cx="23" cy="33" r="15.5"/><circle cx="41" cy="35" r="13.5"/><circle cx="33" cy="22" r="13.5"/></g>')
	_save("effects/sparkle", 64, 64, '<circle cx="32" cy="32" r="26" fill="%s"/><path d="M32 3 Q36 28 61 32 Q36 36 32 61 Q28 36 3 32 Q28 28 32 3 Z" fill="#fffbe0" stroke="#ffc24a" stroke-width="2.5" stroke-linejoin="round"/>' % _glow("#ffe48a", 32, 32, 26, 0.7))
	_save("effects/heart", 64, 64, '<path d="%s" transform="translate(32 34) scale(0.9)" fill="%s" stroke="#b83a5e" stroke-width="4" stroke-linejoin="round"/><ellipse cx="21" cy="23" rx="5" ry="3.5" fill="#ffffff" opacity="0.85" transform="rotate(-35 21 23)"/>' % [HEART, _down("#ff9db5", "#f0587f", -30, 28)])


func _plants() -> void:
	# Every plant stands on the bottom edge of its picture.
	var puffs := [[38, 78, 30], [78, 56, 40], [122, 60, 36], [158, 80, 28], [98, 84, 40]]
	var bush := ""
	for look: Array in [[5, "#2b6b38"], [0, _down("#7fd866", "#3a9a48", 16, 118)]]:
		for p: Array in puffs:
			bush += '<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % [p[0], p[1], p[2] + look[0], look[1]]
	for p: Array in puffs.slice(0, 4):
		bush += '<path d="M%d %d a%d %d 0 0 1 %d %d" fill="none" stroke="#c4f59a" stroke-width="5" stroke-linecap="round" opacity="0.8"/>' % [p[0] - p[2] * 0.62, p[1] - p[2] * 0.2, p[2] * 0.7, p[2] * 0.7, p[2] * 0.62, -p[2] * 0.42]
	for berry: Array in [[60, 78], [92, 50], [134, 74], [112, 92]]:
		bush += _oval(berry[0], berry[1], 6.5, 6.5, "#a82f4e") + _oval(berry[0] - 0.5, berry[1] - 1, 5, 5, "#ff6f8d") + _oval(berry[0] - 2, berry[1] - 3, 1.6, 1.3, "#ffffff")
	_save("world/bush", 196, 116, bush)

	var tuft := ""
	for look: Array in [["#2b6b38", 13], ["#66c653", 7]]:
		for b: Array in [[20, -14, 26], [30, -6, 40], [40, 2, 48], [50, 9, 38], [60, 16, 24]]:
			tuft += '<path d="M%d 66 q%d %d %d %d" fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round"/>' % [b[0], b[1] * 0.2, -b[2] * 0.6, b[1], -b[2], look[0], look[1]]
	_save("world/tuft", 80, 64, tuft)

	for kind: Array in [["pink", "#ff9cc0", "#b8406e"], ["yellow", "#ffe169", "#c98414"], ["white", "#ffffff", "#7f8fc0"]]:
		var f := '<path d="M32 98 Q28 72 32 40" fill="none" stroke="#2b6b38" stroke-width="9" stroke-linecap="round"/><path d="M32 98 Q28 72 32 40" fill="none" stroke="#5cbc4c" stroke-width="4.5" stroke-linecap="round"/>'
		f += '<path d="M31 80 Q46 76 52 62 Q34 60 31 80 Z" fill="#6fd058" stroke="#2b6b38" stroke-width="3" stroke-linejoin="round"/>'
		for look: Array in [[kind[2], 11.5], [kind[1], 8.5]]:
			for i in 5:
				var a := TAU * i / 5.0 - PI / 2
				f += _oval(32 + 12.5 * cos(a), 26 + 12.5 * sin(a), look[1], look[1], look[0])
		f += _oval(32, 26, 8, 8, "#c7780f") + _oval(32, 25.5, 6, 6, "#ffc93d")
		_save("world/flower_" + kind[0], 64, 96, f)

	_save("world/rock", 120, 72, '<path d="M8 76 Q2 40 32 26 Q48 4 76 14 Q108 20 112 76 Z" fill="%s" stroke="#5a5568" stroke-width="5"/><path d="M26 44 Q36 34 46 32 M54 24 Q64 18 76 23" fill="none" stroke="#f3f2fa" stroke-width="6" stroke-linecap="round" opacity="0.85"/><path d="M70 76 Q96 66 94 40 Q112 52 109 76 Z" fill="#6f6a82" opacity="0.45"/>' % _down("#c9c7d8", "#8c889e", 10, 72))


func _flag() -> void:
	# The end of a level. Stands on the bottom edge of its picture.
	var s := '<path d="M20 340 Q24 300 66 300 Q108 300 112 340 Z" fill="%s" stroke="#5a5568" stroke-width="5"/>' % _down("#c9c7d8", "#8c889e", 300, 340)
	s += '<rect x="57" y="26" width="18" height="290" rx="8" fill="%s" stroke="#6e3d12" stroke-width="5"/>' % _across("#ffe9a3", "#e88a1f", 57, 75, 1, 1)
	s += '<path d="M75 44 Q120 26 160 46 Q196 62 232 46 L214 104 L232 160 Q196 178 160 160 Q120 142 75 160 Z" fill="%s" stroke="#7a1f45" stroke-width="7" stroke-linejoin="round"/>' % _down("#ffa3bd", "#e5427a", 30, 170)
	s += '<path d="%s" transform="translate(146 104) scale(0.95)" fill="#a82a58"/><path d="%s" transform="translate(146 100) scale(0.95)" fill="#fff6d6"/>' % [HEART, HEART]
	s += '<circle cx="66" cy="22" r="16" fill="%s" stroke="#6e3d12" stroke-width="5"/><circle cx="61" cy="17" r="4.5" fill="#ffffff"/>' % _down("#ffe873", "#ee9a12", 6, 38)
	_save("world/flag", 240, 340, s)
	_save("effects/snow", 32, 32, '<circle cx="16" cy="16" r="13" fill="#ffffff"/>')


func _christmas_tree() -> void:
	# Beside the flag at Christmas. Stands on the bottom edge of its picture.
	var s := '<rect x="128" y="350" width="44" height="66" fill="%s" stroke="#5c3317" stroke-width="7"/>' % _across("#b87a45", "#8a5531", 128, 172, 1, 1)
	for tier: Array in [[384, 128, 200], [290, 104, 130], [200, 78, 56]]: # bottom, half width, top
		var y: int = tier[0]
		var w: int = tier[1]
		s += '<path d="M150 %d Q%d %d %d %d Q%d %d %d %d Q150 %d %d %d Q%d %d %d %d Q%d %d 150 %d Z" fill="%s" stroke="#1f5230" stroke-width="7" stroke-linejoin="round"/>' % [
			tier[2], 150 - w * 0.35, y - 60, 150 - w, y - 14, 150 - w * 0.75, y + 10, 150 - w * 0.5, y - 4, y + 16, 150 + w * 0.5, y - 4,
			150 + w * 0.75, y + 10, 150 + w, y - 14, 150 + w * 0.35, y - 60, tier[2], _down("#6fcf6a", "#2f8a4a", tier[2], y)]
		s += '<path d="M%d %d Q150 %d %d %d" fill="none" stroke="#ffe169" stroke-width="7" stroke-linecap="round"/>' % [150 - w * 0.55, y - 42, y - 8, 150 + w * 0.55, y - 46]
	for ball: Array in [[96, 352, "#ff5c66"], [150, 340, "#6cc4ff"], [206, 350, "#ff9cc8"], [112, 262, "#ffd35c"], [182, 266, "#ff5c66"], [134, 178, "#ff9cc8"], [166, 160, "#6cc4ff"]]:
		s += _oval(ball[0], ball[1], 13, 13, "#4a201c") + _oval(ball[0], ball[1], 9.5, 9.5, ball[2]) + _oval(ball[0] - 3, ball[1] - 3, 2.8, 2.8, "#ffffff")
	s += '<path d="M150 10 L161 37 L190 39 L168 58 L175 86 L150 71 L125 86 L132 58 L110 39 L139 37 Z" fill="%s" stroke="#a85f0c" stroke-width="6" stroke-linejoin="round"/>' % _down("#fff0a0", "#f9b52b", 10, 86)
	_save("world/christmas_tree", 300, 416, s)


# ---------------------------------------------------------------- background

func _cactus() -> void:
	# The bush of the desert.
	var body := "M98 116 V40 M98 84 H56 V52 M98 70 H140 V34"
	var s := ""
	for look: Array in [["#2f6b3c", 42], [_down("#8fd873", "#3f9a4c", 16, 116), 32]]:
		s += '<path d="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round"/>' % [body, look[0], look[1]]
	s += '<path d="M92 112 V42 M104 112 V42 M54 74 V54 M138 58 V36" fill="none" stroke="#2f7a42" stroke-width="3" stroke-linecap="round" opacity="0.55"/>'
	for i in 5:
		s += _oval(98 + 8 * cos(TAU * i / 5.0), 20 + 8 * sin(TAU * i / 5.0), 6.5, 6.5, "#ff7fa6")
	s += _oval(98, 20, 5, 5, "#ffe169")
	_save("world/bush_desert", 196, 116, s)


func _petal() -> void:
	_save("effects/petal", 48, 48, '<path d="M24 4 Q44 20 34 40 Q24 48 14 40 Q4 20 24 4 Z" fill="#ffffff"/><path d="M24 12 Q26 26 24 40" fill="none" stroke="#000000" stroke-width="2" opacity="0.15"/>')


func _icons() -> void:
	# For the buttons: cream with a dark edge, like their text.
	var teeth := ""
	for i in 8:
		teeth += '<rect x="41" y="6" width="18" height="26" rx="5" transform="rotate(%d 50 50)"/>' % (i * 45)
	var gear := '<g %s>' + teeth + '<circle cx="50" cy="50" r="31"/></g>'
	_save("ui/gear", 100, 100, gear % 'fill="#7a1f45" stroke="#7a1f45" stroke-width="10" stroke-linejoin="round"' + gear % 'fill="#fff6d6"' + '<circle cx="50" cy="50" r="13" fill="#7a1f45"/>')
	var horn := '<path d="M14 38 H32 L54 20 V80 L32 62 H14 Z" fill="#fff6d6" stroke="#7a1f45" stroke-width="7" stroke-linejoin="round" paint-order="stroke"/>'
	for icon: Array in [["sound", "M66 38 Q74 50 66 62 M78 27 Q94 50 78 73"], ["muted", "M68 40 L88 60 M88 40 L68 60"]]:
		var lines := '<path d="%s" fill="none" stroke="%s" stroke-width="%d" stroke-linecap="round"/>'
		_save("ui/" + icon[0], 100, 100, horn + lines % [icon[1], "#7a1f45", 17] + lines % [icon[1], "#fff6d6", 8])

	var bars := '<path d="M34 24 V76 M66 24 V76" stroke="%s" stroke-width="%d" stroke-linecap="round"/>'
	_save("ui/pause", 100, 100, bars % ["#7a1f45", 30] + bars % ["#fff6d6", 18])

	# Touch buttons: see-through until pressed.
	var line := '<path d="%s" fill="none" stroke="#fff6d6" stroke-width="%d" stroke-linecap="round" stroke-linejoin="round"/>'
	for button: Array in [
		["left", "M118 62 L76 100 L118 138", 20], ["right", "M82 62 L124 100 L82 138", 20], ["jump", "M100 142 V66 M64 100 L100 62 L136 100", 20],
		["run", "M60 66 L96 100 L60 134 M106 66 L142 100 L106 134", 18], ["swap", "M58 82 H138 L118 60 M142 118 H62 L82 140", 14],
		["punch", "M70 138 V112 Q52 104 56 82 Q62 56 92 58 H112 Q144 60 144 88 Q144 108 126 114 V138 Z M70 124 H126 M98 86 Q82 88 84 102 Q92 108 104 100", 11],
		["levels", "M66 66 H86 V86 H66 Z M114 66 H134 V86 H114 Z M66 114 H86 V134 H66 Z M114 114 H134 V134 H114 Z", 14],
		["pause", "M82 68 V132 M118 68 V132", 20],
	]:
		for look: Array in [["", "#f0608f", 0.6], ["_down", "#d63f73", 0.95]]:
			_save("ui/touch_%s%s" % [button[0], look[0]], 200, 200, '<circle cx="100" cy="100" r="92" fill="%s" fill-opacity="%.2f" stroke="#7a1f45" stroke-opacity="0.85" stroke-width="8"/>' % [look[1], look[2]] + line % [button[1], button[2]])


func _other_skies() -> void:
	for day: Array in [
		["autumn", ["#5fa8cf", "#a9d3dc", "#ffe3b4", "#fff1d0"], "#fff4d0", 520, 96],
		["blossom", ["#8fb8f5", "#c9d2fb", "#ffd9ea", "#fff0f5"], "#ffffff", 470, 80],
		["desert", ["#2f9fdc", "#7fcdea", "#fbe9b8", "#ffe2a0"], "#fff6c4", 440, 120],
	]:
		var c: Array = day[1]
		var fill := _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, c[0], 1], [0.4, c[1], 1], [0.72, c[2], 1], [1.0, c[3], 1]])
		_save("world/sky_" + day[0], 1920, 1344, '<rect width="1920" height="1344" fill="%s"/><circle cx="1420" cy="%d" r="430" fill="%s"/><circle cx="1420" cy="%d" r="%d" fill="%s"/>' % [fill, day[3], _glow(day[2], 1420, day[3], 430, 0.8), day[3], day[4], day[2]])

	var night := '<rect width="1920" height="1344" fill="%s"/>' % _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, "#081233", 1], [0.45, "#153060", 1], [0.75, "#2b6485", 1], [1.0, "#7fc4c4", 1]])
	rng.seed = 8
	for i in 130:
		night += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#ffffff" opacity="%.2f"/>' % [rng.randf_range(10, 1910), rng.randf_range(264, 900), rng.randf_range(1.2, 3.0), rng.randf_range(0.4, 1)]
	for band: Array in [[520, "#9a78ff", 1.0, 0.5], [640, "#3fe0c0", 3.1, 0.6], [740, "#7dffa8", 5.0, 0.5]]: # curtains of light, in thin strips
		for x in range(0, 1920, 8):
			var a: float = x / 1920.0 * TAU
			var low: float = band[0] + 60 * sin(a * 2 + band[2]) + 16 * sin(a * 7 + band[2])
			var high: float = low - 260 - 70 * sin(a * 5 + band[2]) - 25 * sin(a * 23)
			var light: float = band[3] * (0.75 + 0.25 * sin(a * 11 + band[2]))
			night += '<rect x="%d" y="%.1f" width="8" height="%.1f" fill="%s"/>' % [x, high, low - high + 50, _gradient('x1="0" y1="%.1f" x2="0" y2="%.1f"' % [high, low + 50], [[0.0, band[1], 0], [0.8, band[1], light], [1.0, band[1], 0]])]
	_save("world/sky_aurora", 1920, 1344, night)

	var g := _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, "#5a56b8", 1], [0.3, "#b566b4", 1], [0.52, "#ff8f7c", 1], [0.72, "#ffc27a", 1], [1.0, "#ffe6a8", 1]])
	var s := '<rect width="1920" height="1344" fill="%s"/>' % g
	s += '<circle cx="1420" cy="640" r="520" fill="%s"/><circle cx="1420" cy="640" r="104" fill="#fff1c4"/>' % _glow("#ffe9a0", 1420, 640, 520, 0.8)
	_save("world/sky_sunset", 1920, 1344, s)

	g = _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, "#0e1546", 1], [0.4, "#25307a", 1], [0.7, "#4b55a6", 1], [1.0, "#8a86cc", 1]])
	s = '<rect width="1920" height="1344" fill="%s"/>' % g
	rng.seed = 5
	for i in 130:
		s += _oval(rng.randf_range(10, 1910), rng.randf_range(264, 900), 1, 1, "#ffffff").replace('rx="1.00" ry="1.00"', 'r="%.1f"' % rng.randf_range(1.2, 3.2)).replace("ellipse", "circle").replace('opacity="1.00"', 'opacity="%.2f"' % rng.randf_range(0.4, 1))
	s += '<circle cx="1420" cy="480" r="330" fill="%s"/><circle cx="1420" cy="480" r="84" fill="#fff6d2"/>' % _glow("#cfd8ff", 1420, 480, 330, 0.55)
	s += _oval(1392, 456, 17, 15, "#eadfae") + _oval(1448, 498, 23, 20, "#eadfae") + _oval(1440, 440, 10, 9, "#eadfae")
	_save("world/sky_night", 1920, 1344, s)

	g = _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, "#6fa9dc", 1], [0.45, "#b3d8f1", 1], [0.8, "#e9f5fc", 1], [1.0, "#ffffff", 1]])
	s = '<rect width="1920" height="1344" fill="%s"/><circle cx="1420" cy="480" r="430" fill="%s"/><circle cx="1420" cy="480" r="62" fill="#ffffff"/>' % [g, _glow("#ffffff", 1420, 480, 430, 0.8)]
	_save("world/sky_snow", 1920, 1344, s)


func _sky() -> void:
	var g := _gradient('x1="0" y1="0" x2="0" y2="1344"', [[0.0, "#3fa4ec", 1], [0.4, "#86d0fa", 1], [0.68, "#d3f0fb", 1], [0.8, "#fff4d9", 1], [1.0, "#ffe9c4", 1]])
	var s := '<rect width="1920" height="1344" fill="%s"/>' % g
	s += '<circle cx="1420" cy="480" r="430" fill="%s"/>' % _glow("#fff6cf", 1420, 480, 430, 0.75)
	s += '<circle cx="1420" cy="480" r="66" fill="#fffbe6"/>'
	_save("world/sky", 1920, 1344, s)


func _cloud(x: float, y: float, size: float, alpha: float) -> String:
	var puffs := [[-104, 14, 36], [-62, -14, 50], [-6, -38, 64], [56, -18, 52], [104, 12, 38], [-30, 14, 46], [30, 16, 46]]
	var s := '<g transform="translate(%f %f) scale(%f)" opacity="%f">' % [x, y, size, alpha]
	for look: Array in [[9, 3, "#b4d9f3"], [0, 0, _down("#ffffff", "#dceefb", -70, 56)]]:
		s += '<g fill="%s">' % look[2]
		for p: Array in puffs:
			s += '<circle cx="%d" cy="%d" r="%d"/>' % [p[0], p[1] + look[0], p[2]]
		s += '<rect x="-138" y="%d" width="278" height="38" rx="19"/></g>' % (16 + look[0])
	for p: Array in puffs.slice(1, 4): # sunlit rims
		s += '<path d="M%f %f a%f %f 0 0 1 %f %f" fill="none" stroke="#ffffff" stroke-width="7" stroke-linecap="round"/>' % [p[0] - p[2] * 0.7, p[1] - p[2] * 0.25, p[2] * 0.75, p[2] * 0.75, p[2] * 0.65, -p[2] * 0.45]
	return s + "</g>"


func _clouds() -> void:
	_save("world/clouds", 1920, 420, _cloud(250, 150, 1.0, 1) + _cloud(850, 290, 0.66, 1) + _cloud(1220, 120, 0.82, 1) + _cloud(1650, 280, 1.08, 1))
	_save("world/clouds_far", 1920, 300, _cloud(120, 120, 0.42, 0.75) + _cloud(520, 210, 0.5, 0.75) + _cloud(930, 90, 0.36, 0.75) + _cloud(1330, 200, 0.46, 0.75) + _cloud(1740, 110, 0.4, 0.75))


func _mountains() -> void:
	var s := ""
	var body := _down("#8fb7e2", "#cfe8f4", 60, 760)
	for m: Array in [[330, 190, 360], [1500, 170, 380], [930, 110, 430], [20, 290, 300], [640, 320, 280], [1230, 310, 300], [1780, 330, 260]]:
		for wrap in [-1920, 0, 1920]:
			var x: float = m[0] + wrap
			var top: float = m[1]
			var w: float = m[2]
			var low := 780.0
			if x + w < 0 or x - w > 1920:
				continue
			s += '<path d="M%f %f Q%f %f %f %f Q%f %f %f %f Z" fill="%s"/>' % [x - w, low, x - w * 0.2, top - 20, x, top, x + w * 0.2, top - 20, x + w, low, body]
			s += '<path d="M%f %f Q%f %f %f %f L%f %f Q%f %f %f %f Z" fill="#6f98cf" opacity="0.28"/>' % [x, top, x + w * 0.2, top - 20, x + w, low, x + w * 0.2, low, x - w * 0.12, top + 260, x, top]
			# snow, following the same slopes
			var a := _slope(x, top, -w, low, 0.33)
			var b := _slope(x, top, w, low, 0.33)
			s += '<path d="M%f %f Q%f %f %f %f Q%f %f %f %f L%f %f L%f %f L%f %f L%f %f L%f %f Z" fill="#ffffff" opacity="0.92"/>' % [
				a.x, a.y, lerpf(x, x - w * 0.2, 0.33), lerpf(top, top - 20, 0.33), x, top, lerpf(x, x + w * 0.2, 0.33), lerpf(top, top - 20, 0.33), b.x, b.y,
				lerpf(a.x, b.x, 0.8), b.y - 26, lerpf(a.x, b.x, 0.62), b.y + 14, lerpf(a.x, b.x, 0.46), b.y - 22, lerpf(a.x, b.x, 0.3), b.y + 12, lerpf(a.x, b.x, 0.16), b.y - 20]
	s += '<rect y="380" width="1920" height="380" fill="%s"/>' % _gradient('x1="0" y1="380" x2="0" y2="760"', [[0.0, "#e8f6fa", 0.0], [1.0, "#e8f6fa", 0.85]])
	_save("world/mountains", 1920, 760, s)


# A point part of the way down a mountainside (which is a quadratic curve).
func _slope(x: float, top: float, w: float, low: float, t: float) -> Vector2:
	return Vector2(x, top).bezier_interpolate(Vector2(x, top).lerp(Vector2(x + w * 0.2, top - 20), 2.0 / 3.0), Vector2(x + w, low).lerp(Vector2(x + w * 0.2, top - 20), 2.0 / 3.0), Vector2(x + w, low), t)


func _hills() -> void:
	var far := [[2, 90, 0.4], [5, 34, 1.9]]
	rng.seed = 21
	var s := ""
	for i in 34: # a wood along the ridge
		var x := 1920.0 * (i + rng.randf_range(0.1, 0.9)) / 34.0
		if sin(x / 1920.0 * TAU * 3.0) > -0.35:
			s += _tree(x, _ridge(210, far, x) + 16, rng.randf_range(0.34, 0.55), "#7cc4b4", "#5fae9f", "#5b9a90", 1920)
	s += _hill(640, 210, far, "#a9dfc4", "#7fc9ae", "#d3f3dc")
	_save("world/hills_far", 1920, 640, s)

	var near := [[3, 80, 2.2], [7, 22, 0.6]]
	s = ""
	for x: float in [90, 215, 300, 690, 800, 1075, 1330, 1445, 1500, 1790]:
		s += _tree(x, _ridge(190, near, x) + 14, rng.randf_range(0.62, 0.95), "#86d37c", "#4fa862", "#8a6a4c", 1920)
	s += _hill(480, 190, near, "#96dc86", "#5cb56b", "#cdf5ad")
	for i in 16: # soft patches of light on the slopes
		var x := rng.randf_range(120, 1800)
		s += _oval(x, _ridge(190, near, x) + rng.randf_range(70, 190), rng.randf_range(40, 90), rng.randf_range(9, 18), "#c4f0a4", 0.35)
	_save("world/hills_near", 1920, 480, s)


func _ridge(base: float, waves: Array, x: float) -> float:
	for w: Array in waves: # whole waves only, so the picture repeats without a seam
		base -= w[1] * sin(TAU * w[0] * x / 1920.0 + w[2])
	return base


func _hill(h: int, base: float, waves: Array, top_color: String, low_color: String, rim: String) -> String:
	var top := ""
	for x in range(-40, 1961, 20):
		top += "%s%d %.1f " % ["M" if x == -40 else "L", x, _ridge(base, waves, x)]
	return '<path d="%sL1960 %d L-40 %d Z" fill="%s"/><path d="%s" transform="translate(0 6)" fill="none" stroke="%s" stroke-width="12" opacity="0.8"/>' % [top, h, h, _down(top_color, low_color, base - 100, h), top, rim]


func _tree(x: float, y: float, size: float, light: String, dark: String, trunk: String, wrap: int) -> String:
	var s := ""
	for shift in [0, -wrap, wrap]:
		if x + shift < -120 or x + shift > wrap + 120:
			continue
		s += '<g transform="translate(%f %f) scale(%f)"><path d="M-9 6 Q-6 -40 -8 -70 L8 -70 Q6 -40 10 6 Z" fill="%s"/>' % [x + shift, y, size, trunk]
		for c: Array in [[-34, -88, 34], [34, -88, 34], [0, -124, 42], [0, -86, 38]]:
			s += '<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % [c[0], c[1], c[2], dark]
		for c: Array in [[-36, -95, 26], [28, -97, 24], [-5, -132, 33]]:
			s += '<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % [c[0], c[1], c[2], light]
		s += "</g>"
	return s


# ---------------------------------------------------------------- diamond, flying enemies, toilet

func _diamond() -> void:
	_save("world/diamond", 128, 128,
		'<path d="M36 18 H92 L120 50 L64 116 L8 50 Z" fill="%s" stroke="%s" stroke-width="9" stroke-linejoin="round"/>' % [_down("#b8f4ff", "#3aa8ee", 18, 116), LINE]
		+ '<path d="M36 18 L44 50 L64 116 L84 50 L92 18 L64 50 Z" fill="#ffffff" opacity="0.35"/>'
		+ '<path d="M12 50 H116 M36 20 L44 50 L64 112 L84 50 L92 20 M44 50 L64 20 L84 50" fill="none" stroke="#1f78c4" stroke-width="3.5" stroke-linejoin="round" opacity="0.75"/>'
		+ '<path d="M27 42 L41 26" stroke="#ffffff" stroke-width="7" stroke-linecap="round"/>')


# Strips of 320 px frames facing right, drawn like Kuku and Febri: flat colours, a thin brown outline, dots for eyes.
const INK := 'stroke="#4a241d" stroke-width="4.6" stroke-linejoin="round" stroke-linecap="round"'
const FLAPS := 8


func _face(left: float, right: float, y: float, cheeks: String) -> String:
	return ('<g stroke="none"><ellipse cx="%f" cy="%f" rx="17" ry="14" fill="%s"/><ellipse cx="%f" cy="%f" rx="13" ry="14" fill="%s"/><circle cx="%f" cy="%f" r="7.5" fill="#4a241d"/><circle cx="%f" cy="%f" r="7.5" fill="#4a241d"/></g>'
		% [left - 22, y + 24, cheeks, right + 20, y + 24, cheeks, left, y, right, y])


func _bird() -> void:
	var s := ""
	for i in FLAPS:
		var a := TAU * i / FLAPS
		var flap := sin(a) # 1 = wings up
		var puff := 1.0 + 0.035 * sin(a + 0.9)
		s += '<g transform="translate(%d %f) translate(160 210) rotate(%f) scale(%f %f) translate(-160 -210)" %s>' % [i * 320, 7.0 * sin(a + 0.5), 2.5 * sin(a + 1.2), puff, 2.0 - puff, INK]
		s += '<g transform="rotate(%f 84 214)"><path d="M92 196 Q60 176 40 186 Q34 198 52 204 Q34 210 40 224 Q62 236 94 226 Z" fill="#7fbfe8"/></g>' % (8.0 * sin(a + 2.4)) # tail
		s += '<g transform="rotate(%f 196 196)"><path d="M190 200 Q200 146 232 138 Q250 146 238 172 Q230 196 206 210 Z" fill="#7fbfe8"/></g>' % (-34.0 * flap + 24.0) # the wing behind
		s += '<path d="M146 286 q-2 12 -10 15 M146 286 q1 12 6 16 M182 286 q-2 12 -10 15 M182 286 q1 12 6 16" fill="none" stroke="#e59a3c"/>'
		s += '<path d="M150 124 Q138 98 154 88 Q160 98 160 110 Q168 90 184 94 Q184 110 172 124 Z" fill="#a9daf5"/>' # tuft
		s += '<path d="M72 206 C70 152 108 118 164 118 C222 118 254 154 254 204 C254 258 218 290 162 290 C106 290 74 258 72 206 Z" fill="#a9daf5"/>'
		s += '<path d="M116 268 C122 234 160 224 190 226 C222 228 240 238 240 250 C222 278 196 287.500 162 287.500 C144 287.500 128 282 116 268 Z" fill="#fffaf0" stroke="none"/>'
		s += _face(158, 214, 188, "#ffb9b3")
		s += '<path d="M174 196 Q188 188 202 197 Q196 214 186 214 Q177 212 174 196 Z" fill="#ffc466" stroke-width="4"/><path d="M175 200 Q188 205 201 200" fill="none" stroke-width="3.2"/>'
		s += '<path d="M144 172 l16 5 M224 172 l-14 5" fill="none" stroke-width="4"/>'
		s += '<g transform="rotate(%f 128 212)"><path d="M136 204 Q112 178 74 184 Q56 192 66 208 Q58 218 74 226 Q76 238 94 238 Q124 242 140 222 Z" fill="#8ecbf0"/><path d="M84 208 Q94 206 102 210 M88 224 Q98 220 106 223" fill="none" stroke-width="3.4"/></g></g>' % (52.0 * flap - 6.0)
	_save("characters/bird_fly", 320 * FLAPS, 320, s)


# An arm or leg, in two layers, so that it can grow out of the body without a line between them.
func _limb(from: Vector2, to: Vector2, width: float, color: String) -> String:
	return '<path d="M%f %f L%f %f" fill="none" stroke="%s" stroke-width="%f" stroke-linecap="round"/>' % [from.x, from.y, to.x, to.y, color, width]


# Walks like Bubu, Dudu and Febri: the legs cross under a body that bobs, and the arms swing the other way.
# step: where in the walk (0 to TAU); at 0 the near leg is in front. lean: degrees. mouth: 0 smiling, 1 cheeks full, 2 breathing fire.
func _dragon_frame(at: int, step: float, lean: float, mouth: int, walking: float) -> String:
	const DARK := "#4a241d"
	var skin := "#a9d99b"
	var orange := "#f9bd7a"
	var bob := 4.5 * walking * cos(step * 2.0) # lowest when both feet are down
	var upper := '<g transform="translate(%f %f) rotate(%f 160 270)">' % [2.0 * walking, bob, lean + walking * (3.0 + 2.5 * cos(step))]
	var s := '<g transform="translate(%d 0)" %s>' % [at * 320, INK]
	s += upper
	s += '<g transform="rotate(%f 112 252)"><path d="M120 232 Q82 254 62 230 Q54 216 58 202 L42 206 Q42 184 62 170 Q82 184 82 202 L72 202 Q72 218 84 222 Q100 224 114 206 Z" fill="%s"/><path d="M42 206 Q42 184 62 170 Q82 184 82 202 Q62 212 42 206 Z" fill="%s"/></g>' % [9.0 * walking * sin(step - 0.6), skin, orange]
	s += '<g transform="rotate(%f 120 206)"><path d="M126 212 Q112 168 68 162 Q58 164 62 174 Q70 180 68 190 Q80 188 86 200 Q98 198 104 212 Q114 210 126 218 Z" fill="%s"/></g>' % [9.0 * sin(step * 2.0) - 4.0, orange]
	var arms := [] # near, far: where the paws are
	for side: float in [1.0, -1.0]:
		var swing := deg_to_rad(side * 52.0 * walking * cos(step) + (0.0 if walking else side * 16.0) - 8.0 * walking)
		arms.append(Vector2(-sin(swing), cos(swing)) * 31.0)
	var far_arm := Vector2(196, 207)
	for look: Array in [[DARK, 28.6], [skin, 19.4]]:
		s += _limb(far_arm, far_arm + arms[1], look[1], look[0])
	s += "</g>"
	var legs := [] # near, far: hip and foot
	for side: float in [1.0, -1.0]:
		var foot := Vector2(160 + (side * 32.0 * cos(step) if walking else side * -21.0), 288.0 - 15.0 * walking * maxf(-side * sin(step), 0.0)) # lifted on its way forward
		legs.append([Vector2(160 - side * 5.0 + (0.0 if walking else side * -14.0), 252 + bob), foot])
	var layers := ["", ""]
	for leg in 2:
		for look: Array in [[0, DARK, 4.6], [1, skin, 0.0]]:
			var foot: Vector2 = legs[leg][1]
			layers[look[0]] += _limb(legs[leg][0], foot, 25.0 + 2.0 * look[2], look[1])
			layers[look[0]] += '<ellipse cx="%f" cy="%f" rx="%f" ry="%f" fill="%s" stroke="none"/>' % [foot.x + 5.0, foot.y + 1.5, 17.0 + look[2], 11.5 + look[2], look[1]]
		if leg == 0: # the far leg comes first in the picture, so that the near one covers it
			layers.append_array(layers.slice(0, 2))
			layers[0] = ""
			layers[1] = ""
	s += layers[0] + layers[1]
	var body := '<path d="M124 178 C108 206 101 236 107 256 C112 272 132 278 160 278 C188 278 207 272 212 256 C218 236 211 206 197 178 Z" fill="%s" stroke="%s" stroke-width="%s"/>'
	s += layers[2] + upper + body % [DARK, DARK, "9.2"] + "</g>" + layers[3] + upper + body % [skin, "none", "0"]
	s += '<path d="M150 194 C139 218 139 244 149 262 Q175 268 201 260 C210 240 206 214 196 192 Z" fill="#fff3d2" stroke="none"/><path d="M146 219 Q174 225 205 218 M146 242 Q174 248 206 241" fill="none" stroke="#e8cf9c" stroke-width="3.6"/>'
	var near_arm := Vector2(127, 207)
	for look: Array in [[DARK, 28.6], [skin, 19.4]]:
		s += _limb(near_arm, near_arm + arms[0], look[1], look[0])
	s += '<circle cx="126" cy="203" r="15" fill="%s" stroke="none"/>' % skin # no line at the shoulder
	s += '<g transform="rotate(%f 160 190)">' % (3.2 * walking * cos(step - 0.8) - 2.0 * walking)
	s += '<path d="M92 86 q-24 -8 -30 8 q2 15 20 17 Z M76 116 q-24 -2 -27 14 q6 14 25 10 Z M74 148 q-21 4 -18 19 q9 9 26 0 Z" fill="%s"/>' % orange
	s += '<path d="M112 70 Q98 44 110 26 Q130 34 140 60 Z M196 58 Q202 32 222 24 Q232 46 222 70 Z" fill="#fff3d2"/>'
	s += '<path d="M72 130 C70 80 106 52 162 52 C220 52 248 86 248 126 C250 136 262 144 261 160 C258 184 232 191 200 192 L122 192 C88 190 74 164 72 130 Z" fill="%s"/>' % skin
	s += _face(162, 222, 132, "#ffaa9c")
	s += '<path d="M147 113 l17 6 M236 113 l-15 6" fill="none" stroke-width="4"/><circle cx="188" cy="143" r="2.6" fill="#4a241d" stroke="none"/><circle cx="198" cy="143" r="2.600" fill="#4a241d" stroke="none"/>'
	s += ['<path d="M179 156 q3 8 9 5 q4 -2 5 -6 q1 4 5 6 q6 3 9 -5" fill="none" stroke-width="4"/><path d="M182 162 l4 7 l4 -6 Z" fill="#ffffff" stroke-width="3"/>',
		'<circle cx="193" cy="161" r="4.5" fill="#4a241d" stroke="none"/><path d="M140 150 q-9 12 2 24 M246 150 q9 12 -1 24" fill="none" stroke-width="3.6"/>',
		'<ellipse cx="196" cy="164" rx="18" ry="15" fill="#8f2f35"/><ellipse cx="198" cy="172" rx="10" ry="5.5" fill="#ff8f8a" stroke="none"/>'][mouth]
	return s + "</g></g></g>"


func _dragon() -> void:
	var s := ""
	for i in FLAPS:
		s += _dragon_frame(i, TAU * i / FLAPS, 0.0, 0, 1.0)
	_save("characters/dragon_walk", 320 * FLAPS, 320, s)
	s = ""
	var blow := [[-4, 1], [-9, 1], [8, 2], [11, 2], [9, 2], [3, 0]] # leans back, then blows
	for i in blow.size():
		s += _dragon_frame(i, 0.5 * i, blow[i][0], blow[i][1], 0.0)
	_save("characters/dragon_fire", 320 * blow.size(), 320, s)
	_save("effects/fireball", 128, 96, # flies to the right
		'<path d="M84 12 Q120 16 119 48 Q120 80 84 84 Q52 86 10 72 Q28 66 34 58 Q18 54 8 42 Q28 43 36 35 Q30 28 18 20 Q54 9 84 12 Z" fill="#ff9d6b" stroke="#4a241d" stroke-width="5" stroke-linejoin="round"/><path d="M86 26 Q108 28 107 49 Q107 70 84 71 Q64 70 48 60 Q58 54 56 47 Q58 34 86 26 Z" fill="#ffdf87"/><circle cx="90" cy="49" r="10" fill="#fffbe6"/>')


# Traced from the toilet in dudu_pooping.gif, in that picture's own coordinates (172 x 200), so that Dudu fits on it exactly.
func _toilet_picture() -> String:
	var line := 'stroke="#7f8a90" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"'
	var foot := ('<g %s><path d="M84 180 Q92 198 80 207 H160 Q152 194 158 174 Z" fill="#dfeef3"/><path d="M68 208 Q68 202 78 202 H160 Q170 202 170 208 V211 Q170 216 160 216 H78 Q68 216 68 211 Z" fill="#eef8fb"/>' % line
		+ '<circle cx="80" cy="209" r="2.2" fill="#b9c6cc" stroke-width="1.5"/><circle cx="158" cy="209" r="2.2" fill="#b9c6cc" stroke-width="1.5"/></g>')
	return foot + ('<g %s><path d="M150 131 L158 129 L168 133 Q169 146 166 158 L158 178 Q154 184 144 187 Q122 196 102 196 Q82 195 73 182 Q64 170 58 154 L120 130 Z" fill="#eef8fb"/>' % line
		+ '<path d="M158 137 L168 133 M153 160 L150 182" fill="none"/>'
		+ '<path d="M126 147 C112 116 118 82 142 78 C160 76 168 92 164 112 L154 152 Z" fill="#dfeef3"/><path d="M126 146 C113 116 119 85 139 81 C154 79 161 92 158 110 L149 149 Z" fill="#f7fdff"/>' # the lid
		+ '<g transform="rotate(-8 105 155)"><ellipse cx="105" cy="159" rx="49" ry="18.500" fill="#dfeef3"/><ellipse cx="105" cy="154" rx="49" ry="18.500" fill="#ffffff"/><ellipse cx="103" cy="154" rx="32" ry="10.500" fill="#bfe3ef"/></g></g>')


func _toilet() -> void:
	# It stands on a stone slab let into the grass
	var slab := '<ellipse cx="117" cy="220" rx="96" ry="15" fill="#3a2412" opacity="0.28"/><g stroke="#75665a" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">'
	slab += '<path d="M34 218 H200 V225 Q200 231 193 231 H41 Q34 231 34 225 Z" fill="#a89a8c"/><path d="M54 200 H180 Q184 200 187 204 L199 215 Q202 221 195 221 H39 Q32 221 35 215 L47 204 Q50 200 54 200 Z" fill="#d9cfc2"/>'
	slab += '<path d="M94 201 L86 220 M140 201 L148 220 M41 210.500 H193" fill="none" stroke="#b3a597" stroke-width="2"/></g><ellipse cx="119" cy="214.500" rx="62" ry="5" fill="#3a2412" opacity="0.3"/>'
	_save("world/toilet", 672, 717, '<g transform="scale(3) translate(26 0)">%s</g>' % (slab + _toilet_picture()))
	# The roll that flies to him, like the one in his paws
	_save("world/paper", 84, 84, '<g transform="scale(1.2)" %s><path d="M8 14 V54 Q8 62 35 62 Q62 62 62 54 V14 Z" fill="#ffffff"/><ellipse cx="35" cy="14" rx="27" ry="8" fill="#ffffff"/><ellipse cx="35" cy="14" rx="9" ry="3" fill="#9c9c9c" stroke="none"/><path d="M46 28 v5 M46 40 v5 M46 52 v4" stroke-width="3"/></g>' % INK)
	# What Dudu is thinking of
	var cloud := ""
	for look: Array in [[4, "#4a241d"], [0, "#ffffff"]]:
		for p: Array in [[62, 78, 44], [112, 58, 48], [162, 76, 46], [84, 120, 44], [140, 122, 46], [62, 186, 14], [44, 214, 8]]:
			cloud += '<circle cx="%d" cy="%d" r="%d" fill="%s"/>' % [p[0], p[1], p[2] + look[0], look[1]]
	_save("ui/thought", 220, 230, cloud + '<g transform="translate(2 -42) scale(0.95)">%s</g>' % _toilet_picture())


# ---------------------------------------------------------------- racing

# The karts are as big as the bears' own pictures (320 px a frame), so the outlines are equally thick.
func _racing() -> void:
	for look: Array in [["bubu", "#ffa9c6", "#f0608f", "#ffd9e6"], ["dudu", "#9ad4f5", "#4a9ade", "#d8f0ff"]]:
		var s := '<g %s><path d="M34 132 L12 128 M34 146 L10 146" stroke-width="13"/><path d="M34 132 L13 128 M34 146 L11 146" stroke="#c9c2d6" stroke-width="5"/>' % INK # exhaust
		s += '<path d="M36 176 C22 160 20 104 38 84 C50 72 72 76 80 98 C86 112 98 116 118 116 L200 116 C216 116 220 106 236 102 C272 94 318 104 336 134 C348 154 344 178 326 184 L56 186 Q42 184 36 176 Z" fill="%s"/>' % _down(look[1], look[2], 80, 186)
		s += '<path d="M48 98 Q56 88 66 98 M240 116 Q276 108 306 124" fill="none" stroke="#ffffff" stroke-width="7" opacity="0.75"/>'
		s += '<path d="M42 160 H336" fill="none" stroke="%s" stroke-width="9" opacity="0.9"/>' % look[3]
		s += '<ellipse cx="326" cy="138" rx="11" ry="14" fill="#fff3b8"/><path d="M318 170 H346 Q356 178 346 187 H318 Q310 178 318 170 Z" fill="#fff6d6"/>'
		s += '<circle cx="158" cy="146" r="25" fill="#fff6d6"/><path d="%s" transform="translate(158 148) scale(0.55)" fill="%s" stroke="none"/></g>' % [HEART, look[2]]
		_save("race/kart_" + look[0], 360, 200, s)
	var wheel := '<g %s><circle cx="40" cy="40" r="35" fill="#6b5560"/><circle cx="40" cy="40" r="20" fill="#fff6d6"/>' % INK
	for i in 5:
		wheel += '<path d="M40 40 L%f %f" stroke-width="4"/>' % [40 + 16 * cos(TAU * i / 5), 40 + 16 * sin(TAU * i / 5)]
	_save("race/wheel", 80, 80, wheel + '<circle cx="40" cy="40" r="6" fill="#ffd35c"/></g>')
	_save("race/shadow", 200, 40, _oval(100, 20, 96, 17, "#3a2412", 0.3))
	# Lies flat on the road
	var pad := '<path d="M34 6 H246 L226 50 H8 Z" fill="%s" stroke="%s" stroke-width="5" stroke-linejoin="round"/>' % [_across("#f0608f", "#ffa9c6", 0, 250, 1, 1), LINE]
	for x: int in [48, 104, 160]:
		pad += '<path d="M%d 14 H%d L%d 28 L%d 42 H%d L%d 28 Z" fill="#fff6d6"/>' % [x, x + 24, x + 42, x + 12, x - 12, x + 18]
	_save("race/boost", 254, 56, pad)
	_save("ui/padlock", 128, 128, '<g stroke="%s" stroke-width="8" stroke-linejoin="round"><path d="M34 62 V44 C34 4 94 4 94 44 V62 H78 V46 C78 26 50 26 50 46 V62 Z" fill="#d9d4e4"/><rect x="18" y="56" width="92" height="64" rx="16" fill="%s"/></g><path d="M30 68 H72" stroke="#ffffff" stroke-width="7" stroke-linecap="round" opacity="0.7"/><path d="%s" transform="translate(64 90) scale(0.6)" fill="%s"/>' % [LINE, _down("#ffe07a", "#f5ac2c", 56, 120), HEART, LINE])
	_road()


# One piece of road that repeats, bent over the hills by track.gd: grass, the road, grass hanging over the edge, soil.
func _road() -> void:
	const W := 384
	var before := rng.state # the other pictures stay as they are
	rng.seed = 5
	var s := '<rect y="110" width="384" height="402" fill="#cf9259"/>'
	for i in 16:
		var at := Vector2(rng.randf_range(30, W - 30), rng.randf_range(185, 490))
		s += _oval(at.x, at.y, rng.randf_range(12, 24), rng.randf_range(5, 8), "#b87a45", 0.7)
	for i in 9:
		var at := Vector2(rng.randf_range(20, W - 20), rng.randf_range(185, 480))
		s += '<ellipse cx="%f" cy="%f" rx="6" ry="4.500" fill="#fbe0bd" stroke="#8a5531" stroke-width="1.6"/>' % [at.x, at.y]
	s += '<rect y="140" width="384" height="34" fill="#9a6239" opacity="0.35"/>'
	var edge := "M-20 90 H404 V146 H384 "
	for i in 8:
		edge += "Q%d %d %d 146 " % [W - i * 48 - 24, 186 if i % 2 else 176, W - (i + 1) * 48]
	s += '<path d="%sH-20 Z" fill="%s" stroke="#2f8a3e" stroke-width="4"/><rect y="98" width="384" height="8" fill="#c9f58d"/>' % [edge, _down("#8be35f", "#47ae47", 100, 180)]
	s += '<rect y="8" width="384" height="22" fill="#7fd866"/><rect y="6" width="384" height="6" fill="#d8fb9c"/>'
	s += '<rect y="28" width="384" height="72" fill="%s"/><rect y="28" width="384" height="5" fill="%s"/><rect y="96" width="384" height="5" fill="%s"/>' % ([_down("#c3cde8", "#9daad2", 28, 100), "#7f8dba", "#7f8dba"] if theme == "_snow" else [_down("#f3d9b0", "#e6bf8b", 28, 100), "#c08a5a", "#c08a5a"])
	for x: int in [30, 158, 286]:
		s += '<path d="M%d 60 h58 l-5 8 h-58 Z" fill="#fff6d6"/>' % x
	var colors := defs
	_save("race/road", W, 512, s)
	defs = colors + '<clipPath id="shelf"><rect width="384" height="204"/></clipPath>' # the high roads: only a thin layer of soil
	_save("race/shelf", W, 208, '<g clip-path="url(#shelf)">%s</g><rect y="198" width="384" height="6" fill="#7a4a2a"/>' % s)
	rng.state = before


# ---------------------------------------------------------------- helpers

func _oval(x: float, y: float, rx: float, ry: float, fill: String, alpha := 1.0) -> String:
	return '<ellipse cx="%.2f" cy="%.2f" rx="%.2f" ry="%.2f" fill="%s" opacity="%.2f"/>' % [x, y, rx, ry, fill, alpha]


func _gradient(line: String, stops: Array) -> String:
	ids += 1
	defs += '<linearGradient id="g%d" gradientUnits="userSpaceOnUse" %s>' % [ids, line]
	for s: Array in stops:
		defs += '<stop offset="%f" stop-color="%s" stop-opacity="%f"/>' % s
	defs += "</linearGradient>"
	return "url(#g%d)" % ids


func _down(from: String, to: String, y1: float, y2: float) -> String:
	return _gradient('x1="0" y1="%f" x2="0" y2="%f"' % [y1, y2], [[0.0, from, 1.0], [1.0, to, 1.0]])


func _across(from: String, to: String, x1: float, x2: float, a1: float, a2: float) -> String:
	return _gradient('x1="%f" y1="0" x2="%f" y2="0"' % [x1, x2], [[0.0, from, a1], [1.0, to, a2]])


func _glow(color: String, x: float, y: float, r: float, alpha: float) -> String:
	ids += 1
	defs += '<radialGradient id="g%d" gradientUnits="userSpaceOnUse" cx="%f" cy="%f" r="%f"><stop offset="0" stop-color="%s" stop-opacity="%f"/><stop offset="1" stop-color="%s" stop-opacity="0"/></radialGradient>' % [ids, x, y, r, color, alpha, color]
	return "url(#g%d)" % ids


func _clip(path: String) -> String:
	ids += 1
	defs += '<clipPath id="g%d"><path d="%s"/></clipPath>' % [ids, path]
	return "url(#g%d)" % ids


func _save(file: String, w: int, h: int, body: String) -> void:
	for color: String in palette:
		body = body.replace(color, palette[color])
		defs = defs.replace(color, palette[color])
	var image := Image.new()
	var err := image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d"><defs>%s</defs>%s</svg>' % [w, h, w, h, defs, body])
	defs = ""
	assert(err == OK and image.get_size() == Vector2i(w, h), "could not draw " + file)
	image.save_png("res://assets/%s%s.png" % [file, theme])
