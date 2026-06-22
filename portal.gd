extends Area2D

func _ready():
	var tween = create_tween().set_loops()
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.6).set_trans(Tween.TRANS_SINE)

func _on_body_entered(body):
	if body is Player:
		print("Гравець торкнувся порталу! Запускаємо перехід...")
		
		set_deferred("monitoring", false)
		
		GameManager.go_to_next_stage(body.current_health)
