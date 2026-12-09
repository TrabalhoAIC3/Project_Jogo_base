extends Node

func _ready() -> void:
	SaveManager.username = "layer3test"
	var fake_player = {"Level": 4, "Gold": 250, "XP": 33}
	await SaveManager.save_game(fake_player)
	print("save done")
