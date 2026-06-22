extends Node2D

@export var player: CharacterBody2D
@export var enemy1_scene: PackedScene
@export var enemy2_scene: PackedScene
@export var boss_scene: PackedScene
@export var max_enemies_per_room: int = 6 

@export var map_width: int = 200
@export var map_height: int = 200
@export var play_area_size: int = 140 
@export var max_rooms: int = 10
@export var min_room_size: int = 10
@export var max_room_size: int = 20
@export var corridor_radius: int = 1 

@onready var bg_layer = $TileMapLayer      
@onready var front_layer = $FrontLayer     

const SRC = 0 

const VOID = Vector2i(0, 0) 
const POT = Vector2i(0, 1) 
const INNER_TR = Vector2i(0, 3) 
const INNER_BR = Vector2i(0, 2) 
const FLOOR = Vector2i(1, 0) 
const GRATE = Vector2i(1, 1) 
const INNER_TL = Vector2i(1, 3) 
const INNER_BL = Vector2i(1, 2) 
const INNER_TL_WALL = Vector2i(7, 3) 
const INNER_TR_WALL = Vector2i(6, 3) 
const COL_TOP = Vector2i(2, 0) 
const COL_BASE = Vector2i(2, 1) 
const CORNER_TL_EDGE = Vector2i(3, 0) 
const CORNER_TL = Vector2i(3, 1) 
const WALL_LEFT = Vector2i(3, 2) 
const CORNER_BL = Vector2i(3, 3) 
const WALL_TOP_EDGE = Vector2i(4, 0) 
const WALL_TOP = Vector2i(4, 1) 
const WALL_BOT = Vector2i(4, 3) 
const CORNER_TR_EDGE = Vector2i(5, 0) 
const CORNER_TR = Vector2i(5, 1) 
const WALL_RIGHT = Vector2i(5, 2) 
const CORNER_BR = Vector2i(5, 3) 
const WALL_CUTOUT = Vector2i(7, 0) 
const WALL_WINDOW = Vector2i(6, 0) 

var rooms: Array[Dictionary] = []

func _ready():
	generate_level()

