extends Node
## Autoload ("Versus"). Local hot-seat match for 2, 3 or 4 players on one
## keyboard, taking turns on the SAME room.
##
## Flow per room: player 1 clears it, the result screen hands the keyboard on,
## player 2 clears the same room, and so on. Once everyone has had a go the
## scores are compared, the room is awarded to the best of them, and the next
## room starts back at player 1. Running totals decide the match.
##
## Match totals are tracked HERE rather than read off ScoreManager, because
## ScoreManager dedupes by level path — re-clearing a level REPLACES its old
## contribution, which is exactly wrong when several players clear the same
## path back to back. ScoreManager is still used to *calculate* each turn's
## score; it just isn't the thing that remembers the match.

signal turn_passed
signal round_finished

const MIN_PLAYERS := 2
const MAX_PLAYERS := 4

var active: bool = false
var names: Array[String] = []
var current: int = 0                  ## whose turn it is, 0-based
var round_scores: Array[int] = []     ## this room only
var totals: Array[int] = []           ## banked at finish_round()
var rooms_won: Array[int] = []
var rooms_played: int = 0

func start(player_names: Array) -> void:
	names.clear()
	for n in player_names:
		var clean := str(n).strip_edges()
		if not clean.is_empty():
			names.append(clean)
	active = names.size() >= MIN_PLAYERS
	current = 0
	rooms_played = 0
	round_scores = _zeros()
	totals = _zeros()
	rooms_won = _zeros()

## Called whenever the player lands back on the title screen — a match never
## survives leaving it, so the next group starts clean.
func stop() -> void:
	active = false
	names.clear()
	current = 0
	rooms_played = 0
	round_scores.clear()
	totals.clear()
	rooms_won.clear()

func _zeros() -> Array[int]:
	var out: Array[int] = []
	for _i in names.size():
		out.append(0)
	return out

func player_count() -> int:
	return names.size()

func current_name() -> String:
	return names[current] if current < names.size() else ""

## "P2 · RABIB" — for the HUD badge and result screen headings.
func tag(index: int = -1) -> String:
	var i: int = current if index < 0 else index
	if i < 0 or i >= names.size():
		return ""
	return "P%d · %s" % [i + 1, names[i]]

## Overwrites rather than accumulating, so hitting RETRY replaces that
## player's attempt at the room instead of stacking a second score onto it.
func record(level_score: int) -> void:
	if current < round_scores.size():
		round_scores[current] = level_score

## True while somebody still hasn't played this room.
func has_next_player() -> bool:
	return current + 1 < names.size()

func next_player_name() -> String:
	return names[current + 1] if has_next_player() else ""

func pass_turn() -> void:
	if has_next_player():
		current += 1
		turn_passed.emit()

## Everyone has cleared the room: bank all scores, award the room, and reset
## the turn back to player 1 for the next one.
func finish_round() -> void:
	for i in names.size():
		totals[i] += round_scores[i]
	var winner := round_winner()
	if winner >= 0:
		rooms_won[winner] += 1
	rooms_played += 1
	round_scores = _zeros()
	current = 0
	# The duel feeds the same local top-5 board as a solo run.
	for i in names.size():
		Leaderboard.submit_score(names[i], totals[i])
	round_finished.emit()

## -1 when the best score is tied, otherwise the winning player's index.
func round_winner() -> int:
	return _best(round_scores)

func match_winner() -> int:
	return _best(totals)

func _best(scores: Array[int]) -> int:
	if scores.is_empty():
		return -1
	var top: int = scores[0]
	var at: int = 0
	var tied: bool = false
	for i in range(1, scores.size()):
		if scores[i] > top:
			top = scores[i]
			at = i
			tied = false
		elif scores[i] == top:
			tied = true
	return -1 if tied else at

## "ANADI 2 · RABIB 1 · SAM 0" — compact standings for a heading.
func standings() -> String:
	var parts: PackedStringArray = []
	for i in names.size():
		parts.append("%s %d" % [names[i], rooms_won[i]])
	return "  ·  ".join(parts)

## Same, but for a given set of scores — lets the result screen show what the
## standings WOULD be before the room is actually banked.
func standings_with(extra_rooms: Array[int]) -> String:
	var parts: PackedStringArray = []
	for i in names.size():
		parts.append("%s %d" % [names[i], rooms_won[i] + extra_rooms[i]])
	return "  ·  ".join(parts)
