extends Sprite2D

## The movement speed of the image in pixels per second.
@export var movement_velocity: float = 60.0
## The width of one repeated image in pixels.
@export var texture_width: float = 1920.0

var _starting_x: float


func _ready() -> void:
	_starting_x = self.position.x


func _process(delta: float) -> void:
	self.position.x += movement_velocity * delta

	# reposition the image to make it scroll forever
	if self.position.x >= _starting_x + texture_width:
		self.position.x -= texture_width
	elif self.position.x <= _starting_x - texture_width:
		self.position.x += texture_width
