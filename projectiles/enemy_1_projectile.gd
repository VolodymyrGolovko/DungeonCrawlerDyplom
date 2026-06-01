extends BaseProjectile

class_name Enemy1Projectile

func _ready():
	can_collide_allied = true
	can_collide_hostile = false
	is_grounded = false
	is_breakable = true
	can_bounce = false
	can_pierce = false
	
	obstacle_damage = 1
	
	SPEED = 300
	RANGE = 2000
