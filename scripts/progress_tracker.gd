extends Node
## Autoload ("Progress"). Remembers how far the player has got and their best
## result in each room, saved to disk so closing the tab doesn't cost twenty
## rooms of progress — the single biggest gap once the game grew past ten.
##
## The room list is NOT duplicated here: it is read from ResultScreen's
## LEVEL_ORDER, which is already the one place levels are sequenced. Adding a
## level there keeps unlocking, level select and the result screen in step
## automatically.

const SAVE_PATH := "user://progress.cfg"
const ResultScreenScript := preload("res://scripts/ui/result_screen.gd")

## Highest room the player may enter, 1-based. Room 1 is always available.
var unlocked: int = 1
var best_score: Dictionary = {}   ## room number -> highest level score
var best_time: Dictionary = {}    ## room number -> fastest clear, seconds

func _ready() -> void:
	_load()

func total_rooms() -> int:
	return ResultScreenScript.LEVEL_ORDER.size()

## "res://scenes/levels/level_7.tscn" for room 7. Empty string if out of range.
func path_for(room: int) -> String:
	if room < 1 or room > total_rooms():
		return ""
	return ResultScreenScript.LEVEL_ORDER[room - 1]

## 1-based room number for a scene path, or -1 if it isn't a level.
func room_for(path: String) -> int:
	var i: int = ResultScreenScript.LEVEL_ORDER.find(path)
	return -1 if i == -1 else i + 1

func is_unlocked(room: int) -> bool:
	return room >= 1 and room <= unlocked

## Called by the result screen on every clear. Unlocks the next room and keeps
## the best score/time for this one. Times only count when the room was
## actually finished, so a partial attempt can never set a "best".
func record_clear(room: int, score: int, time: float) -> void:
	if room < 1:
		return
	unlocked = maxi(unlocked, mini(room + 1, total_rooms()))
	if score > int(best_score.get(room, -1)):
		best_score[room] = score
	if time > 0.0 and time < float(best_time.get(room, INF)):
		best_time[room] = time
	_save()

## Wipes progress back to a fresh save — used by the level select's reset.
func reset() -> void:
	unlocked = 1
	best_score.clear()
	best_time.clear()
	_save()

func has_progress() -> bool:
	return unlocked > 1

## "03:07" — for the level select tiles.
func format_time(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked)
	cfg.set_value("progress", "best_score", best_score)
	cfg.set_value("progress", "best_time", best_time)
	cfg.save(SAVE_PATH)

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked = clampi(int(cfg.get_value("progress", "unlocked", 1)), 1, total_rooms())
	best_score = cfg.get_value("progress", "best_score", {})
	best_time = cfg.get_value("progress", "best_time", {})
