extends CanvasLayer
## Result screen. Connect WinConditionDetector.level_complete →
## show_result(). Waits out the spectacle cam, then fades/scales in with the
## run's real stats (from the HUD) and a playful earned title — no letter
## grades, no efficiency math: every clear gets crowned with something fun.

@export var hud_path: NodePath
@export var spectacle_delay: float = 4.6
@export var ending_scene: String = "res://scenes/ui/ending.tscn"

## Single source of truth for level sequencing. NEXT LEVEL looks up the
## scene that's currently running in this list and advances by one — add
## new levels here and every result screen picks it up automatically,
## instead of having to set a "next scene" override on every level.
const LEVEL_ORDER: Array[String] = [
	"res://scenes/levels/level_1.tscn",
	"res://scenes/levels/level_2.tscn",
	"res://scenes/levels/level_3.tscn",
	"res://scenes/levels/level_4.tscn",
	"res://scenes/levels/level_5.tscn",
	"res://scenes/levels/level_6.tscn",
	"res://scenes/levels/level_7.tscn",
	"res://scenes/levels/level_8.tscn",
	"res://scenes/levels/level_9.tscn",
	"res://scenes/levels/level_10.tscn",
	"res://scenes/levels/level_11.tscn",
	"res://scenes/levels/level_12.tscn",
	"res://scenes/levels/level_13.tscn",
	"res://scenes/levels/level_14.tscn",
	"res://scenes/levels/level_15.tscn",
	"res://scenes/levels/level_16.tscn",
	"res://scenes/levels/level_17.tscn",
	"res://scenes/levels/level_18.tscn",
	"res://scenes/levels/level_19.tscn",
	"res://scenes/levels/level_20.tscn",
]

@export var clear_music_volume_db: float = -4.0

@onready var _panel: Control = %Panel
@onready var _title_label: Label = %Title
@onready var _stats_label: Label = %Stats
@onready var _rank_label: Label = %Rank
@onready var _score_label: Label = %ScoreLabel
@onready var _flawless_badge: Label = %FlawlessBadge
@onready var _next_button: Button = %NextButton

func _ready() -> void:
	_panel.visible = false

func show_result() -> void:
	await get_tree().create_timer(spectacle_delay).timeout

	var stats := {"time": 0.0, "kicks": 0, "rewinds": 0, "targets_done": 0, "targets_total": 0, "best_chain": 0}
	var hud := get_node_or_null(hud_path)
	if hud and hud.has_method("get_stats"):
		stats = hud.get_stats()

	_stats_label.text = "TIME   %02d:%02d\nMACHINES   %d / %d\nKICKS   %d" % [
		int(stats["time"]) / 60, int(stats["time"]) % 60,
		stats["targets_done"], stats["targets_total"],
		stats["kicks"],
	]
	_rank_label.text = _earned_title(stats)
	_flawless_badge.visible = stats["rewinds"] == 0

	var score := ScoreManager.score_level(stats, get_tree().current_scene.scene_file_path)

	# Unlock the next room and bank this room's best result, so closing the tab
	# never costs progress. Recorded for solo runs only — in a hot-seat match
	# every player replays the same room, and whoever happens to finish last
	# would otherwise overwrite the others' bests.
	if not Versus.active:
		var room := Progress.room_for(get_tree().current_scene.scene_file_path)
		Progress.record_clear(room, score["level_score"], stats["time"])

	if Versus.active:
		_show_versus(score["level_score"])
	else:
		# Clearing the LAST level isn't just another clear — it's the whole
		# factory coming back to life. The panel switches into celebration mode:
		# golden full-run headline, and NEXT leads into the ending story instead
		# of another room, so it can't say "NEXT LEVEL".
		if _next_scene() == ending_scene:
			_title_label.text = "ALL %d LEVELS CLEAR — EVERY MACHINE IS RUNNING" % LEVEL_ORDER.size()
			_title_label.add_theme_color_override("font_color", Color(0.961, 0.651, 0.137))
			_rank_label.text = "THE FACTORY LIVES!"
			_next_button.text = ">>  WAKE THE FACTORY"

		_score_label.text = "SCORE  +%d   ·   TOTAL  %d" % [score["level_score"], score["total_score"]]
		# Partial runs count: the running total hits the leaderboard after EVERY
		# clear, not just the ending — someone who plays one level and quits
		# still shows on the board. submit_score keeps each name's highest total,
		# so mid-run updates only ever raise the saved entry.
		if not Leaderboard.pending_name.is_empty():
			Leaderboard.submit_score(Leaderboard.pending_name, score["total_score"])

	_play_clear_music()

	_panel.visible = true
	_panel.modulate.a = 0.0
	_panel.pivot_offset = _panel.size / 2.0
	_panel.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.5)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# The title slams in a beat after the panel, oversized then elastic-settling.
	_rank_label.pivot_offset = _rank_label.size / 2.0
	_rank_label.scale = Vector2(2.2, 2.2)
	_rank_label.modulate.a = 0.0
	var title_tween := create_tween()
	title_tween.tween_interval(0.35)
	title_tween.tween_property(_rank_label, "modulate:a", 1.0, 0.12)
	title_tween.parallel().tween_property(_rank_label, "scale", Vector2.ONE, 0.55) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

