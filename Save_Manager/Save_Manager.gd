extends Node

var username := ""

func _path() -> String:
	return "user://%s.save" % username

func get_data_to_save(player_ref) -> Dictionary:
	if player_ref == null:
		push_warning("No player found.")
		return {}

	return {
		"Level": player_ref.Level,
		"Gold": player_ref.Gold,
		"XP": player_ref.XP
	}

func save_file(data: Dictionary) -> void:
	var file = FileAccess.open(_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func load_data() -> Dictionary:
	if not FileAccess.file_exists(_path()):
		return {}
	var file = FileAccess.open(_path(), FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}


func pull_from_server() -> void:
	var remote = await Cloud.load_player(username)
	if remote.is_empty():
		push_warning("Nothing on the server (new player or connection problem).")
		return
	save_file(remote)


func save_game(player_ref) -> void:
	var data = get_data_to_save(player_ref)
	if data.is_empty():
		return
	save_file(data)
	var ok = await Cloud.save_player(username, data)
	if not ok:
		push_warning("Cloud save failed, local file is still saved.")
