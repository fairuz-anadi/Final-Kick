extends Control
## Shown between levels (see level_flow.gd) — a short story/description beat
## for the room the player's about to enter. Continues on a button press or
## the kick key, matching the title screen's "Space also starts" pattern.

const LEVEL_INFO := {
	"res://scenes/levels/level_2.tscn": {
		"eyebrow": "ENTERING — ROOM 02",
		"title": "SPARK THE LINE",
		"description": "Gears alone won't cut it here — you'll need the spark to jump before the chain runs cold.",
	},
	"res://scenes/levels/level_3.tscn": {
		"eyebrow": "ENTERING — ROOM 03",
		"title": "FULL CIRCUIT",
		"description": "Every system in this room is holding its breath. One wrong angle and it all stays dead.",
	},
	"res://scenes/levels/level_4.tscn": {
		"eyebrow": "ENTERING — FINAL ROOM",
		"title": "THE FINAL KICK",
		"description": "This is the last one. Whatever's waited at the center of this factory has been quiet for years — not for much longer.",
	},
	"res://scenes/levels/level_5.tscn": {
		"eyebrow": "ENTERING — ROOM 05",
		"title": "THE GAP",
		"description": "The line breaks here — half the machinery is stranded on the far side. A normal kick won't reach it. Charge past full and hold.",
	},
	"res://scenes/levels/level_6.tscn": {
		"eyebrow": "ENTERING — ROOM 06",
		"title": "OVERCHARGE",
		"description": "A gate seals the only way through, opening for a breath at a time. Charging past full buys range — but the longer you hold, the less you can trust your aim.",
	},
	"res://scenes/levels/level_7.tscn": {
		"eyebrow": "ENTERING — ROOM 07",
		"title": "THE LONG CHAIN",
		"description": "The longest hallway in the building, lined end to end with machinery. Nothing new to learn here — just a long way to fall if you miss one near the end.",
	},
	"res://scenes/levels/level_8.tscn": {
		"eyebrow": "ENTERING — ROOM 08",
		"title": "LEAKING VIALS",
		"description": "The chemical tanks here don't wait for anyone. Leave one too long and it goes off on its own terms — and it won't count for anything when it does.",
	},
	"res://scenes/levels/level_9.tscn": {
		"eyebrow": "ENTERING — ROOM 09",
		"title": "TWIN CIRCUITS",
		"description": "The room forks into two narrow corridors with nothing but a long drop between them. Both circuits need power — pick a side, thread the needle, then come back and do it all again on the other.",
	},
	"res://scenes/levels/level_10.tscn": {
		"eyebrow": "ENTERING — ROOM 10",
		"title": "THE FACTORY FLOOR",
		"description": "Gears, vials, wires, the gap, the gate — everything you've learned, in one room. He kept this floor running alone for thirty years. Halfway there.",
	},
	"res://scenes/levels/level_11.tscn": {
		"eyebrow": "ENTERING — ROOM 11",
		"title": "SPRUNG",
		"description": "The old man got tired of walking around corners, so he built pads that throw things around them instead. Aim at the bumper, not at the target.",
	},
	"res://scenes/levels/level_12.tscn": {
		"eyebrow": "ENTERING — ROOM 12",
		"title": "THE BELT",
		"description": "Two belts, running opposite ways. One carries you deeper into the factory. The other politely hands you back where you started.",
	},
	"res://scenes/levels/level_13.tscn": {
		"eyebrow": "ENTERING — ROOM 13",
		"title": "FUSE BOX",
		"description": "The blast door has no handle — just a fuse across the room. Trip it and the door lifts, but only for a moment, and the clock starts the second you do.",
	},
	"res://scenes/levels/level_14.tscn": {
		"eyebrow": "ENTERING — ROOM 14",
		"title": "CROSSFIRE",
		"description": "A belt on one side, bumpers on the other. There's more than one way through this room — he never wrote down which one he used.",
	},
	"res://scenes/levels/level_15.tscn": {
		"eyebrow": "ENTERING — ROOM 15",
		"title": "DEADLINE",
		"description": "A fuse, a door, and a gap too wide for an ordinary kick. Everything has to happen in the right order, and the order is not negotiable.",
	},
	"res://scenes/levels/level_16.tscn": {
		"eyebrow": "ENTERING — ROOM 16",
		"title": "TRANSFER",
		"description": "The belt feeds the gate on its own schedule. For once you don't choose when you arrive — you only choose whether to be on the belt at all.",
	},
	"res://scenes/levels/level_17.tscn": {
		"eyebrow": "ENTERING — ROOM 17",
		"title": "CASCADE",
		"description": "Pads and chemicals, arranged in a loop. Somewhere in here is a single kick that never touches the floor again. Find it.",
	},
	"res://scenes/levels/level_18.tscn": {
		"eyebrow": "ENTERING — ROOM 18",
		"title": "RUSH HOUR",
		"description": "The vials are already counting down and the belt is already moving. Nothing in this room is waiting for you to be ready.",
	},
	"res://scenes/levels/level_19.tscn": {
		"eyebrow": "ENTERING — ROOM 19",
		"title": "THE SORTING FLOOR",
		"description": "Two sealed bays, three switches. One switch opens both doors at once — but it gives you half the time to use them.",
	},
	"res://scenes/levels/level_20.tscn": {
		"eyebrow": "ENTERING — THE LAST ROOM",
		"title": "EVERYTHING, ONCE MORE",
		"description": "Four chambers. Every machine he ever built, every trick he ever left you. Nothing new — just all of it, one last time, in the same breath.",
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
