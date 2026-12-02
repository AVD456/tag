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
const ICE_SPEEDBOOST : float = 10.0
const ICE_ACCEL : float = 2.0
const ICE_DECEL : float = 1.0

@onready var Tilemap : TileMapLayer = $Tilemap
@onready var TilemapDetails : TileMapLayer = $TilemapDetails

@onready var Collisionbox : CollisionPolygon2D = $Collisionbox
@onready var Effectbox : Area2D = $Collisionbox

@onready var Timed : Timer = $Timed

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
	pass #later im going to make the colours change depending on the mode the platform is on
	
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
	pass

func remove_effect(body : CharacterBody2D, effect : PlatformTypes.TYPES):
	pass
	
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
		area.get_parent().remove_effect()