func generate_level():
	bg_layer.clear()
	if front_layer: front_layer.clear()
	rooms.clear()
	
	GameManager.minimap_rooms.clear()
	GameManager.minimap_corridors.clear()
	
	for x in range(map_width):
		for y in range(map_height):
			bg_layer.set_cell(Vector2i(x, y), SRC, VOID)
			
	var min_gen_x = (map_width - play_area_size) / 2
	var max_gen_x = min_gen_x + play_area_size
	var min_gen_y = (map_height - play_area_size) / 2
	var max_gen_y = min_gen_y + play_area_size
	
	var grid_step = 24 
	
	if GameManager.current_stage == GameManager.max_stages:
		var arena_w = 34 
		var arena_h = 34 
		var cx = map_width / 2
		var cy = map_height / 2
		var arena_rect = Rect2i(cx - arena_w/2, cy - arena_h/2, arena_w, arena_h)
		
		var lobby_w = 7
		var lobby_h = 7
		var lobby_cy = cy + arena_h/2 + 6 
		var lobby_rect = Rect2i(cx - lobby_w/2, lobby_cy - lobby_h/2, lobby_w, lobby_h)
		
		var corridor_rect = Rect2i(cx - 1, cy + arena_h/2, 3, 6)
		
		var arena_data = {
			"rects": [arena_rect, lobby_rect, corridor_rect],
			"center": Vector2i(cx, cy)
		}
		carve_room(arena_data)
		rooms.append(arena_data)
		
		var lobby_center = Vector2i(cx, lobby_cy)
		rooms[0]["player_spawn"] = lobby_center
		
	else:
		var allowed_sizes: Array[int] = []
		for s in range(min_room_size, max_room_size + 5):
			if (s - 5) % 4 == 0:
				allowed_sizes.append(s)
		if allowed_sizes.is_empty(): allowed_sizes = [13, 17]
		
		var attempts = 0
		while rooms.size() < max_rooms and attempts < 200:
			attempts += 1
			
			var rw = allowed_sizes.pick_random()
			var rh = allowed_sizes.pick_random()
			
			var cx = int(round(randi_range(min_gen_x + 10, max_gen_x - 10) / float(grid_step)) * grid_step)
			var cy = int(round(randi_range(min_gen_y + 10, max_gen_y - 10) / float(grid_step)) * grid_step)
			
			var base_rect = Rect2i(cx - rw / 2, cy - rh / 2, rw, rh)
			var current_rects: Array[Rect2i] = [base_rect]
			
			if randf() < 0.5:
				var rw2 = allowed_sizes.pick_random()
				var rh2 = allowed_sizes.pick_random()
				var dir = randi() % 4
				var cx2 = cx
				var cy2 = cy
				
				if dir == 0:   
					cy2 -= grid_step
					current_rects.append(Rect2i(cx - 3, cy2, 6, grid_step)) 
				elif dir == 1: 
					cy2 += grid_step
					current_rects.append(Rect2i(cx - 3, cy, 6, grid_step))
				elif dir == 2: 
					cx2 -= grid_step
					current_rects.append(Rect2i(cx2, cy - 3, grid_step, 6))
				elif dir == 3: 
					cx2 += grid_step
					current_rects.append(Rect2i(cx, cy - 3, grid_step, 6))
					
				var ext_rect = Rect2i(cx2 - rw2/2, cy2 - rh2/2, rw2, rh2)
				
				if ext_rect.position.x > min_gen_x and ext_rect.position.y > min_gen_y and ext_rect.end.x < max_gen_x and ext_rect.end.y < max_gen_y:
					current_rects.append(ext_rect)
			
			var is_overlapping = false
			for other in rooms:
				for r1 in current_rects:
					for r2 in other.rects:
						if r1.grow(6).intersects(r2): 
							is_overlapping = true
							break
					if is_overlapping: break
				if is_overlapping: break
					
			if not is_overlapping:
				var new_room_data = {
					"rects": current_rects,
					"center": Vector2i(cx, cy)
				}
				carve_room(new_room_data)
				rooms.append(new_room_data)
				
		for i in range(1, rooms.size()):
			var current_center = rooms[i].center
			var closest_idx = 0
			var min_dist = INF
			
			for j in range(i):
				var dist = current_center.distance_to(rooms[j].center)
				if dist < min_dist:
					min_dist = dist
					closest_idx = j
					
			carve_corridor(current_center, rooms[closest_idx].center)
			
			if randf() < 0.25 and i >= 2:
				var rand_idx = randi() % i
				if rand_idx != closest_idx:
					carve_corridor(current_center, rooms[rand_idx].center)
	
	generate_room_obstacles()
	build_walls_and_corners()
	decorate_map()
	
	if rooms.size() > 0:
		if player != null:
			var spawn_tile = rooms[0].center
			if rooms[0].has("player_spawn"):
				spawn_tile = rooms[0]["player_spawn"]
			
			bg_layer.set_cell(spawn_tile, SRC, FLOOR)
			if front_layer: 
				front_layer.erase_cell(spawn_tile + Vector2i(0, -1)) 
			var real_pos = bg_layer.to_global(bg_layer.map_to_local(spawn_tile))
			player.call_deferred("set_global_position", real_pos)
		
		var tile_size = bg_layer.tile_set.tile_size if bg_layer.tile_set != null else Vector2i(24, 24)
		
		var master_rect: Rect2 = Rect2()
		var is_first_rect = true

		for c_rect in GameManager.minimap_corridors:
			if is_first_rect:
				master_rect = c_rect
				is_first_rect = false
			else:
				master_rect = master_rect.merge(c_rect)

		for room_data in rooms:
			var global_rects = []
			for rect in room_data.rects:
				var center_top_left = bg_layer.to_global(bg_layer.map_to_local(rect.position))
				var top_left = center_top_left - Vector2(tile_size) / 2.0
				var real_size = Vector2(rect.size) * Vector2(tile_size)
				
				var r2 = Rect2(top_left, real_size)
				global_rects.append(r2) 
				
				if is_first_rect:
					master_rect = r2
					is_first_rect = false
				else:
					master_rect = master_rect.merge(r2)
			
			GameManager.register_dungeon_room(global_rects)
			
		GameManager.dungeon_bounds = master_rect.grow(tile_size.x * 2.0)
		
		if GameManager.minimap_rooms.size() > 0:
			GameManager.minimap_rooms[0]["cleared"] = true
		
		if GameManager.current_stage == GameManager.max_stages:
			spawn_boss()
		else:
			spawn_enemies()

func spawn_boss():
	if boss_scene == null: return
	var boss_instance = boss_scene.instantiate()
	var center_tile = rooms[0].center
	boss_instance.global_position = bg_layer.to_global(bg_layer.map_to_local(center_tile))
	
	boss_instance.min_room_bound = bg_layer.map_to_local(Vector2i(rooms[0].rects[0].position.x + 2, rooms[0].rects[0].position.y + 2))
	boss_instance.max_room_bound = bg_layer.map_to_local(Vector2i(rooms[0].rects[0].end.x - 2, rooms[0].rects[0].end.y - 2))
	
	add_child(boss_instance)

