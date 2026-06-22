extends BaseProjectile

class_name projectile_test

func _ready():
	can_collide_allied = false
	can_collide_hostile = true
	is_grounded = false
	is_breakable = true
	bounces = 2
	pierces = 2
	
	obstacle_damage = 1
	
	SPEED = 750
	RANGE = 2000
