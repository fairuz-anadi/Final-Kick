extends Control
## Title screen. Three options: MAIN MENU, PLAY, QUIT.
##
## PLAY opens a two-step setup instead of jumping straight in:
##   1. How many players? (1 = solo, 2-4 = local hot-seat) then START
##   2. Type a name for each player, then KICK OFF
##
## Space (the "kick" action) also opens setup, so the first input the game
## teaches is the same one the whole game runs on — but only while no panel
## or overlay is already up.

@export var start_scene: String = "res://scenes/levels/level_1.tscn"

@onready var _setup: Control = %SetupPanel
@onready var _step_count: Control = %StepCount
@onready var _step_names: Control = %StepNames
@onready var _count_buttons: HBoxContainer = %CountButtons
@onready var _count_hint: Label = %CountHint
@onready var _name_rows: VBoxContainer = %NameRows
@onready var _warning: Label = %SetupWarning
@onready var _go_button: Button = %GoButton
@onready var _back_button: Button = %BackButton

## 1 = solo. 2-4 = hot-seat match.
var _players: int = 1
var _name_edits: Array[LineEdit] = []

const PLAYER_COLORS := [
	Color(0.0, 0.898, 1.0),    # P1 cyan
	Color(1.0, 0.239, 0.506),  # P2 pink
	Color(0.24, 1.0, 0.65),    # P3 mint
	Color(1.0, 0.714, 0.153),  # P4 amber
]

func _ready() -> void:
	_setup.visible = false
	# Arriving at the title always releases the previous session — a new group
	# at the same machine gets a clean slate.
	Leaderboard.pending_name = ""
	Versus.stop()
	for i in _count_buttons.get_child_count():
		var b := _count_buttons.get_child(i) as Button
		if b:
			b.pressed.connect(_on_count_chosen.bind(i + 1))

func _unhandled_input(event: InputEvent) -> void:
	if _setup.visible:
		if event.is_action_pressed("ui_cancel"):
			_on_back_pressed()
		return
	if _any_overlay_open():
		return
	if event.is_action_pressed("kick"):
		_on_play_pressed()

func _any_overlay_open() -> bool:
	return MainMenuPanel.is_open() or LeaderboardPanel.is_open() \
		or SettingsPanel.is_open() or DifficultyPanel.is_open() \
		or InstructionsPanel.is_open() or StoryPanel.is_open() \
		or LevelSelectPanel.is_open() or CommentPanel.is_open()

# --- Step 1: how many players ------------------------------------------

func _on_play_pressed() -> void:
	_players = 1
	_warning.visible = false
	_show_step(true)
	_setup.visible = true
	_refresh_count_buttons()

func _show_step(counting: bool) -> void:
	_step_count.visible = counting
	_step_names.visible = not counting
	_go_button.text = ">>  START" if counting else ">>  KICK OFF"

func _on_count_chosen(count: int) -> void:
	_players = count
	_warning.visible = false
	_refresh_count_buttons()

func _refresh_count_buttons() -> void:
	for i in _count_buttons.get_child_count():
		var b := _count_buttons.get_child(i) as Button
		if b == null:
			continue
		var chosen: bool = (i + 1) == _players
		b.button_pressed = chosen
		b.add_theme_color_override("font_color",
			PLAYER_COLORS[i] if chosen else Color(0.72, 0.76, 0.84))
	_count_hint.text = "One player, one run at the leaderboard." if _players == 1 \
		else "%d players share one keyboard and take turns on each room." % _players

# --- Step 2: names ------------------------------------------------------

func _build_name_rows() -> void:
	for child in _name_rows.get_children():
		child.queue_free()
	_name_edits.clear()

	var font: FontFile = load("res://assets/fonts/BubblegumSans-Regular.ttf")
	for i in _players:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 20)
		_name_rows.add_child(row)

		var tag := Label.new()
		tag.text = "P%d" % (i + 1) if _players > 1 else "YOU"
		tag.custom_minimum_size = Vector2(76, 0)
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if font:
			tag.add_theme_font_override("font", font)
		tag.add_theme_font_size_override("font_size", 28)
		tag.add_theme_color_override("font_color", PLAYER_COLORS[i])
		row.add_child(tag)

		var edit := LineEdit.new()
		edit.custom_minimum_size = Vector2(360, 58)
		edit.add_theme_font_size_override("font_size", 24)
		edit.max_length = 16
		edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
		edit.placeholder_text = "Name for player %d..." % (i + 1) if _players > 1 \
			else "What should I call you..."
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.text_changed.connect(_on_any_name_changed)
		edit.text_submitted.connect(func(_t: String): _on_go_pressed())
		row.add_child(edit)
		_name_edits.append(edit)

	if not _name_edits.is_empty():
		_name_edits[0].call_deferred("grab_focus")

func _on_any_name_changed(_text: String = "") -> void:
	_go_button.disabled = not _names_valid()
	if _names_valid():
		_warning.visible = false

func _names_valid() -> bool:
	for edit in _name_edits:
		if edit.text.strip_edges().is_empty():
			return false
	return true

# --- Buttons ------------------------------------------------------------

## GO advances step 1 -> step 2, then starts the game from step 2.
func _on_go_pressed(_text: String = "") -> void:
	if _step_count.visible:
		_show_step(false)
		_build_name_rows()
		_on_any_name_changed()
		return

	if not _names_valid():
		_warning.text = "EVERY PLAYER NEEDS A NAME" if _players > 1 \
			else "TYPE A NAME TO CONTINUE"
		_warning.visible = true
		for edit in _name_edits:
			if edit.text.strip_edges().is_empty():
				edit.grab_focus()
				break
		return

	ScoreManager.reset_run()
	if _players > 1:
		var entered: Array[String] = []
		for edit in _name_edits:
			entered.append(edit.text.strip_edges())
		Versus.start(entered)
		Leaderboard.pending_name = ""
	else:
		Versus.stop()
		Leaderboard.pending_name = _name_edits[0].text.strip_edges()
	SceneTransition.go(start_scene)

## BACK steps names -> count, then count -> closed.
func _on_back_pressed() -> void:
	if _step_names.visible:
		_show_step(true)
		_warning.visible = false
		_refresh_count_buttons()
		return
	_setup.visible = false

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_main_menu_pressed() -> void:
	MainMenuPanel.open()
