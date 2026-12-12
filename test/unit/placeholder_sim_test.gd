extends GdUnitTestSuite


func test_same_seed_and_input_gives_same_run() -> void:
	var a: PlaceholderSim = PlaceholderSim.new(SimRng.new(9))
	var b: PlaceholderSim = PlaceholderSim.new(SimRng.new(9))
	for tick: int in 300:
		var move: Vector2 = Vector2.RIGHT if tick % 100 < 50 else Vector2.DOWN
		a.step(move)
		b.step(move)
	assert_vector(a.player).is_equal(b.player)
	assert_vector(a.pickup).is_equal(b.pickup)
	assert_int(a.score).is_equal(b.score)
	assert_int(a.ticks).is_equal(300)


func test_player_moves_and_stays_in_field() -> void:
	var sim: PlaceholderSim = PlaceholderSim.new(SimRng.new(1))
	var start: Vector2 = sim.player
	sim.step(Vector2.RIGHT)
	assert_float(sim.player.x).is_equal_approx(start.x + PlaceholderSim.SPEED_PER_TICK, 0.001)
	assert_vector(sim.previous_player).is_equal(start)
	for tick: int in 1000:
		sim.step(Vector2(-1.0, -1.0))
	assert_vector(sim.player).is_equal(Vector2.ZERO)


func test_diagonal_input_is_not_faster() -> void:
	var sim: PlaceholderSim = PlaceholderSim.new(SimRng.new(1))
	var start: Vector2 = sim.player
	sim.step(Vector2(1.0, 1.0))
	assert_float(sim.player.distance_to(start)).is_equal_approx(
		PlaceholderSim.SPEED_PER_TICK, 0.001
	)


func test_reaching_pickup_scores_and_moves_it() -> void:
	var sim: PlaceholderSim = PlaceholderSim.new(SimRng.new(4))
	var old_pickup: Vector2 = sim.pickup
	var collected: bool = false
	for tick: int in 2000:
		if sim.step(sim.pickup - sim.player):
			collected = true
			break
	assert_bool(collected).is_true()
	assert_int(sim.score).is_equal(1)
	assert_vector(sim.pickup).is_not_equal(old_pickup)


func test_pickup_spawns_inside_field() -> void:
	for seed_value: int in 30:
		var sim: PlaceholderSim = PlaceholderSim.new(SimRng.new(seed_value))
		assert_float(sim.pickup.x).is_between(0.0, PlaceholderSim.FIELD_SIZE.x)
		assert_float(sim.pickup.y).is_between(0.0, PlaceholderSim.FIELD_SIZE.y)
