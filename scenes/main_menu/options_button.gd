extends Button

## Determine which pivot type to use.
enum Pivot {
	TOP,  ## Pivot to the top.
	CENTER,  ## Pivot to the center.
	BOTTOM,  ## Pivot to the bottom.
}

## The parent options scroll container.
@export var scroll_container: ScrollContainer
## The vertical compression scale of the animation.
@export var compression_scale: float = 0.8
## The vertical compression time of the animation.
@export var compression_duration: float = 0.2
## The vertical decompression scale of the animation.
@export var decompression_scale: float = 1.1
## The vertical decompression time of the animation.
@export var decompression_duration: float = 0.2
## The time it takes to transition back to the original size.
@export var restoration_duration: float = 0.1
## The side of the button on which the pivot is placed.
@export var pivot: Pivot = Pivot.CENTER
## The wipeout effect scene.
@export var wipeout_scene: PackedScene

var _scale_tween: Tween


func _ready() -> void:
	await self.get_tree().process_frame

	match pivot:
		Pivot.TOP:
			self.pivot_offset = Vector2(self.size.x / 2, 0)
		Pivot.CENTER:
			self.pivot_offset = self.size / 2
		Pivot.BOTTOM:
			self.pivot_offset = Vector2(self.size.x / 2, self.size.y)

	self.button_down.connect(_on_button_down)
	self.button_up.connect(_on_button_up)
	self.pressed.connect(_on_pressed)


func _on_button_down():
	if _scale_tween:
		_scale_tween.kill()

	_scale_tween = create_tween()
	_scale_tween.tween_property(
		self,
		"scale",
		Vector2(1.0, compression_scale),
		compression_duration
	).set_trans(_scale_tween.TRANS_BACK).set_ease(_scale_tween.EASE_OUT)


func _on_button_up():
	if _scale_tween:
		_scale_tween.kill()

	_scale_tween = create_tween()
	_scale_tween.tween_property(
		self,
		"scale",
		Vector2(1.0, decompression_scale),
		decompression_duration
	).set_trans(_scale_tween.TRANS_BACK).set_ease(_scale_tween.EASE_OUT)

	_scale_tween.tween_property(
		self,
		"scale",
		Vector2.ONE,
		restoration_duration
	).set_trans(_scale_tween.TRANS_QUAD).set_ease(_scale_tween.EASE_OUT)


func _on_pressed():
	# don't process if user was dragging
	if not self.scroll_container.on_button_pressed():
		return

	await self.get_tree().create_timer(decompression_duration).timeout

	var wipeout = wipeout_scene.instantiate() as Control
	self.get_tree().root.add_child(wipeout)

	var button_center = get_global_rect().get_center()
	wipeout.expand(button_center)
