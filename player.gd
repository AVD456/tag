extends CharacterBody2D


#MAJOR ISSUE REMEMBER TO FIX FUTURE ME: the coyote jump eats the double jump so yeah


var speed : float = 150.0
var acceleration : float = 7.5
var deceleration : float = 10.0
var air_resistance : float = 5.0

var x_input : float = 0
var direction : int = 1

var max_extra_jumps : int = 1
var extra_jumps : int = 1

var jump_peak : float = 100.0:
	set(value):
		jump_peak = value
		_update_values()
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

var tag_cooldown_time : float = 3.0:
	set(value):
		jump_peak = value
		_update_values()
var tag_cooldown_timer : float = 0.0

const CONVEYOR_SPEED : float = 20.0
const JUMP_BOOST : float = 1.5

var applied_effect : PlatformTypes.TYPES = PlatformTypes.TYPES.DEFAULT

var on_conveyor : bool = false
var conveyor_direction : int = 1

var bounce_enabled : bool = false
var bounce_velocity : Vector2 = Vector2.ZERO
var old_jump_peak : float = jump_peak

var jumpbuff : bool = false
var invsbuff : bool = false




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
	
	bounce_velocity.x = (velocity.x if velocity.x != 0.0 else bounce_velocity.x)
	bounce_velocity.y = (velocity.y if velocity.y != 0.0 else bounce_velocity.y)
	
	x_input = Input.get_axis(left, right)
	velocity.x = lerp(velocity.x, x_input * speed * (1.2 if is_in else 1.0), delta * (acceleration if x_input else (deceleration if on_floor else air_resistance)))
	
	if x_input:
		direction = sign(int(x_input))
		
	Sprite.flip_h = false if direction == 1 else true
	
	print(extra_jumps)
	
	if (coyote_timer > 0.0 and jump_buffer_timer > 0.0) or (Input.is_action_just_pressed(up) and extra_jumps > 0 and not on_wall):
		jump_peak = (old_jump_peak if not on_floor else old_jump_peak * (JUMP_BOOST if jumpbuff else 1.0)) #i think this can be optimised if i change JUMPBOOST from 1 to 2 or smth in the platform code but need to check later)
		velocity.y = jump_velocity
		extra_jumps -= 1
		jump_buffer_timer = 0.0
		coyote_timer = 0.0
	
	if not Input.is_action_pressed(up) and velocity.y < (jump_velocity * jump_cutoff):
		velocity.y = lerp(velocity.y, 0.0, jump_cutoff_weight)
		
	velocity.y += (ascent_gravity if velocity.y < 0 else descent_gravity) * delta
	
	if on_floor:
		extra_jumps = max_extra_jumps
		if Input.is_action_just_pressed(down):
			set_collision_mask_value(3, false)
			await get_tree().create_timer(0.2).timeout
			set_collision_mask_value(3, true)
		is_wall_sliding = false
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
		var speed = CONVEYOR_SPEED * conveyor_direction * (-1 if on_right_wall else 1) #simplyfy this code later too lazy rn
		var added_speed = (speed - wall_slide_speed if speed < 0 else speed)
		if velocity.y > wall_slide_speed + (added_speed if on_conveyor else 0.0):
			velocity.y = wall_slide_speed + (added_speed if on_conveyor else 0.0)
		
	if on_conveyor:
		var speed_across_conveyor = velocity.x * conveyor_direction
		if is_on_ceiling():
			if speed_across_conveyor < CONVEYOR_SPEED:
				velocity.x -= (CONVEYOR_SPEED - max(speed_across_conveyor, 0)) * conveyor_direction #remember check this later, idk if thisw will work
		if on_floor:
			if speed_across_conveyor < CONVEYOR_SPEED:
				velocity.x += (CONVEYOR_SPEED - max(speed_across_conveyor, 0.0)) * conveyor_direction
		
	move_and_slide()
	
	for i in range(get_slide_collision_count()):
		_handle_contact(get_slide_collision(i))

	animate()
		
func _handle_contact(col : KinematicCollision2D):
	if bounce_enabled and bounce_velocity.length() > 50:
		var limit = 500
		velocity = bounce_velocity.bounce(col.get_normal()) * 0.75 #make the damping into a variable later... but might be useless so idk me
		velocity.x = clamp(velocity.x, -limit, limit)
		velocity.y = clamp(velocity.y, -limit, limit)
		bounce_enabled = false
		
func animate():
	if invsbuff:
		Sprite.hide()
	else:
		Sprite.show()
