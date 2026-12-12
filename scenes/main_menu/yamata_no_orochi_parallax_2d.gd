extends Parallax2D

## Determine which anchor type to use.
enum Anchor {
	LEFT,  ## Anchor to the left side.
	RIGHT,  ## Anchor to the right side.
}

## The speed at which the object rotates to a target angle.
@export var smoothness: float = 2.0
## The maximum number of degrees the object can rotate before being clamped.
@export var max_rotation_degrees: float = 2.0
## The side of the screen on which the sensor is placed.
@export var anchor: Anchor = Anchor.LEFT


func _process(delta: float) -> void:
	var viewport_size: Vector2 = self.get_viewport_rect().size
	var mouse_pos: Vector2 = self.get_global_mouse_position()

	var mouse_x_modifier: float

	# 1.5 and 0.5 instead of 1 and 0 so that the object still rotates even if the cursor is all the way at the opposite edge of the screen
	if anchor == Anchor.LEFT:
		# larger modifier when cursor is closer to the LEFT side
		mouse_x_modifier = 1.5 - mouse_pos.x / viewport_size.x
	else:
		# larger modifier when cursor is closer to RIGHT side
		mouse_x_modifier = 0.5 + mouse_pos.x / viewport_size.x

	var mouse_y_scaled: float = (1 - mouse_pos.y / viewport_size.y) * max_rotation_degrees

	var target: float = -deg_to_rad(
		clampf(mouse_y_scaled * mouse_x_modifier, 0.0, max_rotation_degrees)
		- max_rotation_degrees / 2
	)

	# interpolate to the target angle
	self.rotation = lerp_angle(self.rotation, target, clampf(smoothness * delta, 0.0, 1.0))
