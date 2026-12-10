extends Control

var radius: float = 0.0
var wipe_color: Color = Color.BLACK
var tween: Tween

var _origin: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # fill parent
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE  # don't intercept mouse input
	self.z_index = 100


func play(origin: Vector2, duration: float = 0.5) -> void:
	_origin = origin

	# origin is in viewport coords
	var target_radius: float = 0.0
	var corners = [
		Vector2.ZERO,
		Vector2(self.size.x, 0),
		Vector2(0, self.size.y),
		self.size
	]

	# target radius is farthest distance to cover all four corners
	for corner in corners:
		target_radius = maxf(target_radius, origin.distance_to(corner))

	radius = 0.0  # start at 0
	queue_redraw()

	tween = create_tween()
	tween.tween_method(
		func(value: float):
			radius = value
			queue_redraw(),
		0.0,
		target_radius,
		duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _draw() -> void:
	draw_circle(
		_origin,
		radius,
		wipe_color
	)
