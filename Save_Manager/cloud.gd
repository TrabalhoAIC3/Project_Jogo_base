extends Node
# Add this as an Autoload named "Cloud" (Project > Project Settings > Globals).

func _api_url() -> String:
	return OS.get_environment("GAME_SAVE_API").trim_suffix("/")


func _api_key() -> String:
	return OS.get_environment("GAME_SAVE_API_KEY")

# Saves a Dictionary for this username. Returns true on success.
func save_player(username: String, data: Dictionary) -> bool:
	var api := _api_url()
	var key := _api_key()
	if api.is_empty() or key.is_empty():
		push_warning("Cloud save is not configured; set GAME_SAVE_API and GAME_SAVE_API_KEY.")
		return false
	var http := HTTPRequest.new()
	http.timeout = 90.0  # free Render services can take ~60s to wake up
	add_child(http)
	var err := http.request(
		api + "/player/" + username.uri_encode(),
		["Content-Type: application/json", "x-api-key: " + key],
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
	var api := _api_url()
	var key := _api_key()
	if api.is_empty() or key.is_empty():
		push_warning("Cloud save is not configured; set GAME_SAVE_API and GAME_SAVE_API_KEY.")
		return {}
	var http := HTTPRequest.new()
	http.timeout = 90.0
	add_child(http)
	var err := http.request(
		api + "/player/" + username.uri_encode(),
		["x-api-key: " + key])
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
