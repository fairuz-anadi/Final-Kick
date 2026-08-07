@tool
extends Control
## A row of five stars, drawn rather than typed.
##
## The obvious way to show stars is the "★" character, but the fonts this game
## ships (Bubblegum Sans) and Godot's built-in fallback don't both carry it, so
## on some machines it renders as a blank box. Drawing the polygon ourselves is
## a dozen lines and looks identical everywhere.
##
## Used twice: interactive in the compose row (click a star to pick a score) and
## read-only on the average line and on each comment that carries a rating.

signal changed(value: int)

const COUNT := 5
const GAP := 4.0

@export_range(0, 5) var value: int = 0:
	set(v):
		value = clampi(v, 0, COUNT)
		queue_redraw()

@export var star_size: float = 26.0:
	set(v):
		star_size = maxf(6.0, v)
		custom_minimum_size = Vector2(COUNT * star_size + (COUNT - 1) * GAP, star_size)
		queue_redraw()

## Off for the average line and comment rows — they display, they don't collect.
@export var interactive: bool = true

@export var filled_color: Color = Color(1.0, 0.714, 0.153):
	set(v):
		filled_color = v
		queue_redraw()

@export var empty_color: Color = Color(1, 1, 1, 0.16):
	set(v):
		empty_color = v
		queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(COUNT * star_size + (COUNT - 1) * GAP, star_size)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	for i in COUNT:
		var origin := Vector2(i * (star_size + GAP), 0.0)
		draw_colored_polygon(_star_points(origin),
			filled_color if i < value else empty_color)

## Ten alternating points — outer, inner, outer... — starting at the top so the
## star sits upright inside a star_size x star_size box.
func _star_points(origin: Vector2) -> PackedVector2Array:
	var radius := star_size * 0.5
	var centre := origin + Vector2(radius, radius)
	var points := PackedVector2Array()
	for i in 10:
		var r: float = radius if i % 2 == 0 else radius * 0.44
		var angle: float = -PI * 0.5 + PI * float(i) / 5.0
		points.append(centre + Vector2(cos(angle), sin(angle)) * r)
	return points

func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var picked := clampi(int(click.position.x / (star_size + GAP)) + 1, 1, COUNT)
	# Clicking the star you already chose clears it, so a mis-click isn't
	# permanent and "no rating" stays reachable without a separate button.
	value = 0 if picked == value else picked
	changed.emit(value)
	accept_event()
