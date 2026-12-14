extends AnimatableBody2D

var type : PlatformTypes.TYPES = 0

var allowed_types : Array[PlatformTypes.TYPES] = [
	PlatformTypes.TYPES.DEFAULT,
	PlatformTypes.TYPES.SPEED,
	PlatformTypes.TYPES.JUMP,
	PlatformTypes.TYPES.EXTRAJUMP,
	PlatformTypes.TYPES.ICE,
	PlatformTypes.TYPES.HIDE,
	PlatformTypes.TYPES.ONEWAY,
	PlatformTypes.TYPES.CONVEYOR,
	PlatformTypes.TYPES.TIMED,
	PlatformTypes.TYPES.BOUNCY
]

var conveyor_direction : int = 1

const SPEEDBOOST : float = 2.0
const ICE_SPEEDBOOST : float = 5.0
const ICE_ACCEL : float = 30.0
const ICE_DECEL : float = 40.0
const ICE_WALLSLIDE : float = 3.0

@onready var Tilemap : TileMapLayer = $Tilemap
@onready var TilemapDetails : TileMapLayer = $TilemapDetails

@onready var Collisionbox : CollisionPolygon2D = $Collisionbox
@onready var Effectbox : Area2D = $Effectbox

@onready var Timed : Timer = $Timed

static var tilesets : Dictionary = {
	PlatformTypes.TYPES.DEFAULT: preload("res://Tilesets/tileset_default.tres"),
	PlatformTypes.TYPES.SPEED: preload("res://Tilesets/tileset_speed.tres"),
	PlatformTypes.TYPES.JUMP: preload("res://Tilesets/tileset_jump.tres"),
	PlatformTypes.TYPES.EXTRAJUMP: preload("res://Tilesets/tileset_extrajump.tres"),
	PlatformTypes.TYPES.ICE: preload("res://Tilesets/tileset_ice.tres"),
	PlatformTypes.TYPES.HIDE: preload("res://Tilesets/tileset_hide.tres"),
	PlatformTypes.TYPES.ONEWAY: preload("res://Tilesets/tileset_oneway.tres"),
	PlatformTypes.TYPES.CONVEYOR: preload("res://Tilesets/tileset_conveyor.tres"),
	PlatformTypes.TYPES.TIMED: preload("res://Tilesets/tileset_default.tres"),
	PlatformTypes.TYPES.BOUNCY: preload("res://Tilesets/tileset_bouncy.tres"),
	"DISABLED": preload("res://Tilesets/tileset_extrajump.tres")
}

func _ready() -> void:
	change_platform()
	
func _physics_process(delta: float) -> void:
	for area in Effectbox.get_overlapping_areas():
		var body = area.get_parent()
		if body.is_in_group("player"):
			if body.applied_effect != type:
				remove_effect(body, body.applied_effect)
				apply_effect(body, type)

func set_tileset(key):
	Tilemap.tile_set = tilesets[type]
	TilemapDetails.tile_set = tilesets[type]
	
func change_platform():
	var prev_type : PlatformTypes.TYPES = type
	type = allowed_types.pick_random()
	set_tileset(type)
	
	if prev_type != type:
		if type == PlatformTypes.TYPES.CONVEYOR:
			conveyor_direction = randi_range(0, 1) * 2 - 1
			#animation player.speed scale = conveyor direction
			#animation player.play
		else:
			pass #animation player.stop()
			#set tileset
		
		if type == PlatformTypes.TYPES.ONEWAY:
			Collisionbox.one_way_collision = true
			set_collision_layer_value(2, false)
		else:
			Collisionbox.one_way_collision = false
			set_collision_layer_value(2, true)
		
		Collisionbox.disabled = false
		
		if type == PlatformTypes.TYPES.TIMED:
			Timed.start()
			var i = randi_range(0, 1)
			if i == 0:
				Collisionbox.disabled = false
				#set_tileset("DISABLED")

func apply_effect(body : CharacterBody2D, effect : PlatformTypes.TYPES):
	match effect:
		PlatformTypes.TYPES.SPEED:
			body.speed *= SPEEDBOOST
		PlatformTypes.TYPES.JUMP:
			body.jumpbuff = true
			body.old_jump_peak = body.jump_peak
		PlatformTypes.TYPES.HIDE:
			body.invsbuff = true
		PlatformTypes.TYPES.EXTRAJUMP:
			body.max_extra_jumps += 1
			body.extra_jumps = body.max_extra_jumps
		PlatformTypes.TYPES.ICE:
			body.speed *= ICE_SPEEDBOOST
			body.acceleration /= ICE_ACCEL
			body.deceleration /= ICE_DECEL
			body.wall_slide_speed *= ICE_WALLSLIDE
		PlatformTypes.TYPES.CONVEYOR:
			body.conveyor_direction = conveyor_direction
			body.on_conveyor = true
		PlatformTypes.TYPES.BOUNCY:
			body.bounce_enabled = true
	body.applied_effect = type
		

func remove_effect(body : CharacterBody2D, effect : PlatformTypes.TYPES):
	match effect:
		PlatformTypes.TYPES.SPEED:
			body.speed /= SPEEDBOOST
		PlatformTypes.TYPES.JUMP:
			body.jumpbuff = false
			body.old_jump_peak = 100.0 #find a way to make this not hardcoded
		PlatformTypes.TYPES.HIDE:
			body.invsbuff = false
		PlatformTypes.TYPES.EXTRAJUMP:
			body.max_extra_jumps -= 1
			body.extra_jumps = body.max_extra_jumps
		PlatformTypes.TYPES.ICE:
			body.speed /= ICE_SPEEDBOOST
			body.acceleration *= ICE_ACCEL
			body.deceleration *= ICE_DECEL
			body.wall_slide_speed /= ICE_WALLSLIDE
		PlatformTypes.TYPES.CONVEYOR:
			body.on_conveyor = false
		PlatformTypes.TYPES.BOUNCY:
			body.bounce_enabled = false
	body.applied_effect = PlatformTypes.TYPES.DEFAULT
	
func _on_timer_timeout() -> void:
	if type == PlatformTypes.TYPES.TIMED:
		Collisionbox.disabled = not Collisionbox.disabled
		if Collisionbox.disabled:
			set_tileset("DISABLED")
		else:
			set_tileset(type)
	else:
		Timed.stop()

func _on_effectbox_area_exited(area: Area2D) -> void:
	if area.get_parent().is_in_group("player"):
		remove_effect(area.get_parent(), area.get_parent().applied_effect)
