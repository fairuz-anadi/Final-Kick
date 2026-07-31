extends Node
## Autoload ("Versus"). Local two-player hot-seat duel — one keyboard, two
## players, taking turns on the SAME room.
##
## Flow per room: Player 1 clears it, the result screen hands the keyboard
## over, Player 2 clears the same room, then both scores are compared and the
## room is awarded to whoever scored higher. Running totals decide the match.
##
## Match totals are tracked HERE rather than read off ScoreManager, because
## ScoreManager dedupes by level path — re-clearing a level REPLACES its old
## contribution, which is exactly wrong when two players clear the same path
## back to back. ScoreManager is still used to *calculate* each turn's score;
## it just isn't the thing that remembers the match.

signal turn_passed
signal round_finished

var active: bool = false
var names: Array[String] = ["", ""]
var current: int = 0                    ## whose turn it is: 0 = P1, 1 = P2
var round_scores: Array[int] = [0, 0]   ## this room only
var totals: Array[int] = [0, 0]         ## banked at finish_round()
var rooms_won: Array[int] = [0, 0]
var rooms_played: int = 0

func start(p1: String, p2: String) -> void:
	active = true
	names = [p1.strip_edges(), p2.strip_edges()]
	current = 0
	round_scores = [0, 0]
	totals = [0, 0]
	rooms_won = [0, 0]
	rooms_played = 0

## Called whenever the player lands back on the title screen — a match never
## survives leaving it, so the next pair starts clean.
func stop() -> void:
	active = false
	names = ["", ""]
	current = 0
	round_scores = [0, 0]
	totals = [0, 0]
	rooms_won = [0, 0]
	rooms_played = 0

func current_name() -> String:
	return names[current]

func other_name() -> String:
	return names[1 - current]

## "P2 · RABIB" — for the HUD badge and result screen headings.
func tag(index: int = -1) -> String:
	var i: int = current if index < 0 else index
	return "P%d · %s" % [i + 1, names[i]]

## Overwrites rather than accumulating, so hitting RETRY replaces that
## player's attempt at the room instead of stacking a second score onto it.
func record(level_score: int) -> void:
	round_scores[current] = level_score

func is_first_turn() -> bool:
	return current == 0

func pass_turn() -> void:
	current = 1
	turn_passed.emit()

## Both players have now cleared the room: bank both scores, award the room,
## and reset the turn back to Player 1 for the next one.
func finish_round() -> void:
	totals[0] += round_scores[0]
	totals[1] += round_scores[1]
	var winner := round_winner()
	if winner >= 0:
		rooms_won[winner] += 1
	rooms_played += 1
	round_scores = [0, 0]
	current = 0
	# The duel feeds the same local top-5 board as a solo run.
	for i in 2:
		if not names[i].is_empty():
			Leaderboard.submit_score(names[i], totals[i])
	round_finished.emit()

## -1 on a tie, otherwise the winning player's index.
func round_winner() -> int:
	if round_scores[0] == round_scores[1]:
		return -1
	return 0 if round_scores[0] > round_scores[1] else 1

func match_winner() -> int:
	if totals[0] == totals[1]:
		return -1
	return 0 if totals[0] > totals[1] else 1

## "ANADI 2 — 1 RABIB" for the standings line.
func standings() -> String:
	return "%s  %d  —  %d  %s" % [names[0], rooms_won[0], rooms_won[1], names[1]]
