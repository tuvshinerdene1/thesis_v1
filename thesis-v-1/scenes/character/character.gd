# character.gd (script for character)
extends Node3D
class_name GridCharacter


signal movement_finished
#Cardomal directions 
enum Direction {NORTH, EAST, SOUTH, WEST}
# direction vectors mapped to Vector2i ( X= columns, Y = rows)
const DIRECTION_VECTORS = {
	Direction.NORTH : Vector2i(0, -1),
	Direction.EAST: Vector2i(1, 0),
	Direction.SOUTH: Vector2i(0, 1),
	Direction.WEST: Vector2i(-1, 0)
}
# rotation angles in degrees for each cardinal direction
const DIRECTION_ANGLES = {
	Direction.NORTH: 180.0,
	Direction.EAST: 90.0,
	Direction.SOUTH: 0.0,
	Direction.WEST: 270.0
}

@export var step_duration: float = 0.3
@onready var visual_pivot: Node3D = $VisualPivot
@onready var mesh_instance: MeshInstance3D = $VisualPivot/Model


# Grid position tracking
var grid_position: Vector2i = Vector2i.ZERO
var current_direction: Direction = Direction.EAST
var is_moving: bool = false
var has_leaf: bool = false

func initialize_at_grid(start_grid_pos: Vector2i, start_dir: Direction = Direction.EAST, tile_size: float = 1.0):
	grid_position = start_grid_pos
	current_direction = start_dir
	var size_y = mesh_instance.mesh.get_aabb().size.y * mesh_instance.scale.y
	
	# snap position and rotation in 3d world space
	global_position = Vector3(grid_position.x * tile_size,size_y/2 , grid_position.y*tile_size)
	visual_pivot.rotation_degrees.y = wrapf(DIRECTION_ANGLES[current_direction], 0.0, 360.0)
	
#-----------------------------
# CORE API FUNCTIONS 
#-----------------------------
func move_forward(tile_size: float = 1.0) -> void:
	if is_moving:
		return
	var dir_vector = DIRECTION_VECTORS[current_direction]
	grid_position += dir_vector
	var target_world_pos = Vector3(grid_position.x * tile_size, global_position.y, grid_position.y * tile_size)
	is_moving = true
	var tween = create_tween()
	tween.tween_property(self, "global_position", target_world_pos, step_duration)
	tween.finished.connect(func():
		is_moving = false
		movement_finished.emit()
	)

func turn_left() -> void:
	if is_moving:
		return
	# cycle direction counter-clockwise
	current_direction = (current_direction - 1 + 4) % 4 as Direction
	_animate_rotation()

func turn_right() -> void:
	if is_moving:
		return
	# cycle direction clockwise
	current_direction = (current_direction + 1) % 4 as Direction
	_animate_rotation()

func pick_up()->void:
	if is_moving:
		return
	if has_leaf:
		print("already has leaf!")
		return
	has_leaf = true

func put_down()->void:
	if is_moving:
		return
	if not has_leaf:
		print("doesnt have leaf")
		return
	has_leaf = true

#-----------------------------
# SENSOR & HELPER FUNCTIONS
#-----------------------------
func get_current_position() -> Vector2i:
	return grid_position

func get_front_grid_position() -> Vector2i:
	return grid_position + DIRECTION_VECTORS[current_direction]

func get_right_grid_position() -> Vector2i:
	var right_dir := _get_relative_direction(1)
	return grid_position + DIRECTION_VECTORS[right_dir]

func get_left_grid_position() -> Vector2i:
	var left_dir := _get_relative_direction(-1)
	return grid_position + DIRECTION_VECTORS[left_dir]

func _get_relative_direction(step_offset: int) -> Direction:
	return ((current_direction + step_offset) % 4 + 4) % 4 as Direction
	
func _animate_rotation() -> void:
	is_moving = true
	var target_angle: float = DIRECTION_ANGLES[current_direction]
	var current_angle: float = visual_pivot.rotation_degrees.y
	var delta_deg: float = rad_to_deg(angle_difference(deg_to_rad(current_angle), deg_to_rad(target_angle)))
	var final_angle: float = current_angle + delta_deg

	var tween = create_tween()
	tween.tween_property(visual_pivot, "rotation_degrees:y", final_angle, step_duration * 0.8)
	tween.finished.connect(func():
		# Keep angle cleanly normalized in [0, 360)
		visual_pivot.rotation_degrees.y = wrapf(final_angle, 0.0, 360.0)
		is_moving = false
		movement_finished.emit()
	)
	
