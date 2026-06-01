extends Area2D

func _ready():
	# Створюємо просту анімацію пульсації (збільшення і зменшення)
	var tween = create_tween().set_loops()
	tween.tween_property(self, "scale", Vector2(1.1, 1.1), 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2(0.9, 0.9), 0.6).set_trans(Tween.TRANS_SINE)

# Ця функція викликається, коли хтось торкається порталу
func _on_body_entered(body):
	# Перевіряємо, чи той, хто торкнувся - це саме Гравець
	# Оскільки в скрипті гравця ти написав "class_name Player", ми можемо перевіряти так:
	if body is Player:
		print("Гравець торкнувся порталу! Запускаємо перехід...")
		
		# Вимикаємо колізію, щоб сигнал не спрацював двічі, поки йде завантаження
		set_deferred("monitoring", false)
		
		# Передаємо ХП гравця в наш глобальний менеджер для переходу на наступний рівень
		GameManager.go_to_next_stage(body.current_health)
