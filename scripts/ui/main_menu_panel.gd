extends CanvasLayer
## Autoload ("MainMenuPanel"). The title screen's five secondary options
## (Difficulty, How To Play, Settings, Story, Leaderboard) collapsed behind
## one "MAIN MENU" button instead of a full row. Sits below the other
## overlays (layer 19) so opening one of them from here layers on top —
## closing that overlay drops the player back into this menu, not straight
## to the title screen.

## Where RATE US sends the player. Leave empty and the button stays hidden —
## a menu entry that opens nothing is worse than no entry at all, so this ships
## dark until there's a real page to point at.
const RATE_URL := ""

@onready var _panel: Control = %Panel
@onready var _rate_button: Button = %RateButton

func _ready() -> void:
	_panel.visible = false
	_rate_button.visible = not RATE_URL.is_empty()

func open() -> void:
	_panel.visible = true

func is_open() -> bool:
	return _panel.visible

func _on_back_pressed() -> void:
	_panel.visible = false

func _on_level_select_pressed() -> void:
	LevelSelectPanel.open()

func _on_difficulty_pressed() -> void:
	DifficultyPanel.open()

func _on_how_to_play_pressed() -> void:
	InstructionsPanel.open()

func _on_settings_pressed() -> void:
	SettingsPanel.open()

func _on_story_pressed() -> void:
	# A written story page (StoryPanel overlay), NOT a replay of the opening
	# cinematic — changing scene here yanked the player out of the menu.
	StoryPanel.open()

func _on_leaderboard_pressed() -> void:
	LeaderboardPanel.open()

## Opens the game's page in a new tab (or the system browser on desktop) so a
## player can leave a rating without losing their run.
func _on_rate_pressed() -> void:
	if RATE_URL.is_empty():
		return
	OS.shell_open(RATE_URL)