func spawn_enemies(): 
	for i in range(1, rooms.size()):
		var room = rooms[i]
		
		var stage_bonus = GameManager.current_stage - 1
		var num_enemies = randi_range(1 + stage_bonus, max_enemies_per_room + stage_bonus)
			
		var valid_spots: Array[Dictionary] = []
		
		for rect in room.rects:
			var top_left_bound = bg_layer.map_to_local(Vector2i(rect.position.x + 2, rect.position.y + 2))
			var bottom_right_bound = bg_layer.map_to_local(Vector2i(rect.end.x - 2, rect.end.y - 2))
			
			for x in range(rect.position.x + 2, rect.end.x - 2):
				for y in range(rect.position.y + 2, rect.end.y - 2):
					var pos = Vector2i(x, y)
					if bg_layer.get_cell_atlas_coords(pos) == FLOOR:
						valid_spots.append({
							"grid_pos": pos, 
							"min_b": top_left_bound, 
							"max_b": bottom_right_bound
						})
						
		if valid_spots.size() > 0:
			valid_spots.shuffle()
			
			var spawn_count = min(num_enemies, valid_spots.size())
			for e in range(spawn_count):
				var spot_data = valid_spots[e]
				
				var enemy_instance
				if randf() < 0.7 or enemy2_scene == null:
					enemy_instance = enemy1_scene.instantiate()
				else:
					enemy_instance = enemy2_scene.instantiate()
				
				enemy_instance.global_position = bg_layer.map_to_local(spot_data.grid_pos)
				enemy_instance.min_room_bound = spot_data.min_b
				enemy_instance.max_room_bound = spot_data.max_b
				
				add_child(enemy_instance)

func carve_room(room_data: Dictionary):
	for rect in room_data.rects:
		for x in range(rect.position.x, rect.end.x):
			for y in range(rect.position.y, rect.end.y):
				bg_layer.set_cell(Vector2i(x, y), SRC, FLOOR)

func carve_corridor(start: Vector2i, end: Vector2i):
	var x = start.x
	var y = start.y
	
	if randf() > 0.5:
		while x != end.x:
			carve_thick_point(Vector2i(x, y))
			x += sign(end.x - x) 
		while y != end.y:
			carve_thick_point(Vector2i(x, y))
			y += sign(end.y - y)
			
		_register_corridor_for_minimap(start, Vector2i(end.x, start.y))
		_register_corridor_for_minimap(Vector2i(end.x, start.y), end)
	else:
		while y != end.y:
			carve_thick_point(Vector2i(x, y))
			y += sign(end.y - y)
		while x != end.x:
			carve_thick_point(Vector2i(x, y))
			x += sign(end.x - x) 
			
		_register_corridor_for_minimap(start, Vector2i(start.x, end.y))
		_register_corridor_for_minimap(Vector2i(start.x, end.y), end)
			
	carve_thick_point(end)

func _register_corridor_for_minimap(p1: Vector2i, p2: Vector2i):
	var min_x = min(p1.x, p2.x) - corridor_radius
	var min_y = min(p1.y, p2.y) - corridor_radius
	var w = abs(p1.x - p2.x) + corridor_radius * 2 + 1
	var h = abs(p1.y - p2.y) + corridor_radius * 2 + 1
	var rect = Rect2i(min_x, min_y, w, h)

	var tile_size = bg_layer.tile_set.tile_size if bg_layer.tile_set != null else Vector2i(24, 24)
	var center_top_left = bg_layer.to_global(bg_layer.map_to_local(rect.position))
	var top_left = center_top_left - Vector2(tile_size) / 2.0
	var real_size = Vector2(rect.size) * Vector2(tile_size)

	GameManager.minimap_corridors.append(Rect2(top_left, real_size))

func carve_thick_point(point: Vector2i):
	for dx in range(-corridor_radius, corridor_radius + 1):
		for dy in range(-corridor_radius, corridor_radius + 1):
			bg_layer.set_cell(point + Vector2i(dx, dy), SRC, FLOOR)

