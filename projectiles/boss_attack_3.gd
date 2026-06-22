extends BaseProjectile
class_name BossAttack3

func _ready():
	can_collide_allied = true
	can_collide_hostile = false
	is_grounded = false
	is_breakable = true
	can_bounce = true
	bounces = 4
	is_enemy_projectile = true
	
	character_damage = 45
	obstacle_damage = 1
	
	SPEED = 600
	RANGE = 4000
