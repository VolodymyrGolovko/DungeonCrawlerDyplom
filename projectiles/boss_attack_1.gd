extends BaseProjectile
class_name BossAttack1

func _ready():
	can_collide_allied = true
	can_collide_hostile = false
	is_grounded = false
	is_breakable = true
	can_bounce = false
	can_pierce = false
	
	character_damage = 25
	obstacle_damage = 1
	
	SPEED = 150 
	RANGE = 2000
