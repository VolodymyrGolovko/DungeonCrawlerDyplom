extends Area2D

@onready var sprite = %Rifle
@onready var shooting_speed = %ShootingSpeed
@onready var reload_timer = %ReloadTimer
@export var reload_bar: ProgressBar

@export var max_spread: float = 0.15 
@export var base_damage: int = 10 

const BULLET = preload("res://weapons/projectile_test.tscn")

var can_shoot = true
var reloading = false
var shots_fired = 0 

var ammo = 30
var base_max_ammo = 30
var max_ammo = 30
var base_fire_rate: float = 0.5 

func _ready():
	add_to_group("weapon") 
	base_fire_rate = shooting_speed.wait_time
	update_weapon_stats()
	
	if GameManager.hud != null:
		GameManager.hud.update_ammo(ammo, max_ammo)

func update_weapon_stats():
	max_ammo = base_max_ammo + GameManager.player_bonus_max_ammo
	if ammo > max_ammo: ammo = max_ammo
	if GameManager.hud != null: GameManager.hud.update_ammo(ammo, max_ammo)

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
		
		var current_fire_rate = base_fire_rate * GameManager.player_fire_rate_multiplier
		var p_health = GameManager.player_current_health
		var p_max = GameManager.player_max_health
		if GameManager.has_last_stand and p_health <= p_max * 0.25:
			current_fire_rate *= 0.5 
			
		shooting_speed.wait_time = current_fire_rate
		shooting_speed.start()
		
		shots_fired += 1
		if GameManager.has_shotgun_10 and shots_fired % 10 == 0:
			fire_shotgun_blast()
			return 
		
		var new_bullet = BULLET.instantiate()
		new_bullet.global_position = %ShootingPoint.global_position
		
		var actual_spread = max_spread * GameManager.player_spread_multiplier
		var spread = randf_range(-actual_spread, actual_spread) 
		new_bullet.global_rotation = %ShootingPoint.global_rotation + spread
		
		var total_multiplier = GameManager.player_damage_multiplier + GameManager.snowball_damage_bonus
		
		if "character_damage" in new_bullet:
			new_bullet.character_damage = int(base_damage * total_multiplier)
			
		if GameManager.player_projectiles_bounce:
			new_bullet.can_bounce = true
			new_bullet.is_breakable = false
			
		if GameManager.has_static_discharge:
			new_bullet.can_pierce = true
		
		get_tree().current_scene.add_child(new_bullet) 
		ammo -= 1
		if GameManager.hud != null: GameManager.hud.update_ammo(ammo, max_ammo)
		if ammo == 0: reload()

func fire_shotgun_blast():
	var total_multiplier = GameManager.player_damage_multiplier + GameManager.snowball_damage_bonus
	for i in range(5):
		var p = BULLET.instantiate()
		p.global_position = %ShootingPoint.global_position
		p.global_rotation = %ShootingPoint.global_rotation + deg_to_rad(-30 + i * 15)
		
		if "character_damage" in p:
			p.character_damage = int((base_damage * 1.5) * total_multiplier)
			
		if GameManager.player_projectiles_bounce:
			p.can_bounce = true
			p.is_breakable = false
			
		if GameManager.has_static_discharge:
			p.can_pierce = true
			
		get_tree().current_scene.add_child(p)

func reload():
	reloading = true
	can_shoot = false
	shooting_speed.stop()
	reload_timer.start()

func _on_shooting_speed_timeout() -> void: can_shoot = true

func _on_reload_timer_timeout() -> void:
	reload_timer.stop()
	ammo = max_ammo
	reloading = false
	can_shoot = true
	if GameManager.hud != null: GameManager.hud.update_ammo(ammo, max_ammo)
