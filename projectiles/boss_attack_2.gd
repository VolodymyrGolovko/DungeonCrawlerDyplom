extends BaseProjectile
class_name BossAttack2

func _ready():
	can_collide_allied = true
	can_collide_hostile = false
	is_grounded = false
	is_breakable = true
	
	character_damage = 15
	obstacle_damage = 1
	
	SPEED = 450
	RANGE = 2500
