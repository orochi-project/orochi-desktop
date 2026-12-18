# Adapted from: https://github.com/Eranot/godot-resizable
# License: MIT.
# Thanks!

@tool
extends Control

## Determine which handle(s) to activate.
enum Handle {
	NONE = 0,  ## No handle.
	TOP = 1,  ## Handle on the top.
	BOTTOM = 2,  ## Handle on the bottom.
	LEFT = 4,  ## Handle on the left.
	RIGHT = 8,  ## Handle on the right.
	TOP_LEFT = 16,  ## Handle on the top-left corner.
	TOP_RIGHT = 32,  ## Handle on the top-right corner.
	BOTTOM_LEFT = 64,  ## Handle on the bottom-left corner.
	BOTTOM_RIGHT = 128,  ## Handle on the bottom-right corner.
}

## Determine which resize mode to use.
enum Mode {
	SIZE,  ## The parent's size will be changed, and position may also change.
	MINIMUM_SIZE,  ## The parent's minimum size will be changed, and position will not be changed.
}

## Whether or not the container can be resized.
@export var active: bool = true

## The resize mode to use.
@export var mode: Mode = Mode.SIZE

## The thickness of the resize control border.
@export var border_width: int = 6

## The minimum size the parent can be.
@export var minimum_size: Vector2 = Vector2(0, 0)

## The maximum size the parent can reach.
@export var maximum_size: Vector2 = Vector2(0, 0)

## Whether or not the parent can be resized beyond the viewport
@export var resizable_beyond_viewport: bool = false

## The active handles.
@export_flags(
	"Top",
	"Bottom",
	"Left",
	"Right",
	"Top Left",
	"Top Right",
	"Bottom Left",
	"Bottom Right",
) var active_handles: int = 255

var _is_resizing: bool = false
var _initial_resize_position: Vector2
var _initial_parent_size: Vector2
var _initial_parent_position: Vector2
var _selected_handle: Handle = Handle.NONE

@onready var _parent: Control = self.get_parent()


func _enter_tree():
	self.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if not active and not (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and not event.pressed
	):
		return

	if event is InputEventMouseMotion:
		_on_mouse_move(event)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_on_mouse_click(event)


func _on_mouse_move(event):
	var handle: Handle = _selected_handle if _is_resizing else _get_hovered_handle()
	if handle != Handle.NONE and not active_handles & handle:  # selecting a disabled handle
		DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
		return

	match handle:
		Handle.TOP, Handle.BOTTOM:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_VSIZE)
			self.get_viewport().set_input_as_handled()
		Handle.LEFT, Handle.RIGHT:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_HSIZE)
			self.get_viewport().set_input_as_handled()
		Handle.TOP_LEFT, Handle.BOTTOM_RIGHT:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_FDIAGSIZE)
			self.get_viewport().set_input_as_handled()
		Handle.TOP_RIGHT, Handle.BOTTOM_LEFT:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_BDIAGSIZE)
			self.get_viewport().set_input_as_handled()
		Handle.NONE:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)

	# if the resize is in progress
	if _is_resizing:
		if mode == Mode.SIZE:
			_parent.size = _get_new_size()
			_parent.position = _get_new_position(_parent.position, _parent.size)
		elif mode == Mode.MINIMUM_SIZE:
			_parent.custom_minimum_size = _get_new_size()


func _on_mouse_click(event: InputEventMouseButton) -> void:
	if event.pressed:
		if _is_resizing:
			return

		var handle: Handle = _get_hovered_handle()
		if handle == Handle.NONE or not active_handles & handle:
			return

		_is_resizing = true
		_initial_resize_position = self.get_global_mouse_position()
		_initial_parent_size = (
			_parent.size if mode == Mode.SIZE
			else _parent.custom_minimum_size
		)
		_initial_parent_position = _parent.position
		_selected_handle = handle

		# consume mouse clicks when resizing
		# prevent clicks from activating a control underneath the container when resizing
		self.get_viewport().set_input_as_handled()
	else:
		if _is_resizing:
			self.get_viewport().set_input_as_handled()

		_is_resizing = false
		_selected_handle = Handle.NONE


