extends Area2D

@onready var sprite = %Rifle
@onready var shooting_speed = %ShootingSpeed
@onready var reload_timer = %ReloadTimer
@export var reload_bar: ProgressBar

@export var max_spread: float = 0.15 
@export var base_damage: int = 10 # Базова шкода (потрібна для відсоткового збільшення)

const BULLET = preload("res://weapons/projectile_test.tscn")

var can_shoot = true
var reloading = false

var ammo = 30
var max_ammo = 30
var shots_fired = 0 # Лічильник для картки дробовика

func _ready():
	if GameManager.hud != null:
		GameManager.hud.update_ammo(ammo, max_ammo)

func _physics_process(delta):
	if Input.is_action_pressed("attack") and can_shoot:
		shoot()
	if Input.is_action_just_pressed("reload") and not reloading:
		reload()
	
	if reloading:
		reload_bar.visible = true
		reload_bar.max_value = reload_timer.wait_time
		reload_bar.value = reload_timer.wait_time - reload_timer.time_left
	else:
		reload_bar.visible = false
		reload_bar.value = reload_bar.max_value

func shoot():
	if ammo > 0:
		can_shoot = false
		shooting_speed.start()
		
		# --- ЛОГІКА КАРТКИ: ПЕРЕГРІВ (Шквал куль) ---
		shots_fired += 1
		if GameManager.has_shotgun_10 and shots_fired % 10 == 0:
			fire_shotgun_blast()
			return # Зупиняємо звичайний постріл, патрони зберігаються
		
		var new_bullet = BULLET.instantiate()
		new_bullet.global_position = %ShootingPoint.global_position
		
		var spread = randf_range(-max_spread, max_spread) 
		new_bullet.global_rotation = %ShootingPoint.global_rotation + spread
		
		# --- ЛОГІКА КАРТОК: Збільшення шкоди та Рикошет ---
		if "character_damage" in new_bullet:
			new_bullet.character_damage = int(base_damage * GameManager.player_damage_multiplier)
			
		if GameManager.player_projectiles_bounce:
			new_bullet.can_bounce = true
			new_bullet.bounces = 2
			new_bullet.is_breakable = false
		# --------------------------------------------------
		
		get_tree().current_scene.add_child(new_bullet) 
		
		ammo -= 1
		
		if GameManager.hud != null:
			GameManager.hud.update_ammo(ammo, max_ammo)
			
		if ammo == 0:
			reload()

func fire_shotgun_blast():
	# Випускаємо 5 куль віялом
	for i in range(5):
		var p = BULLET.instantiate()
		p.global_position = %ShootingPoint.global_position
		# Розкид 5 куль з кутом від -30 до +30 градусів
		p.global_rotation = %ShootingPoint.global_rotation + deg_to_rad(-30 + i * 15)
		
		# Застосовуємо мультиплікатори та рикошет до дробовика
		if "character_damage" in p:
			p.character_damage = int((base_damage * 1.5) * GameManager.player_damage_multiplier)
			
		if GameManager.player_projectiles_bounce:
			p.can_bounce = true
			p.bounces = 2
			p.is_breakable = false
			
		get_tree().current_scene.add_child(p)

func reload():
	reloading = true
	can_shoot = false
	shooting_speed.stop()
	reload_timer.start()

func _on_shooting_speed_timeout() -> void:
	can_shoot = true

func _on_reload_timer_timeout() -> void:
	reload_timer.stop()
	ammo = max_ammo
	reloading = false
	can_shoot = true
	
	if GameManager.hud != null:
		GameManager.hud.update_ammo(ammo, max_ammo)
