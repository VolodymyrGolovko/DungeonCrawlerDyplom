extends Node

var hud = null
var current_stage: int = 1
var max_stages: int = 3

var player_current_health: int = 500
var player_max_health: int = 500

var player_level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 100 

var player_damage_multiplier: float = 1.0
var player_projectiles_bounce: bool = false
var has_dash_strike: bool = false
var has_shotgun_10: bool = false
var heal_on_kill: bool = false

var player_spread_multiplier: float = 1.0     
var player_fire_rate_multiplier: float = 1.0   
var player_bonus_max_ammo: int = 0             
var has_post_dash_speed: bool = false          

var snowball_damage_bonus: float = 0.0    
var has_snowball: bool = false
var has_static_discharge: bool = false
var has_last_stand: bool = false
var has_ricochet_fury: bool = false

var minimap_rooms: Array = []
var minimap_corridors: Array = []
var dungeon_bounds: Rect2 = Rect2() 

const BASE_CARDS: Array = [
	{"id": "hp_boost", "name": "Живучість", "desc": "+100 Макс ХП\nВідновлює 100 ХП"},
	{"id": "dmg_boost", "name": "Тяжкі кулі", "desc": "+50% до шкоди зброї"},
	{"id": "bounce", "name": "Рикошет", "desc": "Кулі відскакують від стін"},
	{"id": "dash_strike", "name": "Фантомний клинок", "desc": "В кінці дешу вилітає\nснаряд у найближчого ворога"},
	{"id": "shotgun_10", "name": "Перегрів", "desc": "Кожен 10-й постріл\nвипускає шквал куль"},
	{"id": "vampire", "name": "Вампіризм", "desc": "Відновлює 10 ХП\nза кожне вбивство"},
	{"id": "accuracy_up", "name": "Лазерний цілевказівник", "desc": "Зменшує розкид кулі\nна 60%"},
	{"id": "trigger_happy", "name": "Легка збірка", "desc": "+30% до швидкості атаки\nта +10 набоїв"},
	{"id": "adrenaline_dash", "name": "Адреналіновий слід", "desc": "Різке прискорення\nна 0.3 сек після дешу"},
	{"id": "snowball", "name": "Спрага крові", "desc": "+1% до шкоди за\nкожного вбитого ворога"},
	{"id": "static", "name": "Статичний розряд", "desc": "Ваші кулі наелектризовані\nта пробивають 2 ворогів наскрізь"},
	{"id": "last_stand", "name": "Останній шанс", "desc": "При ХП < 25%, атака і\nдеш стають вдвічі швидшими!"},
	{"id": "ricochet_fury", "name": "Рикошетна лють", "desc": "Кожен відскок кулі\nзбільшує її шкоду на 20%"}
]

var available_cards: Array = []
var acquired_cards_names: Array = []

func _ready():
	_reset_meta_progression()

func register_enemy_kill():
	if heal_on_kill:
		var players = get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0].has_method("heal"):
			players[0].heal(10)
			
	if has_snowball:
		snowball_damage_bonus += 0.01

func go_to_next_stage(saved_health: int):
	player_current_health = saved_health 
	
	if current_stage < max_stages:
		current_stage += 1
		print("ПЕРЕХІД НА СТЕЙДЖ: ", current_stage)
		get_tree().reload_current_scene()
	else:
		print("ГРУ ПРОЙДЕНО! ВИКЛИКАЮ ЕКРАН ПЕРЕМОГИ...")
		if hud != null and hud.has_method("show_game_over"):
			hud.show_game_over(true)

func reset_game():
	current_stage = 1
	player_current_health = player_max_health
	
	_reset_meta_progression()
	get_tree().reload_current_scene()

func add_xp(amount: int):
	current_xp += amount
	if current_xp >= xp_to_next_level:
		level_up()
	else:
		if hud != null and hud.has_method("update_xp"):
			hud.update_xp(current_xp, xp_to_next_level, player_level)

func level_up():
	current_xp -= xp_to_next_level 
	player_level += 1
	xp_to_next_level = int(xp_to_next_level * 1.5) 
	
	if hud != null and hud.has_method("update_xp"):
		hud.update_xp(current_xp, xp_to_next_level, player_level)
		
	if hud != null and hud.has_method("show_level_up_menu"):
		hud.show_level_up_menu()

func apply_card(card: Dictionary):
	available_cards.erase(card) 
	acquired_cards_names.append(card["name"])
	if hud != null and hud.has_method("add_card_display"):
		hud.add_card_display(card["name"])
	
	match card["id"]:
		"hp_boost":
			var players = get_tree().get_nodes_in_group("player")
			if players.size() > 0:
				players[0].max_health += 100
				if players[0].has_method("heal"):
					players[0].heal(100)
		"dmg_boost":
			player_damage_multiplier += 0.50
		"bounce":
			player_projectiles_bounce = true
		"dash_strike":
			has_dash_strike = true
		"shotgun_10":
			has_shotgun_10 = true
		"vampire":
			heal_on_kill = true
		"accuracy_up":
			player_spread_multiplier = 0.4
		"trigger_happy":
			player_fire_rate_multiplier = 0.7
			player_bonus_max_ammo += 10
			var weapons = get_tree().get_nodes_in_group("weapon") 
			for w in weapons:
				if w.has_method("update_weapon_stats"): w.update_weapon_stats()
		"adrenaline_dash":
			has_post_dash_speed = true
		"snowball":
			has_snowball = true
		"static":
			has_static_discharge = true
		"last_stand":
			has_last_stand = true
		"ricochet_fury":
			has_ricochet_fury = true

func _reset_meta_progression():
	player_level = 1
	current_xp = 0
	xp_to_next_level = 100
	
	player_damage_multiplier = 1.0
	player_projectiles_bounce = false
	has_dash_strike = false
	has_shotgun_10 = false
	heal_on_kill = false
	player_spread_multiplier = 1.0
	player_fire_rate_multiplier = 1.0
	player_bonus_max_ammo = 0
	has_post_dash_speed = false
	
	snowball_damage_bonus = 0.0
	has_snowball = false
	has_static_discharge = false
	has_last_stand = false
	has_ricochet_fury = false

	acquired_cards_names.clear()
	available_cards = BASE_CARDS.duplicate(true)
	
	minimap_rooms.clear()
	minimap_corridors.clear()
	dungeon_bounds = Rect2()

func register_dungeon_room(room_global_rects: Array):
	minimap_rooms.append({
		"rects": room_global_rects,
		"cleared": false
	})
