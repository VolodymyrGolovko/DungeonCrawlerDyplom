extends CharacterBody2D

@export var max_health: int = 60
@export var current_health: int = 60
@export var move_speed: float = 80.0 
@export var projectile_scene: PackedScene 
@export var portal_scene: PackedScene 
@export var base_damage: int = 20 

var target_player: Player = null
var min_room_bound: Vector2 = Vector2.ZERO
var max_room_bound: Vector2 = Vector2.ZERO
var is_aggroed: bool = false 
var erratic_direction: Vector2 = Vector2.ZERO

@onready var shoot_timer = $ShootTimer
@onready var nav_agent = $NavigationAgent2D

func _ready():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0: target_player = players[0]
	
	var diff_multiplier = 1.0 + (GameManager.current_stage - 1) * 0.5
	max_health = int(round(max_health * diff_multiplier))
	current_health = max_health
	base_damage = int(round(base_damage * diff_multiplier))
	move_speed = move_speed * (1.0 + (GameManager.current_stage - 1) * 0.1)
	
	if shoot_timer:
		shoot_timer.wait_time = randf_range(1.0, 2.5)
		shoot_timer.start()
		
	# Хаотичний напрямок тепер змінюється трохи частіше
	var erratic_timer = Timer.new()
	erratic_timer.wait_time = 0.5
	erratic_timer.autostart = true
	erratic_timer.timeout.connect(func(): erratic_direction = Vector2(randf_range(-1,1), randf_range(-1,1)).normalized())
	add_child(erratic_timer)

func is_player_in_my_room() -> bool:
	if target_player == null: return false
	var p_pos = target_player.global_position
	return p_pos.x >= min_room_bound.x - 20 and p_pos.x <= max_room_bound.x + 20 \
	   and p_pos.y >= min_room_bound.y - 20 and p_pos.y <= max_room_bound.y + 20

func activate_room():
	if is_aggroed: return
	is_aggroed = true
	var enemies = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		if e.has_method("is_player_in_my_room") and e.min_room_bound == min_room_bound:
			e.is_aggroed = true

# Вектор відштовхування від інших ворогів
func get_separation_vector() -> Vector2:
	var v = Vector2.ZERO
	for neighbor in get_tree().get_nodes_in_group("enemy"):
		if neighbor != self:
			var d = global_position.distance_to(neighbor.global_position)
			if d < 80: # Дистанція комфорту між ворогами
				v -= global_position.direction_to(neighbor.global_position)
	return v.normalized()

func _physics_process(_delta):
	if target_player == null: return
	if not is_aggroed and is_player_in_my_room(): activate_room()
	if not is_aggroed: return

	# Зупинка перед пострілом
	if shoot_timer and shoot_timer.time_left > 0 and shoot_timer.time_left <= 0.5:
		velocity = Vector2.ZERO
		move_and_slide()
		return 

	nav_agent.target_position = target_player.global_position
	var dir_to_path = global_position.direction_to(nav_agent.get_next_path_position())
	var separation = get_separation_vector()
	
	# Формула хаосу: 40% йдемо до гравця, 70% хаотично блукаємо, 120% відштовхуємось від інших
	var move_dir = (dir_to_path * 0.4 + erratic_direction * 0.7 + separation * 1.2).normalized()

	velocity = move_dir * move_speed
	move_and_slide()

func _on_shoot_timer_timeout():
	if shoot_timer: shoot_timer.wait_time = randf_range(1.5, 2.5)
	if is_aggroed: shoot()

func shoot():
	if projectile_scene == null: return
	var proj = projectile_scene.instantiate()
	proj.global_position = global_position
	var angle_offset = randf_range(-0.15, 0.15)
	proj.rotation = global_position.direction_to(target_player.global_position).angle() + angle_offset
	if "character_damage" in proj:
		proj.character_damage = base_damage
	get_parent().add_child(proj)

func projectile_collision_reaction(obj):
	activate_room()
	take_damage(obj.character_damage)
	obj.character_collision_reaction()

func take_damage(amount: int):
	current_health -= amount
	modulate = Color.RED
	await get_tree().create_timer(0.1).timeout
	modulate = Color.WHITE
	if current_health <= 0: die()

func die():
	GameManager.add_xp(25)
	if GameManager.heal_on_kill and target_player != null:
		target_player.heal(10)
	remove_from_group("enemy")
	var remaining_enemies = get_tree().get_nodes_in_group("enemy").size()
	if remaining_enemies == 0:
		if portal_scene != null:
			var portal = portal_scene.instantiate()
			portal.global_position = global_position
			get_parent().call_deferred("add_child", portal)
	queue_free()
