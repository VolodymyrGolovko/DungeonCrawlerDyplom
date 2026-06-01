extends Area2D

class_name BaseProjectile

# Properties
@export var can_collide_allied: bool
@export var can_collide_hostile: bool
@export var is_grounded: bool #false = is aerial
@export var is_breakable: bool
@export var can_bounce: bool
@export var can_pierce: bool

@export var character_damage: int = 0
@export var is_enemy_projectile: bool = false 
@export var obstacle_damage: int = 0
@export var pierces: int = 0
@export var bounces: int = 0
@export var travelled_distance: int = 0

@export var SPEED: int = 0
@export var RANGE: int = 0

# Функція, яка відповідає ЗА РУХ (виконується кожен кадр)
func _physics_process(delta):
	var direction = Vector2.RIGHT.rotated(rotation)
	
	# Рухаємо кулю
	global_position += direction * SPEED * delta
	travelled_distance += SPEED * delta
	
	# Якщо пролетіла занадто далеко - знищуємо
	if travelled_distance > RANGE:
		destroy()

# Функція, яка відповідає ТІЛЬКИ ЗА ЗІТКНЕННЯ (виконується при ударі)
func _on_body_entered(body: Node2D):
	# 1. Врізалися у стіну (TileMapLayer)
	if body is TileMapLayer:
		obstacle_collision_reaction()
		return
	
	# 2. Якщо врізалися в персонажа (Гравця або Ворога)
	if body is CharacterBody2D and body.has_method("projectile_collision_reaction"):
	
		# Якщо це ворожа куля і вона влучила в гравця
		if body is Player and can_collide_allied:
			body.projectile_collision_reaction(self)
	   
		# Якщо це твоя куля і вона влучила у ворога (перевіряємо по групі "enemy")
		elif body.is_in_group("enemy") and can_collide_hostile:
			body.projectile_collision_reaction(self)

func obstacle_collision_reaction():
	if can_bounce and (bounces > 0):
		bounces -= 1
		bounce()
	else:
		destroy()

func character_collision_reaction():
	if can_pierce and (pierces > 0):
		pierces -= 1
		pierce()
	else:
		destroy()

func pierce(): 
	pass

func bounce(): 
	pass

func destroy():
	queue_free()
