extends Node

func get_data_to_save(player_ref) -> Dictionary:

	if player_ref == null:
		push_warning("No player found.")
		return {}

	var data_dict = {
		"Level": player_ref.Level,
		"Gold": player_ref.Gold,
		"XP": player_ref.XP
		}

	return data_dict

func save_file(data: Dictionary) -> void:
	var file = FileAccess.open("user://game_data.save", FileAccess.WRITE)
	if file == null:
		push_warning("Could not open save file for writing.")
		return
	file.store_string(JSON.stringify(data))
	file.close()

func load_data() -> Dictionary:
	if not FileAccess.file_exists("user://game_data.save"):
		return {}
	var file = FileAccess.open("user://game_data.save", FileAccess.READ)
	if file == null:
		push_warning("Could not open save file for reading.")
		return {}
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if data is Dictionary:
		return data
	push_warning("Save file is invalid; starting with default player stats.")
	return {}

func save_game(player_ref: Node) -> void:
	var data = get_data_to_save(player_ref)
	save_file(data)
