extends GdUnitTestSuite
## Runs the placeholder game scene: movement, pause menu, resume.

const GAME: String = "res://src/game/game.tscn"

var _dir: String


func before() -> void:
	_dir = create_temp_dir("game_flow")
	DevTools.force_automated = true


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	Save.use_path(_dir.path_join("save.json"))


func after_test() -> void:
	get_tree().paused = false
	Input.action_release(&"move_right")
	Engine.time_scale = 1.0


func after() -> void:
	DevTools.force_automated = false
	Settings.set_reduced_motion(false)


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func test_held_action_moves_the_player() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(2)
	var field: FieldView = runner.find_child("Field")
	var start: Vector2 = field.sim.player
	Input.action_press(&"move_right")
	await runner.simulate_frames(20)
	Input.action_release(&"move_right")
	assert_float(field.sim.player.x).is_greater(start.x)
	assert_float(field.sim.player.y).is_equal(start.y)
	assert_int(field.sim.ticks).is_greater(0)


func test_pause_key_opens_menu_pauses_tree_and_escape_resumes() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(2)
	await _key(runner, KEY_ESCAPE)
	var menu: PauseMenu = runner.find_child("PauseMenu")
	assert_object(menu).is_not_null()
	assert_bool(get_tree().paused).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(menu.resume_button())
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_bool(get_tree().paused).is_false()
	assert_object(runner.find_child("PauseMenu", true, false)).is_null()


func test_leaving_the_app_opens_a_visible_pause_menu_and_back_closes_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(2)
	var was_automated: bool = DevTools.force_automated
	DevTools.force_automated = false
	# The way the engine sends it: to the whole tree, which is locked meanwhile.
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	await runner.simulate_frames(4)
	DevTools.force_automated = was_automated
	assert_object(runner.find_child("PauseMenu", true, false)).is_not_null()
	Mobile.press_back()
	await runner.simulate_frames(3)
	assert_object(runner.find_child("PauseMenu", true, false)).is_null()
	assert_bool(get_tree().paused).is_false()


func test_sim_does_not_advance_while_paused() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(2)
	var field: FieldView = runner.find_child("Field")
	await _key(runner, KEY_ESCAPE)
	var ticks: int = field.sim.ticks
	await runner.simulate_frames(10)
	assert_int(field.sim.ticks).is_equal(ticks)
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(5)
	assert_bool(get_tree().paused).is_false()
	assert_int(field.sim.ticks).is_greater(ticks)


func test_pause_menu_opens_settings_and_main_menu_asks_first() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(2)
	await _key(runner, KEY_ESCAPE)
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	assert_object(runner.find_child("SettingsScreen")).is_not_null()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("SettingsScreen", true, false)).is_null()
	assert_object(runner.find_child("PauseMenu")).is_not_null()
	await _key(runner, KEY_DOWN)
	await _key(runner, KEY_ENTER)
	var dialog: ConfirmDialog = runner.find_child("ConfirmDialog")
	assert_object(dialog).is_not_null()
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("ConfirmDialog", true, false)).is_null()
	assert_bool(get_tree().paused).is_true()
	await _key(runner, KEY_ESCAPE)


func test_field_view_maps_points_to_field() -> void:
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	var field: FieldView = runner.find_child("Field")
	var center: Vector2 = field.to_field(field.size * 0.5)
	assert_float(center.x).is_equal_approx(PlaceholderSim.FIELD_SIZE.x * 0.5, 1.0)
	assert_float(center.y).is_equal_approx(PlaceholderSim.FIELD_SIZE.y * 0.5, 1.0)
