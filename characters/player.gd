extends CharacterBody2D
class_name Player

@export var max_health = 500      
@export var current_health = 500  
@export var move_speed = 150
@export var dash_speed = 300
@export var dash_duration = 0.3
@export var push_force: float = 2

@onready var body_pivot := $BodyPivot
@onready var cursor_target := $CursorTarget
@onready var camera := $Camera2D
@onready var dash_timer := $DashTimer

const MAX_CURSOR_DISTANCE = 600
const CAMERA_SHIFT_RATIO = 0.5
const BULLET = preload("res://weapons/projectile_test.tscn") # Потрібно для атаки під час дешу

var is_dashing = false
var dash_time_left = 0.0
var dash_direction = Vector2.ZERO
var can_dash = true

func _ready():
	dash_timer.one_shot = true
	dash_timer.timeout.connect(_on_dash_timer_timeout)
	
	current_health = GameManager.player_current_health
	
	if GameManager.hud != null:
		GameManager.hud.update_health(current_health, max_health)

func _physics_process(delta):
	if is_dashing:
		dash_time_left -= delta
		if dash_time_left <= 0:
			is_dashing = false
			
			# --- ЛОГІКА КАРТКИ: ФАНТОМНИЙ КЛИНОК (Удар після дешу) ---
			if GameManager.has_dash_strike:
				fire_dash_strike()
				
		else:
			velocity = dash_direction * dash_speed
			move_and_slide()
			return
	
	var direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()

	if Input.is_action_just_pressed("dash") and direction != Vector2.ZERO and can_dash:
		dash(direction)

	if not can_dash:
		if GameManager.hud != null:
			var progress = dash_timer.wait_time - dash_timer.time_left
			GameManager.hud.update_dash(progress, dash_timer.wait_time)
	else:
		if GameManager.hud != null:
			GameManager.hud.update_dash(dash_timer.wait_time, dash_timer.wait_time)

func dash(direction: Vector2):
	is_dashing = true
	dash_time_left = dash_duration
	dash_direction = direction.normalized()
	can_dash = false
	dash_timer.start()

func _on_dash_timer_timeout():
	can_dash = true

func take_damage(amount: int):
	current_health -= amount
	
	if GameManager.hud != null:
		GameManager.hud.update_health(current_health, max_health)
		
	if current_health <= 0:
		die()

func _process(delta):
	var world_mouse_position = get_global_mouse_position()
	body_pivot.look_at(world_mouse_position)
	var desired_position = global_position * 0.33 + world_mouse_position * 0.66
	
	if global_position.distance_to(desired_position) > MAX_CURSOR_DISTANCE:
		desired_position = global_position + (desired_position - global_position).normalized() * MAX_CURSOR_DISTANCE
	
	cursor_target.global_position = desired_position
	var camera_offset = (cursor_target.global_position - global_position) * CAMERA_SHIFT_RATIO
	camera.position = camera_offset
	
func projectile_collision_reaction(obj: BaseProjectile): 
	if is_dashing:
		return 
		
	take_damage(obj.character_damage)
	obj.character_collision_reaction()

func die():
	if GameManager.hud != null and GameManager.hud.has_method("show_game_over"):
		GameManager.hud.show_game_over(false)
	
	queue_free()

# ==========================================
# ФУНКЦІЇ ДЛЯ КАРТОК ПРОКАЧКИ
# ==========================================

func heal(amount: int):
	current_health += amount
	if current_health > max_health:
		current_health = max_health
		
	GameManager.player_current_health = current_health
	if GameManager.hud != null:
		GameManager.hud.update_health(current_health, max_health)

func fire_dash_strike():
	var enemies = get_tree().get_nodes_in_group("enemy")
	if enemies.is_empty(): return
	
	# Шукаємо найближчого ворога
	var nearest = null
	var min_dist = INF
	for e in enemies:
		var d = global_position.distance_to(e.global_position)
		if d < min_dist:
			min_dist = d
			nearest = e
			
	if nearest != null:
		var proj = BULLET.instantiate()
		proj.global_position = global_position
		proj.rotation = global_position.direction_to(nearest.global_position).angle()
		if "character_damage" in proj:
			# Масивна шкода для атаки після дешу
			proj.character_damage = int(80 * GameManager.player_damage_multiplier) 
		get_tree().current_scene.add_child(proj)
