extends Node
# Add this as an Autoload named "Cloud" (Project > Project Settings > Globals).

const API := "https://project-jogo-base.onrender.com"   # fill in after deploying
const KEY := "k8Zp3xQw7LmN2vB9tR4yHs6Jd1Fa5Gc"

signal save_finished(ok: bool)
signal load_finished(data: Dictionary)

func save_player_async(username: String, data: Dictionary) -> void:
	var ok := await save_player(username, data)
	save_finished.emit(ok)

func load_player_async(username: String) -> void:
	var data := await load_player(username)
	load_finished.emit(data)

# Saves a Dictionary for this username. Returns true on success.
func save_player(username: String, data: Dictionary) -> bool:
	var http := HTTPRequest.new()
	http.timeout = 90.0  # free Render services can take ~60s to wake up
	add_child(http)
	var err := http.request(
		API + "/player/" + username.uri_encode(),
		["Content-Type: application/json", "x-api-key: " + KEY],
		HTTPClient.METHOD_PUT,
		JSON.stringify(data))
	if err != OK:
		http.queue_free()
		return false
	var res = await http.request_completed
	http.queue_free()
	return res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200

# Loads the Dictionary for this username. Returns {} if the player is new or on error.
func load_player(username: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 90.0
	add_child(http)
	var err := http.request(
		API + "/player/" + username.uri_encode(),
		["x-api-key: " + KEY])
	if err != OK:
		http.queue_free()
		return {}
	var res = await http.request_completed
	http.queue_free()
	if res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200:
		var parsed = JSON.parse_string(res[3].get_string_from_utf8())
		if parsed is Dictionary:
			return parsed
	return {}