func build_walls_and_corners():
	for x in range(1, map_width - 1):
		for y in range(1, map_height - 1):
			var pos = Vector2i(x, y)
			if bg_layer.get_cell_atlas_coords(pos) != VOID: continue
			
			var f_n = bg_layer.get_cell_atlas_coords(pos + Vector2i(0, -1)) == FLOOR
			var f_s = bg_layer.get_cell_atlas_coords(pos + Vector2i(0, 1)) == FLOOR
			var f_e = bg_layer.get_cell_atlas_coords(pos + Vector2i(1, 0)) == FLOOR
			var f_w = bg_layer.get_cell_atlas_coords(pos + Vector2i(-1, 0)) == FLOOR
			
			var f_nw = bg_layer.get_cell_atlas_coords(pos + Vector2i(-1, -1)) == FLOOR
			var f_ne = bg_layer.get_cell_atlas_coords(pos + Vector2i(1, -1)) == FLOOR
			var f_sw = bg_layer.get_cell_atlas_coords(pos + Vector2i(-1, 1)) == FLOOR
			var f_se = bg_layer.get_cell_atlas_coords(pos + Vector2i(1, 1)) == FLOOR
			
			if f_s and f_e: 
				bg_layer.set_cell(pos, SRC, INNER_TL_WALL)
				bg_layer.set_cell(pos + Vector2i(0, -1), SRC, INNER_TL)
				if front_layer: front_layer.erase_cell(pos + Vector2i(0, -1)) 
				
			elif f_s and f_w: 
				bg_layer.set_cell(pos, SRC, INNER_TR_WALL)
				bg_layer.set_cell(pos + Vector2i(0, -1), SRC, INNER_TR)
				if front_layer: front_layer.erase_cell(pos + Vector2i(0, -1))
				
			elif f_n and f_e: 
				bg_layer.set_cell(pos, SRC, INNER_BL)
			elif f_n and f_w: 
				bg_layer.set_cell(pos, SRC, INNER_BR)
			
			elif f_s:
				var rand = randf()
				if rand < 0.05: bg_layer.set_cell(pos, SRC, WALL_WINDOW)
				elif rand < 0.1: bg_layer.set_cell(pos, SRC, WALL_CUTOUT)
				else: bg_layer.set_cell(pos, SRC, WALL_TOP)
				
				if front_layer: front_layer.set_cell(pos + Vector2i(0, -1), SRC, WALL_TOP_EDGE)
				
			elif f_n: bg_layer.set_cell(pos, SRC, WALL_BOT)
			
			elif f_w: bg_layer.set_cell(pos, SRC, WALL_RIGHT)
			elif f_e: bg_layer.set_cell(pos, SRC, WALL_LEFT)
			
			elif f_se:
				bg_layer.set_cell(pos, SRC, CORNER_TL)
				if front_layer: front_layer.set_cell(pos + Vector2i(0, -1), SRC, CORNER_TL_EDGE)
			elif f_sw:
				bg_layer.set_cell(pos, SRC, CORNER_TR)
				if front_layer: front_layer.set_cell(pos + Vector2i(0, -1), SRC, CORNER_TR_EDGE)
			elif f_ne: bg_layer.set_cell(pos, SRC, CORNER_BL)
			elif f_nw: bg_layer.set_cell(pos, SRC, CORNER_BR)

func decorate_map():
	if GameManager.current_stage != GameManager.max_stages:
		for room in rooms:
			if randf() > 0.5:
				continue
				
			for rect in room.rects:
				if rect.size.x >= 13 and rect.size.y >= 13:
					for cx in range(rect.position.x + 2, rect.end.x - 1, 4):
						for cy in range(rect.position.y + 2, rect.end.y - 1, 4):
							var pos = Vector2i(cx, cy)
							if bg_layer.get_cell_atlas_coords(pos) == FLOOR:
								bg_layer.set_cell(pos, SRC, COL_BASE) 
								if front_layer: front_layer.set_cell(pos + Vector2i(0, -1), SRC, COL_TOP) 
	
	for x in range(map_width):
		for y in range(map_height):
			var pos = Vector2i(x, y)
			if bg_layer.get_cell_atlas_coords(pos) == FLOOR:
				var is_not_near_wall = (
					bg_layer.get_cell_atlas_coords(pos + Vector2i(0, -1)) == FLOOR and
					bg_layer.get_cell_atlas_coords(pos + Vector2i(0, 1)) == FLOOR and
					bg_layer.get_cell_atlas_coords(pos + Vector2i(1, 0)) == FLOOR and
					bg_layer.get_cell_atlas_coords(pos + Vector2i(-1, 0)) == FLOOR
				)
				if is_not_near_wall:
					if randf() < 0.005: 
						bg_layer.set_cell(pos, SRC, GRATE)

func generate_room_obstacles():
	if GameManager.current_stage == GameManager.max_stages: return
	
	for i in range(1, rooms.size()): 
		if randf() > 0.4: continue
		
		var room = rooms[i]
		var core_rect = room.rects[0]
		
		if core_rect.size.x < 13 or core_rect.size.y < 13: continue
		
		var cx = room.center.x
		var cy = room.center.y
		var type = randi() % 3
		
		if type == 0:
			var w = randi_range(3, 5)
			var h = randi_range(3, 5)
			carve_obstacle(cx - w/2, cy - h/2, w, h)
		elif type == 1:
			carve_obstacle(cx - 1, cy - 3, 3, 7)
			carve_obstacle(cx - 3, cy - 1, 7, 3)
		elif type == 2:
			carve_obstacle(cx - 4, cy - 2, 3, 5)
			carve_obstacle(cx + 2, cy - 2, 3, 5)

func carve_obstacle(sx: int, sy: int, w: int, h: int):
	for x in range(sx, sx + w):
		for y in range(sy, sy + h):
			bg_layer.set_cell(Vector2i(x, y), SRC, VOID)
