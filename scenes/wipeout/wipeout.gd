extends Control

## The font used for tip messages.
@export var tip_font: Font
## The number of seconds per tip character.
@export var tip_typewriter_interval: float = 0.02
## The number of seconds each tip character takes to fade in.
@export var tip_character_fade_duration: float = 0.5

var _origin: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _wipe_color: Color = Color.BLACK
var _circle_tween: Tween
var _current_tip: String
var _visible_tip_characters: int = 0
var _tip_character_alphas: Array[float] = []
var _tip_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # fill parent
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE  # don't intercept mouse input
	self.z_index = 100


## Play the expanding wipeout transition from a point of origin with tip messages.[br][br]
## [param origin]: The coordinates of the point of origin at which the wipeout begins.[br]
## [param duration]: The duration, in seconds, of the wipeout animation.[br]
## [param tips]: An array of messages to display in order, cycling forward at an interval.
## [param tip_duration]: The duration, in seconds, each tip message lasts before cycling forward.
func expand(
	origin: Vector2,
	animation_duration: float = 0.5,
	tips: Array[String] = [],
	tip_duration: float = 5.0
) -> void:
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

	_radius = 0.0  # start at 0
	queue_redraw()

	_circle_tween = create_tween()
	_circle_tween.tween_method(
		func(value: float):
			_radius = value
			queue_redraw(),
		0.0,
		target_radius,
		animation_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	if tips.is_empty():
		return

	# only start the cycle AFTER the cycle expands
	await self.get_tree().create_timer(animation_duration).timeout

	# cycle through forever
	while true:
		for tip in tips:
			typewrite(tip)
			await self.get_tree().create_timer(tip_duration).timeout


func typewrite(text: String) -> void:
	_current_tip = text
	_visible_tip_characters = 0
	_tip_character_alphas.clear()

	for i in range(text.length()):
		_tip_character_alphas.append(0.0)

	if _tip_tween and _tip_tween.is_running():
		_tip_tween.kill()

	_tip_tween = create_tween()

	for i in range(text.length()):
		# fade in next character
		_tip_tween.tween_callback(
			func():
				_visible_tip_characters = i + 1
				queue_redraw()

				# new fade tween for each character
				var fade_tween: Tween = create_tween()
				fade_tween.tween_method(
					func(alpha: float):
						_tip_character_alphas[i] = alpha
						queue_redraw(),
					0.0,
					1.0,
					tip_character_fade_duration
				).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)

		_tip_tween.tween_interval(tip_typewriter_interval)


func _draw() -> void:
	self.draw_circle(
		_origin,
		_radius,
		_wipe_color
	)

	if _current_tip.is_empty():
		return

	var position: Vector2 = Vector2(40, size.y - 40)
	var font_size: int = 36

	for i in range(_visible_tip_characters):
		var character: String = _current_tip[i]
		var alpha: float = _tip_character_alphas[i]

		var character_color: Color = Color.WHITE
		character_color.a = alpha

		draw_string(
			tip_font,
			position,
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			character_color
		)

		position.x += tip_font.get_string_size(
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
