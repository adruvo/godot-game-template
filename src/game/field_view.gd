class_name FieldView
extends Control
## Draws the placeholder sim. Reads state, never changes it.

const PLAYER_RADIUS: float = 26.0
const RING_SECONDS: float = 0.45
const FRAME_MARGIN: float = 44.0

var sim: PlaceholderSim
var alpha: float = 1.0
var shake_offset: Vector2 = Vector2.ZERO

var _time: float = 0.0
var _rings: Array[Vector3] = []


func _process(delta: float) -> void:
	_time += delta
	for index: int in range(_rings.size() - 1, -1, -1):
		_rings[index].z += delta / RING_SECONDS
		if _rings[index].z >= 1.0:
			_rings.remove_at(index)
	queue_redraw()


## Expanding ring at a field position, shown when a pickup is collected.
func add_ring(field_position: Vector2) -> void:
	_rings.append(Vector3(field_position.x, field_position.y, 0.0))


## Field position under a point of this control, for mouse and touch steering.
func to_field(local_point: Vector2) -> Vector2:
	var area: Rect2 = _field_rect()
	return (local_point - area.position) / area.size * PlaceholderSim.FIELD_SIZE


func _field_rect() -> Rect2:
	var ratio: float = PlaceholderSim.FIELD_SIZE.x / PlaceholderSim.FIELD_SIZE.y
	# Leave room for the frame, which is drawn around the field.
	var inner: Vector2 = (size - Vector2(FRAME_MARGIN, FRAME_MARGIN) * 2.0).max(Vector2.ONE)
	var fitted: Vector2 = inner
	if inner.x / inner.y > ratio:
		fitted.x = inner.y * ratio
	else:
		fitted.y = inner.x / ratio
	return Rect2((size - fitted) * 0.5, fitted)


func _draw() -> void:
	if sim == null:
		return
	var area: Rect2 = _field_rect()
	area.position += shake_offset
	var unit: float = area.size.x / PlaceholderSim.FIELD_SIZE.x
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Palette.SURFACE
	frame.border_color = Palette.OUTLINE
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(28)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	frame.shadow_size = 24
	draw_style_box(frame, area.grow(FRAME_MARGIN - 8.0))
	var dot_color: Color = Color(Palette.OUTLINE, 0.5)
	for grid_x: int in range(100, int(PlaceholderSim.FIELD_SIZE.x), 100):
		for grid_y: int in range(100, int(PlaceholderSim.FIELD_SIZE.y), 100):
			draw_circle(area.position + Vector2(grid_x, grid_y) * unit, 2.5, dot_color)

	var pickup_at: Vector2 = area.position + sim.pickup * unit
	var pulse: float = 1.0 if Juice.reduced_motion else 1.0 + sin(_time * 5.0) * 0.12
	var pickup_color: Color = Palette.pickup()
	var pickup_radius: float = 22.0 * unit * pulse
	draw_circle(pickup_at, pickup_radius * 2.2, Color(pickup_color, 0.12), true, -1.0, true)
	var diamond: PackedVector2Array = PackedVector2Array()
	for corner: int in 4:
		diamond.append(pickup_at + Vector2.UP.rotated(TAU * float(corner) / 4.0) * pickup_radius)
	draw_colored_polygon(diamond, pickup_color)

	for ring: Vector3 in _rings:
		var center: Vector2 = area.position + Vector2(ring.x, ring.y) * unit
		var ring_color: Color = Color(pickup_color, 1.0 - ring.z)
		draw_arc(center, (30.0 + ring.z * 110.0) * unit, 0.0, TAU, 48, ring_color, 5.0 * unit, true)

	var player_field: Vector2 = sim.previous_player.lerp(sim.player, alpha)
	var player_at: Vector2 = area.position + player_field * unit
	var radius: float = PLAYER_RADIUS * unit
	draw_circle(player_at, radius * 2.0, Color(Palette.ACCENT, 0.14), true, -1.0, true)
	draw_circle(player_at, radius, Palette.ACCENT, true, -1.0, true)
	draw_circle(player_at, radius * 0.45, Palette.ACCENT_TEXT, true, -1.0, true)
