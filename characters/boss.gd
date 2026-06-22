extends CharacterBody2D

enum State { IDLE, RING, MACHINE_GUN, PRECISION, REST }

@export_group("Stats")
@export var max_health: int = 3000
@export var current_health: int = 3000
@export var base_damage: int = 25

@export_group("Scenes")
@export var boss_attack1: PackedScene
@export var boss_attack2: PackedScene
@export var boss_attack3: PackedScene 
@export var sniper_scene: PackedScene 

var target_player: Player = null
var current_state = State.IDLE
var phase_two = false
var attack_counter = 0

var min_room_bound = Vector2.ZERO
var max_room_bound = Vector2.ZERO

@onready var attack_timer = $AttackTimer

func _ready():
	add_to_group("enemy")
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0: target_player = players[0]
	
	var diff_multiplier = 1.0 + (GameManager.current_stage - 1) * 0.2
	max_health = int(round(max_health * diff_multiplier))
	current_health = max_health
	base_damage = int(round(base_damage * diff_multiplier))

	attack_timer.timeout.connect(_on_attack_timer_timeout)
	start_cycle()

	
func projectile_collision_reaction(obj):
	take_damage(obj.character_damage)
	obj.character_collision_reaction()
	
func take_damage(amount: int):
	current_health -= amount
	modulate = Color.RED
	get_tree().create_timer(0.1).timeout.connect(func(): modulate = Color.WHITE)
	
	# ПЕРЕХІД У ДРУГУ ФАЗУ
	if current_health <= max_health / 2 and not phase_two:
		trigger_phase_two()
	
	if current_health <= 0:
		die()

func trigger_phase_two():
	phase_two = true
	
	# Спавним 4 снайперів навколо боса
	if sniper_scene != null:
		for i in range(4):
			var sniper = sniper_scene.instantiate()
			# Спавнимо їх на відстані 150 пікселів у 4 різні боки (хрестом)
			var offset = Vector2(150, 0).rotated(i * PI/2) 
			sniper.global_position = global_position + offset
			
			# Передаємо їм межі арени, щоб вони не вибігали за стіни
			sniper.min_room_bound = min_room_bound
			sniper.max_room_bound = max_room_bound
			get_parent().call_deferred("add_child", sniper)

# --- ЛОГІКА ЦИКЛУ АТАК ---

func start_cycle():
	_on_attack_timer_timeout()

func _on_attack_timer_timeout():
	if current_state == State.REST:
		attack_counter = 0
		next_attack()
		return
		
	attack_counter += 1
	if attack_counter > 3: # Після серії з 3 атак Бос бере паузу
		enter_rest()
	else:
		next_attack()

func next_attack():
	# Випадковим чином вибираємо наступну атаку
	var attacks = [State.RING, State.MACHINE_GUN, State.PRECISION]
	current_state = attacks.pick_random()
	
	match current_state:
		State.RING: attack_ring()
		State.MACHINE_GUN: attack_machine_gun()
		State.PRECISION: attack_precision()

func enter_rest():
	current_state = State.REST
	# Відпочинок коротший у другій фазі
	attack_timer.start(3.0 if not phase_two else 1.5)

# --- САМІ АТАКИ (BULLET HELL) ---

func attack_ring():
	var count = 3 if phase_two else 1
	var num_projectiles = 60 
	
	for r in range(count):
		for i in range(num_projectiles):
			if boss_attack1 == null: continue
			var p = boss_attack1.instantiate()
			p.global_position = global_position
			
			# НОВЕ: TAU - це повне коло (360 градусів у радіанах). Ділимо на кількість куль.
			p.rotation = i * (TAU / num_projectiles) 
			
			if "character_damage" in p: p.character_damage = base_damage
			get_parent().add_child(p)
			
		if count > 1: await get_tree().create_timer(1.0).timeout
	attack_timer.start(2.0)

func attack_machine_gun():
	var shots = 30 if phase_two else 15 # Більше куль у 2-й фазі
	for i in range(shots):
		if target_player == null or boss_attack2 == null: break
		var p = boss_attack2.instantiate()
		p.global_position = global_position
		
		var base_angle = global_position.direction_to(target_player.global_position).angle()
		p.rotation = base_angle + randf_range(-0.4, 0.4) # Розкид куль
		
		# Кулемет б'є слабше, але часто
		if "character_damage" in p: p.character_damage = int(base_damage * 0.6) 
		
		# --- НОВЕ: Відскок для кулемета ТІЛЬКИ у другій фазі ---
		if phase_two:
			p.can_bounce = true
			p.bounces = 1 # Відскакує лише один раз
			
		get_parent().add_child(p)
		
		await get_tree().create_timer(0.1).timeout
	attack_timer.start(2.0)

func attack_precision():
	var shots = 4 if phase_two else 1 # На 2-й фазі 1+3 постріли
	for i in range(shots):
		if target_player == null or boss_attack3 == null: break
		var p = boss_attack3.instantiate()
		p.global_position = global_position
		p.rotation = global_position.direction_to(target_player.global_position).angle()
		
		# Найбільш руйнівна атака
		if "character_damage" in p: p.character_damage = int(base_damage * 1.5)
		get_parent().add_child(p)
		
		if shots > 1: await get_tree().create_timer(0.4).timeout
	attack_timer.start(2.5)

func die():
	GameManager.go_to_next_stage(target_player.current_health)
	queue_free()
