class_name PlaceholderSim
extends RefCounted
## Placeholder rules that prove the loop: move a dot, collect seeded pickups, count score.
## Delete this file when the real game sim exists. It shows the pattern: no Node, no
## singletons, all randomness through SimRng, time only through step().

const FIELD_SIZE: Vector2 = Vector2(1600.0, 800.0)
const SPEED_PER_TICK: float = 9.0
const PICKUP_RADIUS: float = 56.0

var player: Vector2 = FIELD_SIZE * 0.5
var previous_player: Vector2 = FIELD_SIZE * 0.5
var pickup: Vector2 = Vector2.ZERO
var score: int = 0
var ticks: int = 0

var _rng: SimRng


func _init(rng: SimRng) -> void:
	_rng = rng
	_place_pickup()


## Advances one fixed tick. Returns true when a pickup was collected on this tick.
func step(move: Vector2) -> bool:
	ticks += 1
	previous_player = player
	var direction: Vector2 = move.limit_length(1.0)
	player = (player + direction * SPEED_PER_TICK).clamp(Vector2.ZERO, FIELD_SIZE)
	if player.distance_to(pickup) <= PICKUP_RADIUS:
		score += 1
		_place_pickup()
		return true
	return false


func _place_pickup() -> void:
	var margin: float = PICKUP_RADIUS * 2.0
	for attempt: int in 8:
		pickup = Vector2(
			_rng.range_float(margin, FIELD_SIZE.x - margin),
			_rng.range_float(margin, FIELD_SIZE.y - margin)
		)
		if pickup.distance_to(player) > PICKUP_RADIUS * 3.0:
			return
