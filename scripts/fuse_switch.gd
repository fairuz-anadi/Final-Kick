extends Area3D
class_name FuseSwitch
## Player-triggered gate. Hitting the switch retracts every door listed in
## `linked_doors` for `open_seconds`, then slams them shut again.
##
## The counterpart to RotatingGate: that one cycles on its own schedule and you
## time your kick to it, this one puts the schedule in the player's hands — the
## question stops being "when does it open" and becomes "can I get there before
## it shuts". Which makes it a sequencing puzzle rather than a timing one.
##
## A door is any node with a CollisionShape3D somewhere under it; the switch
## hides it and disables that shape, so it stops blocking the ball visually and
## physically at the same moment.
##
## Emits `activated` once, the first time it's hit, so it can also be listed as
## a required object in a WinConditionDetector if a room wants that.

signal activated
signal opened
signal closed

@export var linked_doors: Array[NodePath] = []
@export var open_seconds: float = 4.0
@export var relock_on_retrigger: bool = true  ## hitting it again restarts the timer
@export var lit_color: Color = Color(0.24, 1.0, 0.65)

var _is_open: bool = false
var _activated: bool = false
var _close_at: float = 0.0
var _lamp: MeshInstance3D
var _lamp_material: StandardMaterial3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	for child in get_children():
		if child is MeshInstance3D:
			_lamp = child
			break
	if _lamp:
		var mat: Material = _lamp.get_active_material(0)
		if mat is StandardMaterial3D or mat == null:
			_lamp_material = (mat.duplicate() if mat else StandardMaterial3D.new()) as StandardMaterial3D
			_lamp_material.emission = lit_color
			_lamp_material.emission_enabled = false
			_lamp.material_override = _lamp_material

func _process(_delta: float) -> void:
	if _is_open and Time.get_ticks_msec() / 1000.0 >= _close_at:
		_set_doors(false)

func _on_body_entered(body: Node3D) -> void:
	if not (body is RigidBody3D):
		return
	if _is_open and not relock_on_retrigger:
		return
	_close_at = Time.get_ticks_msec() / 1000.0 + open_seconds
	if not _is_open:
		_set_doors(true)
	PlaceholderSFX.play_zap(self)
	if not _activated:
		_activated = true
		activated.emit()

func _set_doors(open: bool) -> void:
	_is_open = open
	for path in linked_doors:
		var door: Node = get_node_or_null(path)
		if door == null:
			push_warning("FuseSwitch: linked door not found (%s)" % path)
			continue
		if door is Node3D:
			(door as Node3D).visible = not open
		for shape in _collision_shapes(door):
			# Deferred: toggling collision from inside a physics callback is
			# not safe, and body_entered runs inside one.
			shape.set_deferred("disabled", open)
	if _lamp_material:
		_lamp_material.emission_enabled = open
		_lamp_material.emission_energy_multiplier = 1.6 if open else 0.0
	if open:
		opened.emit()
	else:
		closed.emit()

func _collision_shapes(root: Node) -> Array[CollisionShape3D]:
	var found: Array[CollisionShape3D] = []
	if root is CollisionShape3D:
		found.append(root)
	for child in root.get_children():
		found.append_array(_collision_shapes(child))
	return found
