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
var _current_tip: String
var _visible_tip_characters: int = 0
var _tip_character_alphas: Array[float] = []
var _tip_tween: Tween
var _tip_cycle_running: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # fill parent
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE  # don't intercept mouse input
	self.z_index = 100


## Play the wipeout scene transition from a point of origin with tip messages.[br][br]
## [param scene_path]: The scene path to transition to.
## [param origin]: The coordinates of the point of origin at which the wipeout begins.[br]
## [param duration]: The duration, in seconds, of the wipeout animation.[br]
## [param tips]: An array of messages to display in order, cycling forward at an interval.
## [param tip_duration]: The duration, in seconds, each tip message lasts before cycling forward.
## [param circular_tips]: Whether or not to cycle through the tips in a circular loop.
func play(
	scene_path: String,
	origin: Vector2,
	animation_duration: float = 0.5,
	tips: Array[String] = [],
	tip_duration: float = 5.0,
	circular_tips: bool = true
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

	var status = ResourceLoader.load_threaded_request(scene_path)
	if status != OK:
		push_error("Failed to load scene at " + scene_path)
		return

	# animate circular wipe
	var circle_tween: Tween = create_tween()
	circle_tween.tween_method(
		func(value: float):
			_radius = value
			queue_redraw(),
		0.0,
		target_radius,
		animation_duration
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await circle_tween.finished

	if not tips.is_empty():
		_cycle_tips(tips, tip_duration, circular_tips)

	await _wait_for_scene(scene_path)

	# stop animation processes
	_tip_cycle_running = false
	if _tip_tween and _tip_tween.is_running():
		_tip_tween.kill()

	queue_redraw()

	# switch to loaded scene
	var packed_scene: PackedScene = ResourceLoader.load_threaded_get(scene_path)
	self.get_tree().change_scene_to_packed(packed_scene)
	await self.get_tree().process_frame  # wait for scene to enter tree

	# fade out circle
	var fade_out_circle_tween: Tween = create_tween()
	fade_out_circle_tween.tween_method(
		func(alpha: float):
			_wipe_color.a = alpha
			queue_redraw(),
		1.0,
		0.0,
		animation_duration,
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# fade out tip
	_fade_out_current_tip()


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
				var fade_in_tween: Tween = create_tween()
				fade_in_tween.tween_method(
					func(alpha: float):
						if not _tip_cycle_running:
							return

						_tip_character_alphas[i] = alpha
						queue_redraw(),
					0.0,
					1.0,
					tip_character_fade_duration
				).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		)

		_tip_tween.tween_interval(tip_typewriter_interval)


func _cycle_tips(
	tips: Array[String],
	tip_duration: float,
	circular: bool,
) -> void:
	_tip_cycle_running = true

	while _tip_cycle_running:
		for tip in tips:
			if not _tip_cycle_running:
				return

			typewrite(tip)
			await self.get_tree().create_timer(tip_duration).timeout

			if not _tip_cycle_running:
				return

			# fade out each character in tip
			_fade_out_current_tip()

			await get_tree().create_timer(tip_character_fade_duration).timeout

		if not circular:
			return


func _fade_out_current_tip():
	for i in range(_tip_character_alphas.size()):
		var fade_out_tip_tween: Tween = create_tween()
		fade_out_tip_tween.tween_method(
			func(alpha: float):
				_tip_character_alphas[i] = alpha
				queue_redraw(),
			_tip_character_alphas[i],
			0.0,
			tip_character_fade_duration
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _wait_for_scene(scene_path: String) -> void:
	while true:
		var status = ResourceLoader.load_threaded_get_status(scene_path)

		match status:
			ResourceLoader.THREAD_LOAD_LOADED:
				return
			ResourceLoader.THREAD_LOAD_FAILED:
				push_error("Failed to load scene at " + scene_path)
				return
			ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				push_error("The resource at " + scene_path + " is not a valid scene.")
				return

		await self.get_tree().process_frame


func _draw() -> void:
	self.draw_circle(
		_origin,
		_radius,
		_wipe_color
	)

	if _current_tip.is_empty():
		return

	var pos: Vector2 = Vector2(40, size.y - 40)
	var font_size: int = 36

	for i in range(_visible_tip_characters):
		var character: String = _current_tip[i]
		var alpha: float = _tip_character_alphas[i]

		var character_color: Color = Color.WHITE
		character_color.a = alpha

		draw_string(
			tip_font,
			pos,
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			character_color
		)

		pos.x += tip_font.get_string_size(
			character,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size
		).x
