extends Area3D
class_name Bumper
## Sprung factory bumper — the ball hits the pad and gets fired back out along
## the pad's facing direction (its local +Z), hard.
##
## Deliberately a launcher rather than a mirror: a true reflector makes shots
## unpredictable at speed, but a fixed launch direction turns a bumper into a
## thing a level designer can aim, so a room can be built around "bank off
## this pad to reach the far gear". Rotate the node to aim it.
##
## Incoming speed carries over at `speed_carry`, so a harder kick still comes
## off the pad faster — the pad redirects momentum, it doesn't erase it.

signal bumped(source: Node3D)

@export var impulse: float = 9.0          ## base launch strength along local +Z
@export var speed_carry: float = 0.35     ## fraction of arrival speed added on top
@export var max_launch: float = 22.0      ## ceiling, so a burst kick can't slingshot absurdly
@export var cooldown: float = 0.12        ## stops a resting ball re-triggering every frame
@export var lift: float = 0.15            ## small upward bias so the ball clears the lip

var _cool_until: float = 0.0
var _pad: MeshInstance3D
var _pad_rest_scale := Vector3.ONE

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	for child in get_children():
		if child is MeshInstance3D:
			_pad = child
			_pad_rest_scale = _pad.scale
			break

func _on_body_entered(body: Node3D) -> void:
	if not (body is RigidBody3D):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _cool_until:
		return
	_cool_until = now + cooldown

	var ball := body as RigidBody3D
	var dir: Vector3 = global_transform.basis.z.normalized()
	dir = (dir + Vector3.UP * lift).normalized()

	var arrival: float = ball.linear_velocity.length()
	var strength: float = minf(impulse + arrival * speed_carry, max_launch)

	# Replace the ball's velocity rather than adding to it: a pad that only
	# ADDS lets a fast ball plough straight through and barely change course,
	# which reads as the bumper being broken.
	ball.linear_velocity = dir * strength

	_punch()
	PlaceholderSFX.play_kick(self, 0.8)
	bumped.emit(self)

## Quick squash-and-release on the pad so the hit is visible, not just felt.
func _punch() -> void:
	if _pad == null:
		return
	var tween := create_tween()
	_pad.scale = _pad_rest_scale * Vector3(1.15, 0.7, 1.15)
	tween.tween_property(_pad, "scale", _pad_rest_scale, 0.25) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
