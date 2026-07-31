extends Control
## Off-screen pointer overlay. Draws an arrow at the edge of the screen for the
## ball and for any machine you still have to wake — but ONLY while that thing
## is outside the view. The moment it is back on screen its arrow disappears.
##
## Nothing is ever drawn on top of something the player can already see. An
## earlier version put a ring on every pending machine so they showed through
## walls, and it read as clutter sitting over the scene; the arrows carry the
## same information without touching the picture.
##
## This exists so the CAMERA doesn't have to solve the problem. The old fix
## was to keep swinging the shot around to chase whatever mattered, which made
## long rooms feel like they were fighting the player. Arrows report where
## things are without moving the view at all, so the camera can sit still.
##
## Targets come from the level's WinConditionDetector, so no per-level setup is
## needed: whatever a room counts as "required" is what can get an arrow, and
## each one drops out the moment it's woken.

const COLOR_TARGET := Color(1.0, 0.714, 0.153)   # amber — matches the HUD's progress colour
const COLOR_BALL := Color(0.0, 0.898, 1.0)       # cyan — matches Factory Energy
const EDGE_MARGIN := 44.0                        # how far in from the screen edge arrows sit
const ARROW_SIZE := 15.0

@export var ball_path: NodePath

var _ball: Node3D
var _pending: Array[Node3D] = []   ## machines not yet woken
var _pulse: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Deferred so the level's own nodes have finished entering the tree —
	# the HUD's _ready can run before the detector has resolved its targets.
	_collect_targets.call_deferred()

func _collect_targets() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	_ball = root.get_node_or_null(NodePath("Ball")) as Node3D
	if _ball == null and not ball_path.is_empty():
		_ball = get_node_or_null(ball_path) as Node3D

	var detector := _find_detector(root)
	if detector == null:
		return
	for path in detector.required_objects:
		var target := detector.get_node_or_null(path)
		if target == null or not (target is Node3D):
			continue
		_pending.append(target as Node3D)
		if target.has_signal("activated"):
			target.connect("activated", _on_target_activated.bind(target as Node3D))

func _find_detector(node: Node) -> Node:
	if node is WinConditionDetector:
		return node
	for child in node.get_children():
		var found := _find_detector(child)
		if found:
			return found
	return null

func _on_target_activated(target: Node3D) -> void:
	_pending.erase(target)

func _process(delta: float) -> void:
	_pulse = fmod(_pulse + delta * 2.2, TAU)
	queue_redraw()

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var pulse: float = 0.75 + 0.25 * sin(_pulse)

	for target in _pending:
		if not is_instance_valid(target):
			continue
		_draw_marker(cam, target.global_position, COLOR_TARGET, pulse)

	if is_instance_valid(_ball):
		_draw_marker(cam, _ball.global_position, COLOR_BALL, pulse)

## Nothing is drawn while `world_pos` is on screen — only once it leaves.
func _draw_marker(cam: Camera3D, world_pos: Vector3, color: Color, pulse: float) -> void:
	var behind: bool = cam.is_position_behind(world_pos)
	var sp: Vector2 = cam.unproject_position(world_pos)
	var centre: Vector2 = size * 0.5
	if behind:
		# Behind the camera, unproject mirrors the point — flip it back around
		# the centre so the arrow still points the way the player should look.
		sp = centre - (sp - centre)

	var on_screen: bool = not behind \
		and sp.x > 0.0 and sp.x < size.x and sp.y > 0.0 and sp.y < size.y

	if on_screen:
		return
	_draw_edge_arrow(sp, centre, color, pulse)

## Arrow pinned inside the screen edge, pointing toward something off-view.
func _draw_edge_arrow(target_sp: Vector2, centre: Vector2, color: Color, pulse: float) -> void:
	var dir: Vector2 = (target_sp - centre)
	if dir.length() < 0.001:
		return
	dir = dir.normalized()

	# Walk out from the centre until we hit the inset screen rect, so the arrow
	# sits on the edge nearest the thing it's pointing at.
	var half: Vector2 = centre - Vector2(EDGE_MARGIN, EDGE_MARGIN)
	var scale_x: float = half.x / absf(dir.x) if absf(dir.x) > 0.0001 else INF
	var scale_y: float = half.y / absf(dir.y) if absf(dir.y) > 0.0001 else INF
	var at: Vector2 = centre + dir * minf(scale_x, scale_y)

	var perp := Vector2(-dir.y, dir.x)
	var tip := at + dir * ARROW_SIZE
	var a := at - dir * ARROW_SIZE * 0.5 + perp * ARROW_SIZE * 0.72
	var b := at - dir * ARROW_SIZE * 0.5 - perp * ARROW_SIZE * 0.72
	draw_colored_polygon(PackedVector2Array([tip, a, b]), Color(color, 0.55 + 0.35 * pulse))
	draw_polyline(PackedVector2Array([tip, a, b, tip]), Color(color, 0.9), 1.6, true)
