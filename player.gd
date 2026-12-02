extends CharacterBody2D

var speed : float = 150.0
var acceleration : float = 7.5
var deceleration : float = 10.0
var air_resistance : float = 5.0

var x_input : float = 0
var direction : int = 1

var max_extra_jumps : int = 1
var extra_jumps : int = 1

var jump_peak : float = 100.0
var ascent_time : float = 0.5
var descent_time : float = 0.4
var jump_velocity = (2 * jump_peak / ascent_time) * -1
var ascent_gravity = ((-2 * jump_peak) / (ascent_time * ascent_time)) * -1
var descent_gravity = ((-2 * jump_peak) / (descent_time * descent_time)) * -1

var jump_cutoff : float = 0.5
var jump_cutoff_weight : float = 0.2

var jump_buffer_time : float = 0.2
var jump_buffer_timer : float = 0.0
var coyote_time : float = 0.1
var coyote_timer : float = 0.0

var is_wall_sliding : bool = false
var wall_slide_speed : float = 40.0
var wall_jump_velocity : Vector2 = Vector2(200, -300)

var on_floor : bool = false
var on_left_wall : bool = false
var on_right_wall : bool = false
var on_wall : bool = on_left_wall or on_right_wall

var was_on_wall : bool = false
var was_on_floor : bool = false

var is_jumping : bool = false

@export var up : String = "u1"
@export var down : String = "d1"
@export var left : String = "l1"
@export var right : String = "r1"

@onready var Sprite : AnimatedSprite2D = $Sprite
@onready var Hitbox : Area2D = $Hitbox

@onready var LeftWallchecker : RayCast2D = $LeftWallchecker
@onready var RightWallchecker : RayCast2D = $RightWallchecker

@onready var CooldownText : Label = $CooldownText

var is_in : bool = false
var can_tag : bool = false
var was_in : bool = false


const CONVEYOR_SPEED


func _update_values():
	jump_velocity = (2 * jump_peak / ascent_time) * -1
	ascent_gravity = ((-2 * jump_peak) / (ascent_time * ascent_time)) * -1
	descent_gravity = ((-2 * jump_peak) / (descent_time * descent_time)) * -1

func _update_timers(delta):
	if is_on_floor():
		coyote_timer = coyote_time
	else:
		coyote_timer = max(coyote_timer - delta, 0.0)
		
	if Input.is_action_just_pressed(up):
		jump_buffer_timer = jump_buffer_time
	else:
		jump_buffer_timer = max(jump_buffer_timer - delta, 0.0)

func _ready() -> void:
	_update_values()

func _physics_process(delta: float) -> void:
	_update_timers(delta)
	
	on_floor = is_on_floor()
	on_left_wall = LeftWallchecker.is_colliding()
	on_right_wall = RightWallchecker.is_colliding()
	on_wall = on_left_wall or on_right_wall
		
	x_input = Input.get_axis(left, right)
	velocity.x = lerp(velocity.x, x_input * speed, delta * (acceleration if x_input else (deceleration if on_floor else air_resistance)))
	
	if x_input:
		direction = sign(int(x_input))
		
	Sprite.flip_h = false if direction == 1 else true
	
	print(extra_jumps)
	
	if (coyote_timer > 0.0 and jump_buffer_timer > 0.0) or (Input.is_action_just_pressed(up) and extra_jumps > 0 and not on_wall):
		velocity.y = jump_velocity
		extra_jumps -= 1
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
	
	if not Input.is_action_pressed(up) and velocity.y < (jump_velocity * jump_cutoff):
		velocity.y = lerp(velocity.y, 0.0, jump_cutoff_weight)
		
	velocity.y += (ascent_gravity if velocity.y < 0 else descent_gravity) * delta
	
	if on_floor:
		extra_jumps = max_extra_jumps
	else:
		if (on_left_wall and x_input < 0) or (on_right_wall and x_input > 0):
			is_wall_sliding = true
		elif not on_wall:
			is_wall_sliding = false
			
		if Input.is_action_just_pressed(up) and is_wall_sliding:
			velocity.x = wall_jump_velocity.x * (-1 if on_right_wall else 1)
			velocity.y = wall_jump_velocity.y
			is_jumping = true
	
	if is_wall_sliding: #make player unable to wallslide on ice
		extra_jumps = max_extra_jumps
		if velocity.y > wall_slide_speed:
			velocity.y = wall_slide_speed
		
	move_and_slide()

	
