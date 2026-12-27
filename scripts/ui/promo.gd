class_name Promo
extends CanvasLayer
# The window for a promo code, opened from the skin shop. The codes and their limits are kept online, by tools/promo/worker.js.
# It has its own letter buttons, because the keyboard of a phone doesn't come up for a web game.

signal closed

const KEYS := ["1234567890", "QWERTYUIOP", "ASDFGHJKL", "ZXCVBNM"]

static var server := "https://bubu-promo.istyrone-games.workers.dev" # the address of the online counter; without one the shop has no promo button

var asked := "" # the code we are waiting for

@onready var code: LineEdit = $Panel/Code


func _ready() -> void:
	for row in KEYS.size():
		for key: String in KEYS[row]:
			_add_key(row, key, code.insert_text_at_caret.bind(key))
	_add_key(KEYS.size() - 1, "Erase", code.delete_char_at_caret)
	code.text_changed.connect(_on_typed)
	code.text_submitted.connect(func(_text: String) -> void: _redeem())
	$Panel/Redeem.pressed.connect(_redeem)
	$Panel/Close.pressed.connect(_close)
	$Request.request_completed.connect(_on_answer)
	$Panel.scale = Vector2.ONE * minf(get_viewport().get_visible_rect().size.y / 960.0, 1.0)
	code.edit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled() # or Esc would also close the shop
		_close()


func _add_key(row: int, text: String, action: Callable) -> void:
	var key := Button.new()
	key.name = text
	key.text = text
	key.custom_minimum_size = Vector2(110 if text.length() == 1 else 180, 96)
	key.pressed.connect(action)
	$Panel/Keys.get_child(row).add_child(key)


func _on_typed(text: String) -> void:
	var at := code.caret_column
	code.text = text.to_upper()
	code.caret_column = at


func _redeem() -> void:
	if asked:
		return
	var typed := code.text.to_upper().replace(" ", "")
	if not RegEx.create_from_string("^[A-Z0-9]{3,16}$").search(typed):
		$Panel/Message.text = "This code doesn't exist"
	elif typed in Levels.stored("promo", "used", []):
		$Panel/Message.text = "You already used this code"
	elif $Request.request("%s/?code=%s&device=%s" % [server, typed, _device()], [], HTTPClient.METHOD_POST) == OK:
		asked = typed
		$Panel/Message.text = "One moment..."
	else:
		$Panel/Message.text = "No connection. Try again later"


# A random name for this device, so that asking again after a lost answer isn't counted twice.
func _device() -> String:
	var device: String = Levels.stored("promo", "device", "")
	if not device:
		device = Crypto.new().generate_random_bytes(16).hex_encode()
		Levels.store("promo", "device", device)
	return device


func _on_answer(_result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var answer: Variant = JSON.parse_string(body.get_string_from_utf8()) if status == 200 else null
	if answer is Dictionary and answer.get("diamonds") is float:
		Levels.store("promo", "used", Levels.stored("promo", "used", []) + [asked])
		Skins.earn(int(answer.diamonds))
		$Panel/Message.text = "You got %d diamonds!" % answer.diamonds
		code.clear()
	elif status == 404 or status == 400:
		$Panel/Message.text = "This code doesn't exist"
	elif status == 410:
		$Panel/Message.text = "This code is all used up"
	else:
		$Panel/Message.text = "No connection. Try again later"
	asked = ""


func _close() -> void:
	closed.emit()
	queue_free()
