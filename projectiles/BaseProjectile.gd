extends Area2D
class_name BaseProjectile

@export var can_collide_allied: bool
@export var can_collide_hostile: bool
@export var is_grounded: bool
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

func _physics_process(delta):
	var direction = Vector2.RIGHT.rotated(rotation)
	var step_distance = SPEED * delta

	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, global_position + direction * step_distance * 1.5)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]

	var result = space_state.intersect_ray(query)

	if result:
		if result.collider is TileMapLayer or result.collider is TileMap or result.collider is StaticBody2D:
			if can_bounce and bounces > 0:
				global_position = result.position
				execute_ricochet(result.normal)
				global_position += Vector2.RIGHT.rotated(rotation) * 2.0
				return
			else:
				global_position = result.position 
				destroy()
				return

	global_position += direction * step_distance
	travelled_distance += step_distance
	
	if travelled_distance > RANGE:
		destroy()

func _on_body_entered(body: Node2D):
	if body is CharacterBody2D and body.has_method("projectile_collision_reaction"):
		if body is Player and can_collide_allied:
			body.projectile_collision_reaction(self)
		elif body.is_in_group("enemy") and can_collide_hostile:
			body.projectile_collision_reaction(self)

func execute_ricochet(normal: Vector2):
	bounces -= 1
	
	if not is_enemy_projectile and GameManager.has_ricochet_fury:
		character_damage = int(character_damage * 1.2)
		
	var current_dir = Vector2.RIGHT.rotated(rotation)
	var reflected_dir = current_dir.bounce(normal)
	rotation = reflected_dir.angle()

func character_collision_reaction():
	if can_pierce and pierces > 0:
		pierces -= 1
	else:
		destroy()

func destroy():
	queue_free()
