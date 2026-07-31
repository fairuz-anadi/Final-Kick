extends Area3D
class_name Conveyor
## Powered belt section — anything resting on it gets dragged along the belt's
## local +Z at a steady speed.
##
## Drags toward a target speed rather than applying a constant force: a force
## accelerates the ball forever and turns a long belt into a catapult, while
## a target speed makes the belt behave like a belt — predictable, and safe to
## chain several together. Reverse it by rotating the node 180°, or by setting
## a negative `speed`.
##
## The belt only steers the along-belt axis. Sideways and vertical motion are
## left alone, so a ball can still be kicked ACROSS a belt and cross it.

@export var speed: float = 4.0        ## metres/sec the belt carries things at
@export var grip: float = 6.0         ## how fast it drags something up to `speed`
@export var affects_y: bool = false   ## normally off — belts shouldn't fight gravity

var _riders: Array[RigidBody3D] = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body is RigidBody3D and not _riders.has(body):
		_riders.append(body)

func _on_body_exited(body: Node3D) -> void:
	# Type-guarded: the belt's own StaticBody3D surface overlaps this Area, and
	# erasing a non-RigidBody3D from the typed array is a hard error.
	if body is RigidBody3D:
		_riders.erase(body)

func _physics_process(delta: float) -> void:
	if _riders.is_empty():
		return
	var along: Vector3 = global_transform.basis.z.normalized()
	var target: Vector3 = along * speed
	var blend: float = clampf(grip * delta, 0.0, 1.0)

	for rider in _riders:
		if not is_instance_valid(rider):
			continue
		var vel: Vector3 = rider.linear_velocity
		# Split the rider's velocity into "along the belt" and "everything
		# else", steer only the first, then put the two back together.
		var along_amount: float = vel.dot(along)
		var target_amount: float = target.dot(along)
		var corrected: float = lerpf(along_amount, target_amount, blend)
		var rest: Vector3 = vel - along * along_amount
		if not affects_y:
			rest.y = vel.y
		rider.linear_velocity = rest + along * corrected
	_riders = _riders.filter(func(r): return is_instance_valid(r))
