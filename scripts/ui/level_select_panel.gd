extends CanvasLayer
## Autoload ("LevelSelectPanel"). A grid of every room, so a player who closed
## the tab can jump back to where they were instead of replaying from room 1.
##
## Tiles are built in code rather than laid out in the scene, so the grid always
## matches Progress.total_rooms() — adding a level to ResultScreen's LEVEL_ORDER
## makes a tile appear here with no scene editing.
##
## Rooms past the furthest one reached are shown but locked: the player can see
## how much game is left without being able to skip to the end.

const COLOR_OPEN := Color(0.0, 0.898, 1.0)      # cyan — playable
const COLOR_DONE := Color(0.24, 1.0, 0.65)      # mint — already cleared
const COLOR_LOCKED := Color(0.42, 0.46, 0.56)   # grey — not reached yet
const COLOR_MUTED := Color(0.62, 0.68, 0.82)

@onready var _panel: Control = %Panel
@onready var _grid: GridContainer = %Grid
@onready var _summary: Label = %Summary

var _font: FontFile

func _ready() -> void:
	_panel.visible = false
	_font = load("res://assets/fonts/BubblegumSans-Regular.ttf")

func open() -> void:
	_rebuild()
	_panel.visible = true

func is_open() -> bool:
	return _panel.visible

func _on_back_pressed() -> void:
	_panel.visible = false

func _rebuild() -> void:
	for child in _grid.get_children():
		child.queue_free()

	var total := Progress.total_rooms()
	var cleared := 0
	for room in range(1, total + 1):
		if Progress.best_score.has(room):
			cleared += 1
		_grid.add_child(_make_tile(room))

	_summary.text = "%d of %d rooms cleared   ·   furthest reached: room %d" % [
		cleared, total, Progress.unlocked]

func _make_tile(room: int) -> Control:
	var unlocked: bool = Progress.is_unlocked(room)
	var done: bool = Progress.best_score.has(room)
	var accent: Color = COLOR_DONE if done else (COLOR_OPEN if unlocked else COLOR_LOCKED)

	var button := Button.new()
	button.custom_minimum_size = Vector2(128, 92)
	button.disabled = not unlocked
	button.focus_mode = Control.FOCUS_ALL
	button.tooltip_text = "Room %d" % room if unlocked else "Reach room %d to unlock" % room

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.03, 0.06, 0.92) if unlocked else Color(0.03, 0.035, 0.05, 0.75)
	style.set_border_width_all(2)
	style.border_color = Color(accent, 0.9 if unlocked else 0.35)
	style.set_corner_radius_all(10)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0

	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent.r, accent.g, accent.b, 0.16)
	hover.shadow_color = Color(accent, 0.35)
	hover.shadow_size = 8

	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("disabled", style)

	# The label sits in its own centred VBox on top of the button, because a
	# Button's own text is a single line and each tile needs three.
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	button.add_child(box)

	var number := Label.new()
	number.text = str(room)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font:
		number.add_theme_font_override("font", _font)
	number.add_theme_font_size_override("font_size", 30)
	number.add_theme_color_override("font_color", accent)
	box.add_child(number)

	var detail := Label.new()
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 13)
	if not unlocked:
		detail.text = "LOCKED"
		detail.add_theme_color_override("font_color", COLOR_LOCKED)
	elif done:
		detail.text = "%d pts" % int(Progress.best_score[room])
		detail.add_theme_color_override("font_color", COLOR_MUTED)
	else:
		detail.text = "NEW"
		detail.add_theme_color_override("font_color", COLOR_OPEN)
	box.add_child(detail)

	var time_label := Label.new()
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", 13)
	time_label.add_theme_color_override("font_color", COLOR_MUTED)
	time_label.text = Progress.format_time(Progress.best_time[room]) if Progress.best_time.has(room) else ""
	box.add_child(time_label)

	if unlocked:
		button.pressed.connect(_on_room_pressed.bind(room))
	return button

func _on_room_pressed(room: int) -> void:
	var path := Progress.path_for(room)
	if path.is_empty():
		return
	_panel.visible = false
	# Jumping in mid-game starts a fresh run total, so a room-7 start can't
	# inherit points the player never actually earned this session.
	ScoreManager.reset_run()
	Versus.stop()
	LevelFlow.go_to_level(path)

func _on_reset_pressed() -> void:
	Progress.reset()
	_rebuild()