const COLOR_P1 := Color(0.0, 0.898, 1.0)      # cyan
const COLOR_P2 := Color(1.0, 0.239, 0.506)    # pink
const COLOR_P3 := Color(0.24, 1.0, 0.65)      # mint
const COLOR_P4 := Color(1.0, 0.714, 0.153)    # amber
const COLOR_GOLD := Color(0.961, 0.651, 0.137)

## What the NEXT button should do in a duel. Tracked here rather than re-read
## off Versus at press time, because banking a room resets whose turn it is —
## so the live state can no longer tell us which panel the player is looking at.
var _versus_handoff: bool = false     ## pass the keyboard, replay the same room
var _versus_round_done: bool = false  ## bank the room, then advance

## Hot-seat duel: Player 1's clear ends in a hand-over prompt, Player 2's
## clear ends in the room result. Repaints the same panel rather than adding
## a second screen — the stats/rank the player just earned stay on show.
##
## The room is deliberately NOT banked here, only displayed — so RETRY on this
## screen still replays the current player's attempt instead of the next one's.
func _show_versus(level_score: int) -> void:
	Versus.record(level_score)
	_versus_handoff = false
	_versus_round_done = false

	if Versus.has_next_player():
		# Somebody still hasn't played this room — hand the keyboard on.
		_versus_handoff = true
		_title_label.text = "%s — ROOM %d" % [Versus.tag(), _room_number()]
		_title_label.add_theme_color_override("font_color", _player_color(Versus.current))
		_score_label.text = "%s SCORED  %d" % [Versus.current_name(), level_score]
		_next_button.text = ">>  PASS TO %s" % Versus.next_player_name().to_upper()
		return

	# Everyone has played this room — show the comparison, with standings and
	# totals projected as if it were already banked.
	_versus_round_done = true
	var room_winner := Versus.round_winner()

	var extra_rooms: Array[int] = []
	var score_parts: PackedStringArray = []
	var total_parts: PackedStringArray = []
	for i in Versus.player_count():
		extra_rooms.append(1 if i == room_winner else 0)
		score_parts.append("%s  %d" % [Versus.names[i], Versus.round_scores[i]])
		total_parts.append("%s   %d" % [Versus.names[i], Versus.totals[i] + Versus.round_scores[i]])

	_score_label.text = "      ·      ".join(score_parts)
	_stats_label.text = "MATCH TOTAL\n" + "\n".join(total_parts)
	_flawless_badge.visible = false

	var standing := Versus.standings_with(extra_rooms)

	if _next_scene() != ending_scene:
		_title_label.text = "ROOM %d  ·  %s" % [_room_number(), standing]
		_title_label.add_theme_color_override("font_color", COLOR_GOLD)
		if room_winner < 0:
			_rank_label.text = "ROOM TIED!"
			_rank_label.add_theme_color_override("font_color", COLOR_GOLD)
		else:
			_rank_label.text = "%s TAKES THE ROOM" % Versus.names[room_winner].to_upper()
			_rank_label.add_theme_color_override("font_color", _player_color(room_winner))
		_next_button.text = ">>  NEXT ROOM"
		return

	# Final room cleared by everyone — the match is over. Decided on the
	# projected totals, since the room still isn't banked at this point.
	var projected: Array[int] = []
	for i in Versus.player_count():
		projected.append(Versus.totals[i] + Versus.round_scores[i])
	var champion := Versus._best(projected)

	_title_label.text = "MATCH OVER  ·  %s" % standing
	_title_label.add_theme_color_override("font_color", COLOR_GOLD)
	if champion < 0:
		_rank_label.text = "IT'S A DRAW!"
		_rank_label.add_theme_color_override("font_color", COLOR_GOLD)
	else:
		_rank_label.text = "%s WINS!" % Versus.names[champion].to_upper()
		_rank_label.add_theme_color_override("font_color", _player_color(champion))
	_next_button.text = ">>  SEE THE ENDING"

