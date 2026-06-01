extends CanvasLayer

# ==========================================
# ЕЛЕМЕНТИ БАЗОВОГО ІНТЕРФЕЙСУ
# ==========================================
@onready var health_bar = $MainControl/HealthBar
@onready var ammo_label = $MainControl/AmmoLabel
@onready var dash_meter = $MainControl/DashMeter
@onready var upgrades_container = $MainControl/UpgradesContainer
@onready var xp_bar = $MainControl/XPBar 

# ==========================================
# МЕНЮ ПРОКАЧКИ (LEVEL UP)
# ==========================================
@onready var level_up_overlay = $MainControl/LevelUpOverlay
@onready var card_buttons = [
	$MainControl/LevelUpOverlay/HBoxContainer/Card1,
	$MainControl/LevelUpOverlay/HBoxContainer/Card2,
	$MainControl/LevelUpOverlay/HBoxContainer/Card3
]
var current_card_options: Array = []

# ==========================================
# МЕНЮ ПАУЗИ ТА ЗАКІНЧЕННЯ ГРИ
# ==========================================
@onready var pause_overlay = $MainControl/PauseOverlay
@onready var resume_button = $MainControl/PauseOverlay/VBoxContainer/ResumeButton
@onready var quit_button = $MainControl/PauseOverlay/VBoxContainer/QuitButton

@onready var game_over_overlay = $MainControl/GameOverOverlay
@onready var game_over_title = $MainControl/GameOverOverlay/VBoxContainer/GameOverTitle
@onready var stats_label = $MainControl/GameOverOverlay/VBoxContainer/StatsLabel
@onready var restart_button = $MainControl/GameOverOverlay/VBoxContainer/RestartButton
@onready var game_over_quit_button = $MainControl/GameOverOverlay/VBoxContainer/GameOverQuitButton

func _ready():
	GameManager.hud = self
	
	# Скидаємо видимість вікон при старті
	if dash_meter: dash_meter.value = 0
	if level_up_overlay: level_up_overlay.visible = false
	if pause_overlay: pause_overlay.visible = false
	if game_over_overlay: game_over_overlay.visible = false
	
	# Підключення кнопок карток
	for i in range(card_buttons.size()):
		if card_buttons[i]:
			card_buttons[i].pressed.connect(_on_card_button_pressed.bind(i))
			
	# Підключення кнопок меню (перевіряємо, чи існують вони в дереві, щоб не було помилок)
	if resume_button: resume_button.pressed.connect(_on_resume_pressed)
	if quit_button: quit_button.pressed.connect(_on_quit_pressed)
	if restart_button: restart_button.pressed.connect(_on_restart_pressed)
	if game_over_quit_button: game_over_quit_button.pressed.connect(_on_quit_pressed)
		
	# ==========================================
	# СИНХРОНІЗАЦІЯ ДАНИХ ПРИ ПЕРЕХОДІ НА НОВИЙ РІВЕНЬ
	# ==========================================
	# Відновлюємо смужку досвіду
	update_xp(GameManager.current_xp, GameManager.xp_to_next_level, GameManager.player_level)
	
	# Відновлюємо список уже куплених карток
	for card_name in GameManager.acquired_cards_names:
		add_card_display(card_name)

# ==========================================
# БАЗОВИЙ ІНТЕРФЕЙС
# ==========================================

func update_health(current: int, max_health: int):
	if health_bar:
		health_bar.max_value = max_health
		health_bar.value = current

func update_ammo(current: int, max_ammo: int):
	if ammo_label:
		ammo_label.text = str(current) + " / " + str(max_ammo)

func update_dash(value: float, max_value: float):
	if dash_meter:
		dash_meter.max_value = max_value
		dash_meter.value = value 

# ==========================================
# ДОСВІД ТА ВІДОБРАЖЕННЯ КАРТОК
# ==========================================

func update_xp(current: int, max_xp: int, level: int):
	if xp_bar:
		xp_bar.max_value = max_xp
		xp_bar.value = current

func add_card_display(card_name: String):
	if upgrades_container == null: return
	
	var label = Label.new()
	label.text = "[" + card_name + "]"
	
	label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.0)) 
	label.add_theme_font_size_override("font_size", 14)
	
	upgrades_container.add_child(label)

# ==========================================
# ЛОГІКА ПАУЗИ
# ==========================================

func _on_pause_button_pressed():
	# Спочатку перевіряємо, чи level_up_overlay взагалі існує (не null), 
	# і тільки якщо існує — дивимося, чи він видимий. Це вбереже від вилітання!
	if level_up_overlay and level_up_overlay.visible: return 
	
	var is_paused = not get_tree().paused
	get_tree().paused = is_paused
	
	if pause_overlay:
		pause_overlay.visible = is_paused

func _on_resume_pressed():
	get_tree().paused = false
	if pause_overlay: pause_overlay.visible = false

func _on_quit_pressed():
	get_tree().paused = false # Обов'язково знімаємо паузу перед переходом
	get_tree().change_scene_to_file("res://main_menu.tscn")

# ==========================================
# МЕНЮ ПРОКАЧКИ (LEVEL UP)
# ==========================================

func show_level_up_menu():
	get_tree().paused = true
	if level_up_overlay: level_up_overlay.visible = true
	
	var pool = GameManager.available_cards.duplicate()
	pool.shuffle()
	
	current_card_options = pool.slice(0, 3) 
	
	for i in range(3):
		if i < current_card_options.size():
			card_buttons[i].visible = true
			card_buttons[i].text = current_card_options[i]["name"] + "\n\n" + current_card_options[i]["desc"]
		else:
			card_buttons[i].visible = false 

func _on_card_button_pressed(index: int):
	if index >= current_card_options.size(): return
	
	var chosen_card = current_card_options[index]
	GameManager.apply_card(chosen_card)
	
	if level_up_overlay: level_up_overlay.visible = false
	get_tree().paused = false

# ==========================================
# ЕКРАН ЗАКІНЧЕННЯ ГРИ (GAME OVER / ПЕРЕМОГА)
# ==========================================

func show_game_over(is_victory: bool = false):
	get_tree().paused = true
	if game_over_overlay: game_over_overlay.visible = true
	if pause_overlay: pause_overlay.visible = false # Приховуємо паузу, якщо вона була відкрита
	
	if is_victory:
		if game_over_title: 
			game_over_title.text = "ПЕРЕМОГА!"
			game_over_title.add_theme_color_override("font_color", Color.GOLD)
	else:
		if game_over_title: 
			game_over_title.text = "ГРУ ЗАКІНЧЕНО"
			game_over_title.add_theme_color_override("font_color", Color.RED)
		
	if stats_label:
		stats_label.text = "Кімната: " + str(GameManager.current_stage) + " | Рівень: " + str(GameManager.player_level)

func _on_restart_pressed():
	get_tree().paused = false
	if game_over_overlay: game_over_overlay.visible = false
	GameManager.reset_game()
