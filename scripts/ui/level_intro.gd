extends Control
## Shown between levels (see level_flow.gd) — a short story/description beat
## for the room the player's about to enter. Continues on a button press or
## the kick key, matching the title screen's "Space also starts" pattern.

## Shown between rooms (see level_flow.gd). Each entry is a plain-language
## briefing: what this room adds, and exactly what to do about it. Kept to two
## short sentences — the player is reading this to find out what to press, not
## to read a story, and the story already has the cinematic and the narrator.
const LEVEL_INFO := {
	"res://scenes/levels/level_2.tscn": {
		"eyebrow": "ENTERING — ROOM 02",
		"title": "SPARK THE LINE",
		"description": "New here: wire panels. Hit one and it sends power to every panel joined to it. Wake all the machines to finish.",
	},
	"res://scenes/levels/level_3.tscn": {
		"eyebrow": "ENTERING — ROOM 03",
		"title": "FULL CIRCUIT",
		"description": "A wall blocks the straight shot, so bounce the ball off it at an angle. Hit the gear, the wire panel and the vial.",
	},
	"res://scenes/levels/level_4.tscn": {
		"eyebrow": "ENTERING — ROOM 04",
		"title": "THE FINAL KICK",
		"description": "Hold Space much longer than normal to charge a Final Kick — one big shot per room. Wake every machine here.",
	},
	"res://scenes/levels/level_5.tscn": {
		"eyebrow": "ENTERING — ROOM 05",
		"title": "THE GAP",
		"description": "The floor is split by a wide pit. A normal kick falls short, so use the Final Kick to clear it and reach the far side.",
	},
	"res://scenes/levels/level_6.tscn": {
		"eyebrow": "ENTERING — ROOM 06",
		"title": "OVERCHARGE",
		"description": "A gate swings open and shut on its own. Watch it, wait for the opening, then kick through to the far side.",
	},
	"res://scenes/levels/level_7.tscn": {
		"eyebrow": "ENTERING — ROOM 07",
		"title": "THE LONG CHAIN",
		"description": "Nothing new to learn — just the longest hall in the factory. Hit every machine down the line without dropping the ball.",
	},
	"res://scenes/levels/level_8.tscn": {
		"eyebrow": "ENTERING — ROOM 08",
		"title": "LEAKING VIALS",
		"description": "These vials count down on their own. If one blows by itself it does not count, so break them all before time runs out.",
	},
	"res://scenes/levels/level_9.tscn": {
		"eyebrow": "ENTERING — ROOM 09",
		"title": "TWIN CIRCUITS",
		"description": "The floor splits into two narrow paths with a long drop between them. Send power down one side, then do the other.",
	},
	"res://scenes/levels/level_10.tscn": {
		"eyebrow": "ENTERING — ROOM 10",
		"title": "THE FACTORY FLOOR",
		"description": "Everything you have learned so far, in one room: a pit, a timed gate and machines in three areas. Halfway there.",
	},
	"res://scenes/levels/level_11.tscn": {
		"eyebrow": "ENTERING — ROOM 11",
		"title": "SPRUNG",
		"description": "New here: orange bumper pads. Kick into one and it throws the ball hard in the direction it faces. Use it to get around the wall.",
	},
	"res://scenes/levels/level_12.tscn": {
		"eyebrow": "ENTERING — ROOM 12",
		"title": "THE BELT",
		"description": "New here: moving belts. One carries the ball deeper into the room, the other pushes it back. Pick the right one.",
	},
	"res://scenes/levels/level_13.tscn": {
		"eyebrow": "ENTERING — ROOM 13",
		"title": "FUSE BOX",
		"description": "New here: fuse switches. Hit the switch and the big door opens for a few seconds only. Get the ball through before it shuts.",
	},
	"res://scenes/levels/level_14.tscn": {
		"eyebrow": "ENTERING — ROOM 14",
		"title": "CROSSFIRE",
		"description": "A belt on one side, bumper pads on the other. Either route reaches the far machines, so use whichever you like.",
	},
	"res://scenes/levels/level_15.tscn": {
		"eyebrow": "ENTERING — ROOM 15",
		"title": "DEADLINE",
		"description": "The door needs the switch, and the pit needs a Final Kick. Hit the switch first, then charge up and jump the gap.",
	},
	"res://scenes/levels/level_16.tscn": {
		"eyebrow": "ENTERING — ROOM 16",
		"title": "TRANSFER",
		"description": "The belt carries the ball into the swinging gate for you. Drop the ball on the belt at the right moment.",
	},
	"res://scenes/levels/level_17.tscn": {
		"eyebrow": "ENTERING — ROOM 17",
		"title": "CASCADE",
		"description": "The pads are arranged in a loop and the vials sit where the bounces cross. One good kick can set off the whole room.",
	},
	"res://scenes/levels/level_18.tscn": {
		"eyebrow": "ENTERING — ROOM 18",
		"title": "RUSH HOUR",
		"description": "Timed vials on a moving belt. The belt drags the ball along while the vials count down, so keep moving.",
	},
	"res://scenes/levels/level_19.tscn": {
		"eyebrow": "ENTERING — ROOM 19",
		"title": "THE SORTING FLOOR",
		"description": "Two sealed rooms, three switches. The side switches open one door for longer; the middle one opens both but for half the time.",
	},
	"res://scenes/levels/level_20.tscn": {
		"eyebrow": "ENTERING — THE LAST ROOM",
		"title": "EVERYTHING, ONCE MORE",
		"description": "Four areas and every machine in the game. Bumper, belt, gate, pit and fuse door — clear all seven to finish.",
	},
}


@onready var _eyebrow: Label = %Eyebrow
@onready var _title: Label = %Title
@onready var _description: Label = %Description
@onready var _prompt: Label = %Prompt

func _ready() -> void:
	var info: Dictionary = LEVEL_INFO.get(LevelFlow.next_level_path, {})
	_eyebrow.text = info.get("eyebrow", "ENTERING")
	_title.text = info.get("title", "NEXT ROOM")
	_description.text = info.get("description", "")

	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.6)

func _process(_delta: float) -> void:
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.003)
	_prompt.modulate.a = pulse

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("kick"):
		_continue()

func _on_continue_pressed() -> void:
	_continue()

func _continue() -> void:
	SceneTransition.go(LevelFlow.next_level_path)
