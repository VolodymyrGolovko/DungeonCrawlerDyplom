extends Control

@export var minimap_size: Vector2 = Vector2(200, 200) 
@export var padding: float = 8.0 

func _ready():
	clip_contents = true 

func _process(_delta):
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player_pos = players[0].global_position
		var enemies = get_tree().get_nodes_in_group("enemy")
		
		for room in GameManager.minimap_rooms:
			if not room["cleared"]:
				var player_in_room = false
				for r in room["rects"]:
					if r.has_point(player_pos):
						player_in_room = true
						break
				
				if player_in_room:
					var has_enemies = false
					for e in enemies:
						for r in room["rects"]:
							if r.has_point(e.global_position):
								has_enemies = true
								break
						if has_enemies: break
					
					if not has_enemies:
						room["cleared"] = true
					
	queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO, minimap_size), Color(0.12, 0.12, 0.12, 0.95))
	
	var bounds = GameManager.dungeon_bounds
	if bounds.size == Vector2.ZERO: return

	var scale_x = (minimap_size.x - padding * 2) / bounds.size.x
	var scale_y = (minimap_size.y - padding * 2) / bounds.size.y
	var current_scale = min(scale_x, scale_y) 

	var offset = Vector2(padding, padding)
	if scale_x > scale_y:
		offset.x += (minimap_size.x - padding * 2 - bounds.size.x * current_scale) / 2.0
	else:
		offset.y += (minimap_size.y - padding * 2 - bounds.size.y * current_scale) / 2.0

	var to_ui = func(global_pos: Vector2) -> Vector2:
		return (global_pos - bounds.position) * current_scale + offset

	for corridor_rect in GameManager.minimap_corridors:
		var ui_pos = to_ui.call(corridor_rect.position)
		var ui_size = corridor_rect.size * current_scale
		var visual_rect = Rect2(ui_pos, ui_size)
		draw_rect(visual_rect.grow(1.0), Color(0.2, 0.2, 0.2))

	for corridor_rect in GameManager.minimap_corridors:
		var ui_pos = to_ui.call(corridor_rect.position)
		var ui_size = corridor_rect.size * current_scale
		var visual_rect = Rect2(ui_pos, ui_size)
		draw_rect(visual_rect, Color(0.28, 0.28, 0.28))

	for room in GameManager.minimap_rooms:
		var room_color: Color = Color(0.5, 0.5, 0.5) if room["cleared"] else Color(0.18, 0.18, 0.18)

		for r in room["rects"]:
			var ui_pos = to_ui.call(r.position)
			var ui_size = r.size * current_scale
			var visual_rect = Rect2(ui_pos, ui_size)
			draw_rect(visual_rect.grow(1.0), Color(0.3, 0.3, 0.3)) 

		for r in room["rects"]:
			var ui_pos = to_ui.call(r.position)
			var ui_size = r.size * current_scale
			var visual_rect = Rect2(ui_pos, ui_size)
			draw_rect(visual_rect, room_color)

	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		var player_ui_pos = to_ui.call(players[0].global_position)
		var player_marker_size = Vector2(6, 6)
		draw_rect(Rect2(player_ui_pos - player_marker_size / 2.0, player_marker_size), Color(1.0, 0.3, 0.3))

	draw_rect(Rect2(Vector2.ZERO, minimap_size), Color(0.4, 0.4, 0.4, 1.0), false, 2.0)
