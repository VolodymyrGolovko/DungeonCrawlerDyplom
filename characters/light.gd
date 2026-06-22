extends PointLight2D

func _ready():
	start_flicker()

func start_flicker():
	var tween = create_tween().set_loops()
	
	tween.tween_property(self, "energy", 1.5, 0.2).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "energy", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
