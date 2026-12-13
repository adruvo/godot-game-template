extends Control
## Placeholder game view that proves the loop menu -> game -> pause -> menu.
## The view reads input, steps the sim at a fixed rate and adds juice. All rules are in
## src/sim/placeholder_sim.gd. Replace this folder in a real game.

const TICKS_PER_SECOND: int = 60

var _sim: PlaceholderSim
var _ticker: FixedTick = FixedTick.new(TICKS_PER_SECOND)
var _shake: ScreenShake = ScreenShake.new()
var _pause_menu: PauseMenu
var _pointer_down: bool = false
var _pointer_position: Vector2 = Vector2.ZERO
var _leaving: bool = false

@onready var _content: MarginContainer = %Content
@onready var _field: FieldView = %Field
@onready var _score: Label = %Score
@onready var _pause_button: Button = %PauseButton
@onready var _hints: HintBar = %Hints


func _ready() -> void:
	var today: Dictionary = Time.get_date_dict_from_system(true)
	var year: int = today["year"]
	var month: int = today["month"]
	var day: int = today["day"]
	_sim = PlaceholderSim.new(SimRng.new(SimRng.daily_seed(year, month, day)))
	_field.sim = _sim
	_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_pause_button.pressed.connect(open_pause)
	_hints.set_hints(
		[&"move_left", &"move_right", &"move_up", &"move_down", &"pause"],
		["HINT_LEFT", "HINT_RIGHT", "HINT_UP", "HINT_DOWN", "HINT_PAUSE"]
	)
	_field.gui_input.connect(_on_field_input)


func _process(delta: float) -> void:
	var move: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if _pointer_down and move == Vector2.ZERO:
		var target: Vector2 = _field.to_field(_pointer_position)
		var offset: Vector2 = target - _sim.player
		move = (
			offset.normalized() if offset.length() > PlaceholderSim.SPEED_PER_TICK else Vector2.ZERO
		)
	for tick: int in _ticker.advance(delta):
		if _sim.step(move):
			_on_pickup()
	_shake.strength = Settings.data.screen_shake
	_field.shake_offset = _shake.update(delta)
	_field.alpha = _ticker.alpha()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and _pause_menu == null:
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	# Pause when the window loses focus or the app goes to the background.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated():
			# Deferred: the tree cannot take the menu while it passes the notification on.
			open_pause.call_deferred()


func score() -> int:
	return _sim.score


func is_pause_open() -> bool:
	return _pause_menu != null


func open_pause() -> void:
	if _pause_menu != null or _leaving or SceneRouter.is_transitioning:
		return
	_pointer_down = false
	get_tree().paused = true
	Events.pause_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_on_menu_requested)
	UiOverlay.open(_content, _pause_menu, self)


func _on_resumed() -> void:
	_pause_menu = null
	get_tree().paused = false
	Events.pause_changed.emit(false)


func _on_menu_requested() -> void:
	_leaving = true
	_finish_run()
	SceneRouter.go_to_menu()


func _on_pickup() -> void:
	_score.text = str(_sim.score)
	_score.pivot_offset = _score.size * 0.5
	Juice.punch(_score, 0.25)
	_field.add_ring(_sim.player)
	_shake.add_trauma(0.4)
	HitStop.trigger(get_tree(), 0.04)
	Audio.play_sfx(&"pickup", 0.06)
	Platform.backend.add_stat_int(GameConfig.STAT_PICKUPS, 1)
	if _sim.score == 1:
		Platform.backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_PICKUP)


## Persists the run: save file, stats and the daily leaderboard.
func _finish_run() -> void:
	if SaveProfile.record_run(Save.data, _sim.score, _sim.score):
		Events.toast_requested.emit("TOAST_NEW_BEST")
	Save.save_game()
	Platform.backend.add_stat_int(GameConfig.STAT_RUNS, 1)
	Platform.backend.store_stats()
	if _sim.score > 0:
		Platform.backend.submit_score(GameConfig.LEADERBOARD_DAILY, _sim.score)


func _on_field_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			_pointer_down = button.pressed
			_pointer_position = button.position
	elif event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		_pointer_position = motion.position
