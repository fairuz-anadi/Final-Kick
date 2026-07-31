extends Control
## Title screen. Entry point of the game — Start prompts for a leaderboard
## name first, then loads the current playable level. Space (the "kick"
## action) also starts, so the first input the game teaches is the same one
## the whole game runs on — but only while the name prompt isn't up.
##
## 2 PLAYERS opens the same prompt with a second name field, and starts a
## local hot-seat duel instead of a solo run (see versus.gd).

@export var start_scene: String = "res://scenes/levels/level_1.tscn"

@onready var _name_prompt: Control = %NamePrompt
@onready var _prompt_title: Label = %Title
@onready var _name_edit: LineEdit = %NameEdit
@onready var _name_edit_2: LineEdit = %NameEdit2
@onready var _go_button: Button = %GoButton
@onready var _name_warning: Label = %NameWarning

## True while the prompt is collecting two names for a hot-seat match.
var _versus_mode: bool = false

func _ready() -> void:
	_name_prompt.visible = false
	# Arriving at the title (fresh boot, quitting a run mid-way, or finishing
	# one) always releases the previous player's name — the next run must
	# enter its own, so a new player at the same machine gets a clean slate.
	# A hot-seat match never survives leaving the title either.
	Leaderboard.pending_name = ""
	Versus.stop()
	_name_edit.text = ""
	_name_edit_2.text = ""
	_name_edit.text_changed.connect(_on_name_text_changed)
	_name_edit_2.text_changed.connect(_on_name_text_changed)
	_on_name_text_changed("")

## The run can't start without a name: START stays dead until every visible
## name field has something in it (both of them in 2-player mode), and lights
## up as soon as they do. Typing also clears any earlier warning.
func _on_name_text_changed(_new_text: String = "") -> void:
	_go_button.disabled = not _names_valid()
	if _names_valid():
		_name_warning.visible = false

func _names_valid() -> bool:
	if _name_edit.text.strip_edges().is_empty():
		return false
	if _versus_mode and _name_edit_2.text.strip_edges().is_empty():
		return false
	return true

func _unhandled_input(event: InputEvent) -> void:
	# The Space-to-start shortcut stays dead while the name prompt OR any
	# overlay (main menu, leaderboard, settings, …) is up — otherwise Space
	# opens the name prompt hidden UNDER the overlay and steals keyboard
	# focus, and the next Enter launches the game mid-menu.
	if _name_prompt.visible:
		# Escape backs out of the prompt — same as its BACK button.
		if event.is_action_pressed("ui_cancel"):
			_on_name_back_pressed()
		return
	if _any_overlay_open():
		return
	if event.is_action_pressed("kick"):
		_on_start_pressed()

func _any_overlay_open() -> bool:
	return MainMenuPanel.is_open() or LeaderboardPanel.is_open() \
		or SettingsPanel.is_open() or DifficultyPanel.is_open() \
		or InstructionsPanel.is_open() or StoryPanel.is_open()

func _on_start_pressed() -> void:
	_open_prompt(false)

func _on_two_player_pressed() -> void:
	_open_prompt(true)

func _open_prompt(versus: bool) -> void:
	_versus_mode = versus
	_prompt_title.text = "ENTER BOTH NAMES" if versus else "ENTER YOUR NAME"
	_name_edit.placeholder_text = "Player one..." if versus else "What should I call you..."
	_name_edit_2.visible = versus
	_name_warning.visible = false
	_on_name_text_changed()
	_name_prompt.visible = true
	_name_edit.grab_focus()

## Bound to both name fields' "text_submitted" (Enter key) and the Go
## button's "pressed" — the latter carries no argument, hence the default.
func _on_name_confirmed(_text: String = "") -> void:
	# Enter on a LineEdit bypasses the disabled Go button — re-check here,
	# and surface the warning so the refusal is visible, not silent.
	if not _names_valid():
		_name_warning.text = "BOTH PLAYERS NEED A NAME" if _versus_mode \
			else "TYPE A NAME TO CONTINUE"
		_name_warning.visible = true
		if _name_edit.text.strip_edges().is_empty():
			_name_edit.grab_focus()
		else:
			_name_edit_2.grab_focus()
		return

	ScoreManager.reset_run()
	if _versus_mode:
		Versus.start(_name_edit.text, _name_edit_2.text)
		# Player 1's name is the one on the board while they're up; the result
		# screen swaps it over on the hand-off.
		Leaderboard.pending_name = ""
	else:
		Versus.stop()
		Leaderboard.pending_name = _name_edit.text.strip_edges()
	SceneTransition.go(start_scene)

## Close the name prompt without starting — a mis-clicked START shouldn't
## trap the player in the prompt.
func _on_name_back_pressed() -> void:
	_name_prompt.visible = false

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_main_menu_pressed() -> void:
	MainMenuPanel.open()