## One colour per player slot, reused by the HUD badge so a player's colour
## means the same thing everywhere.
func _player_color(index: int) -> Color:
	match index:
		0: return COLOR_P1
		1: return COLOR_P2
		2: return COLOR_P3
		_: return COLOR_P4

## 1-based index of the room being played, for the versus headings.
func _room_number() -> int:
	return LEVEL_ORDER.find(get_tree().current_scene.scene_file_path) + 1

## The level-clear music track: starts the moment the result panel appears,
## loops while the player reads their stats, and hands back to the procedural
## groove when the scene changes (retry / next level / menu all free this
## screen, which fires tree_exiting).
func _play_clear_music() -> void:
	AudioDirector.suspend_music()
	tree_exiting.connect(AudioDirector.resume_music)
	var stream := load("res://assets/audio/music/level_clear.mp3")
	if stream is AudioStreamMP3:
		stream.loop = true
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = clear_music_volume_db
	player.bus = "Music"
	add_child(player)
	player.play()

## Every run earns a crown — the checks run best-first, so the most
## impressive thing the player did is the thing that gets named.
func _earned_title(stats: Dictionary) -> String:
	var kicks: int = stats["kicks"]
	var rewinds: int = stats["rewinds"]
	var best_chain: int = stats.get("best_chain", 0)
	var total: int = stats["targets_total"]
	if kicks <= 1 and total > 1:
		return "ONE-KICK WONDER"
	if best_chain >= 5 or (total > 0 and best_chain >= total and best_chain >= 3):
		return "FULL MELTDOWN"
	if best_chain == 4:
		return "CHAIN REACTOR"
	if best_chain == 3:
		return "TRIPLE THREAT"
	if best_chain == 2:
		return "DOUBLE TROUBLE"
	if rewinds >= 4:
		return "TIME BENDER"
	if stats["time"] <= 30.0:
		return "SPEED DEMON"
	return "FACTORY HERO"

func _on_retry_pressed() -> void:
	# In a duel this replays the CURRENT player's attempt at this room —
	# Versus.record() overwrites, so the retry replaces the old score.
	ScoreManager.reset_run()
	SceneTransition.reload()

func _on_next_pressed() -> void:
	if _versus_handoff:
		# Hand-off: same room again, now for Player 2. Reloads the scene
		# directly, skipping LevelFlow's intro card — they just watched it.
		Versus.pass_turn()
		ScoreManager.reset_run()
		SceneTransition.reload()
		return
	if _versus_round_done:
		Versus.finish_round()
		ScoreManager.reset_run()
	LevelFlow.go_to_level(_next_scene())

## The level after whichever one is currently running, or the ending scene
## if the current scene isn't in LEVEL_ORDER (shouldn't happen) or is the
## last entry in it (the real "you beat the game" case).
func _next_scene() -> String:
	var current_path := get_tree().current_scene.scene_file_path
	var index := LEVEL_ORDER.find(current_path)
	if index == -1 or index + 1 >= LEVEL_ORDER.size():
		return ending_scene
	return LEVEL_ORDER[index + 1]

func _on_menu_pressed() -> void:
	SceneTransition.go("res://scenes/ui/title_screen.tscn")