func _get_new_size() -> Vector2:
	var mouse_delta: Vector2 = _get_mouse_position() - _initial_resize_position
	var new_size: Vector2 = _initial_parent_size

	match _selected_handle:
		Handle.TOP:
			new_size.y -= mouse_delta.y
		Handle.BOTTOM:
			new_size.y += mouse_delta.y
		Handle.LEFT:
			new_size.x -= mouse_delta.x
		Handle.RIGHT:
			new_size.x += mouse_delta.x
		Handle.TOP_LEFT:
			new_size -= mouse_delta
		Handle.TOP_RIGHT:
			new_size += Vector2(mouse_delta.x, -mouse_delta.y)
		Handle.BOTTOM_LEFT:
			new_size += Vector2(-mouse_delta.x, mouse_delta.y)
		Handle.BOTTOM_RIGHT:
			new_size += mouse_delta

	return _clamp_to_size_bounds(new_size)


func _get_mouse_position() -> Vector2:
	return self.get_global_mouse_position().clamp(
		Vector2.ZERO,
		self.get_viewport_rect().size
	) if not resizable_beyond_viewport else self.get_global_mouse_position()


func _get_new_position(position: Vector2, size: Vector2) -> Vector2:
	match _selected_handle:
		Handle.LEFT, Handle.TOP_LEFT:
			position = _initial_parent_position - (size - _initial_parent_size)
		Handle.TOP, Handle.RIGHT, Handle.TOP_RIGHT:
			var x = _initial_parent_position.x
			var y = _initial_parent_position.y - (size.y - _initial_parent_size.y)
			position = Vector2(x, y)
		Handle.BOTTOM_LEFT:
			var x = _initial_parent_position.x - (size.x - _initial_parent_size.x)
			var y = _initial_parent_position.y
			position = Vector2(x, y)

	return position


func _get_hovered_handle() -> Handle:
	var mouse_position: Vector2 = self.get_global_mouse_position()
	var parent_rect: Rect2 = _parent.get_global_rect()
	var is_near_y_top: bool = _is_near(mouse_position.y, parent_rect.position.y)
	var is_near_x_left: bool = _is_near(mouse_position.x, parent_rect.position.x)
	var is_near_y_bottom: bool = _is_near(
		mouse_position.y,
		parent_rect.position.y + parent_rect.size.y
	)
	var is_near_x_right: bool = _is_near(
		mouse_position.x,
		parent_rect.position.x + parent_rect.size.x
	)

	if is_near_y_top and is_near_x_left:
		return Handle.TOP_LEFT
	elif is_near_y_top and is_near_x_right:
		return Handle.TOP_RIGHT
	elif is_near_y_bottom and is_near_x_left:
		return Handle.BOTTOM_LEFT
	elif is_near_y_bottom and is_near_x_right:
		return Handle.BOTTOM_RIGHT

	var is_inside_container = mouse_position.x >= parent_rect.position.x - border_width \
			and mouse_position.x <= parent_rect.position.x + parent_rect.size.x + border_width \
			and mouse_position.y >= parent_rect.position.y - border_width \
			and mouse_position.y <= parent_rect.position.y + parent_rect.size.y + border_width

	if is_inside_container:
		if is_near_y_top:
			return Handle.TOP
		elif is_near_y_bottom:
			return Handle.BOTTOM
		elif is_near_x_left:
			return Handle.LEFT
		elif is_near_x_right:
			return Handle.RIGHT

	return Handle.NONE


func _is_near(value1, value2):
	return abs(value1 - value2) <= border_width


func _clamp_to_size_bounds(new_size: Vector2) -> Vector2:
	new_size.x = maxf(new_size.x, minimum_size.x)
	new_size.y = maxf(new_size.y, minimum_size.y)

	if maximum_size.x > 0:
		new_size.x = minf(new_size.x, maximum_size.x)
	if maximum_size.y > 0:
		new_size.y = minf(new_size.y, maximum_size.y)

	return new_size
