extends Control

const ACCENT := Color("a5ef72")
const MUTED := Color("98a7bb")
const SURFACE := Color("151f30")
const BORDER := Color("2b3c52")
const PLAYER_ONE := preload("res://Textures/Player/ImageToStl.com_merged-document(1).png")
const PLAYER_TWO := preload("res://Textures/Player/player2.png")
var name_input: LineEdit
var code_input: LineEdit
var status: Label
var feedback: Label
var rooms_list: VBoxContainer
var players_list: VBoxContainer
var room_title: Label
var create_button: Button
var join_button: Button
var ready_button: Button
var start_button: Button
var leave_button: Button
var copy_button: Button
var busy := false
var request_timer: Timer


func _ready() -> void:
	_build_ui()
	WebSocketClient.message_received.connect(_on_message)
	WebSocketClient.disconnected.connect(_on_disconnected)
	request_timer = Timer.new()
	request_timer.one_shot = true
	request_timer.wait_time = 12.0
	request_timer.timeout.connect(func():
		busy = false
		feedback.text = "O servidor demorou a responder. Reconecte e tente novamente."
		_update_controls())
	add_child(request_timer)
	var refresh_timer := Timer.new()
	refresh_timer.wait_time = 5.0
	refresh_timer.timeout.connect(_refresh_rooms)
	add_child(refresh_timer)
	refresh_timer.start()
	if WebSocketClient.is_connected_to_server():
		_online()
	_render_room()
	_update_controls()


func _build_ui() -> void:
	var skin := Theme.new()
	skin.default_font_size = 16
	skin.set_color("font_color", "Label", Color("edf4ff"))
	skin.set_color("font_color", "Button", Color("edf4ff"))
	skin.set_color("font_disabled_color", "Button", Color("69778d"))
	skin.set_stylebox("normal", "Button", _box(Color("26364b"), BORDER, 10, 14))
	skin.set_stylebox("hover", "Button", _box(Color("344963"), Color("496078"), 10, 14))
	skin.set_stylebox("pressed", "Button", _box(Color("203d32"), Color("527d4c"), 10, 14))
	skin.set_stylebox("disabled", "Button", _box(Color("192435"), Color("253247"), 10, 14))
	skin.set_stylebox("normal", "LineEdit", _box(Color("0d1522"), Color("2b3b50"), 10, 14))
	skin.set_stylebox("focus", "LineEdit", _box(Color("111d2b"), ACCENT, 10, 14))
	skin.set_color("font_color", "LineEdit", Color("edf4ff"))
	skin.set_color("font_placeholder_color", "LineEdit", Color("718198"))
	theme = skin
	var background := ColorRect.new()
	background.color = Color("0a101a")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var glow := ColorRect.new()
	glow.color = Color("101d27")
	glow.anchor_left = 0.52
	glow.anchor_right = 1.0
	glow.anchor_bottom = 1.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 38)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)

	# Top bar: marca do jogo e estado da conexão.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	layout.add_child(header)
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	header.add_child(brand)
	brand.add_child(_label("SURVIVAL", 23, Color("edf4ff")))
	brand.add_child(_label(" ARENA", 23, ACCENT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	status = _label("● CONECTANDO", 14, MUTED)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(status)
	var reconnect := _button("Reconectar", _reconnect)
	reconnect.custom_minimum_size = Vector2(122, 40)
	header.add_child(reconnect)

	# Hero panel com os personagens do jogo para dar identidade à tela.
	var hero := PanelContainer.new()
	hero.custom_minimum_size.y = 126
	hero.add_theme_stylebox_override("panel", _box(Color("121c2a"), BORDER, 16, 16))
	layout.add_child(hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 12)
	hero.add_child(hero_row)
	var hero_copy := VBoxContainer.new()
	hero_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_copy.add_theme_constant_override("separation", 5)
	hero_row.add_child(hero_copy)
	hero_copy.add_child(_label("REÚNA SEU ESQUADRÃO", 13, ACCENT))
	hero_copy.add_child(_label("A arena fica melhor\nquando vocês lutam juntos.", 27))
	hero_copy.add_child(_label("Crie uma sala, convide alguém e sobrevivam lado a lado.", 15, MUTED))
	var showcase := HBoxContainer.new()
	showcase.alignment = BoxContainer.ALIGNMENT_CENTER
	showcase.add_theme_constant_override("separation", 14)
	hero_row.add_child(showcase)
	showcase.add_child(_showcase_player(PLAYER_ONE, "JOGADOR 1", Color("7ab8ff")))
	showcase.add_child(_label("+", 25, Color("718198")))
	showcase.add_child(_showcase_player(PLAYER_TWO, "JOGADOR 2", ACCENT))

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	layout.add_child(columns)
	var browse := _panel(columns, 1.08)
	browse.add_child(_label("PROCURAR PARTIDA", 13, ACCENT))
	browse.add_child(_label("Entre na arena", 24))
	browse.add_child(_label("Escolha um nome e crie ou encontre uma sala.", 14, MUTED))
	browse.add_child(_label("SEU NOME", 12, MUTED))
	name_input = LineEdit.new()
	name_input.placeholder_text = "Como você quer ser chamado?"
	name_input.max_length = 24
	name_input.text = WebSocketClient.player_name
	name_input.custom_minimum_size.y = 44
	browse.add_child(name_input)
	create_button = _button("＋   Criar nova sala", _create_room)
	create_button.custom_minimum_size.y = 44
	_style_button(create_button, ACCENT, Color("102017"))
	browse.add_child(create_button)
	browse.add_child(_label("OU ENTRE COM UM CÓDIGO", 12, MUTED))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	browse.add_child(join_row)
	code_input = LineEdit.new()
	code_input.placeholder_text = "CÓDIGO DA SALA"
	code_input.max_length = 6
	code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_input.custom_minimum_size.y = 44
	code_input.text_submitted.connect(func(_text: String): _join_room(code_input.text))
	join_row.add_child(code_input)
	join_button = _button("Entrar  →", func(): _join_room(code_input.text))
	join_button.custom_minimum_size = Vector2(104, 44)
	join_row.add_child(join_button)
	var rooms_header := HBoxContainer.new()
	rooms_header.add_theme_constant_override("separation", 12)
	browse.add_child(rooms_header)
	var rooms_title := _label("SALAS ABERTAS", 14)
	rooms_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_header.add_child(rooms_title)
	var refresh := _button("↻ Atualizar", _refresh_rooms)
	refresh.custom_minimum_size = Vector2(104, 36)
	rooms_header.add_child(refresh)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	browse.add_child(scroll)
	rooms_list = VBoxContainer.new()
	rooms_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_list.add_theme_constant_override("separation", 7)
	scroll.add_child(rooms_list)
	rooms_list.add_child(_label("Conectando para procurar salas…", 14, MUTED))
	var team := _panel(columns, 0.92)
	team.add_child(_label("SUA EQUIPE", 13, ACCENT))
	room_title = _label("Sala ainda não criada", 23)
	team.add_child(room_title)
	team.add_child(_label("DOIS SOBREVIVENTES. UMA SÓ ARENA.", 12, MUTED))
	copy_button = _button("Copiar código", func():
		DisplayServer.clipboard_set(str(WebSocketClient.current_room.get("code", "")))
		feedback.text = "Código copiado. Envie para sua equipe!"
	)
	copy_button.custom_minimum_size.y = 46
	team.add_child(copy_button)
	team.add_child(_label("JOGADORES", 12, MUTED))
	var players_scroll := ScrollContainer.new()
	players_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_scroll.custom_minimum_size.y = 110
	players_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	team.add_child(players_scroll)
	players_list = VBoxContainer.new()
	players_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_list.add_theme_constant_override("separation", 8)
	players_scroll.add_child(players_list)
	ready_button = _button("Estou pronto", _toggle_ready)
	ready_button.custom_minimum_size.y = 48
	_style_button(ready_button, Color("a5ef72"), Color("102017"))
	team.add_child(ready_button)
	start_button = _button("Iniciar partida  →", func(): _request({"type": "game_start"}))
	start_button.custom_minimum_size.y = 48
	_style_button(start_button, Color("a5ef72"), Color("102017"))
	team.add_child(start_button)
	leave_button = _button("Sair da sala", func(): _request({"type": "room_leave"}))
	team.add_child(leave_button)
	feedback = _label("Crie uma sala para começar a montar sua equipe.", 14, MUTED)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(feedback)
	var footer := HBoxContainer.new()
	footer.add_child(_label("MODO COOPERATIVO", 11, Color("65758c")))
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	footer.add_child(_label("ATÉ 2 JOGADORES   ·   CONEXÃO ONLINE", 11, Color("65758c")))
	layout.add_child(footer)


func _box(color: Color, border: Color = Color.TRANSPARENT, radius: int = 10, padding: int = 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.border_color = border
	box.set_border_width_all(1)
	return box


func _panel(parent: Control, expand_ratio: float = 1.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = expand_ratio
	panel.add_theme_stylebox_override("panel", _box(SURFACE, BORDER, 14, 16))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	return content


func _style_button(button: Button, background: Color, foreground: Color) -> void:
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground)
	button.add_theme_stylebox_override("normal", _box(background, background.lightened(0.1), 10, 12))
	button.add_theme_stylebox_override("hover", _box(background.lightened(0.08), background.lightened(0.18), 10, 12))
	button.add_theme_stylebox_override("pressed", _box(background.darkened(0.08), background.lightened(0.05), 10, 12))
	button.add_theme_stylebox_override("disabled", _box(Color("243044"), Color("2b3b50"), 10, 12))
	button.add_theme_color_override("font_disabled_color", Color("75839a"))


func _showcase_player(texture: Texture2D, player_name: String, accent: Color) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 2)
	var avatar := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(0, 0, texture.get_width() / 4.0, texture.get_height())
	avatar.texture = atlas
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.custom_minimum_size = Vector2(56, 64)
	stack.add_child(avatar)
	var caption := _label(player_name, 10, accent)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(caption)
	return stack


func _label(text: String, font_size: int = 18, color: Color = Color("eaf0f8")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.pressed.connect(action)
	return button


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _request(message: Dictionary) -> void:
	if busy:
		return
	if WebSocketClient.send_message(message) != OK:
		feedback.text = "Sem conexão. Clique em Reconectar."
		return
	busy = true
	request_timer.start()
	feedback.text = "Aguardando servidor…"
	_update_controls()


func _valid_name() -> bool:
	var value := name_input.text.strip_edges()
	if value.is_empty():
		feedback.text = "Digite seu nome para criar ou entrar em uma sala."
		name_input.grab_focus()
		return false
	WebSocketClient.player_name = value
	return true


func _create_room() -> void:
	if _valid_name():
		_request({"type": "room_create", "name": WebSocketClient.player_name})


func _join_room(code: String) -> void:
	if not _valid_name():
		return
	if code.strip_edges().length() != 6:
		feedback.text = "Digite o código de 6 caracteres da sala."
		return
	_request({"type": "room_join", "code": code.strip_edges().to_upper(), "name": WebSocketClient.player_name})


func _refresh_rooms() -> void:
	if WebSocketClient.is_connected_to_server() and WebSocketClient.lobby_version >= 1:
		WebSocketClient.send_message({"type": "lobby_list"})


func _toggle_ready() -> void:
	for player: Dictionary in WebSocketClient.current_room.get("players", []):
		if player.get("id") == WebSocketClient.client_id:
			_request({"type": "room_ready", "ready": not bool(player.get("ready", false))})
			return


func _online() -> void:
	if WebSocketClient.lobby_version < 1:
		status.text = "● ATUALIZANDO SERVIDOR"
		status.add_theme_color_override("font_color", Color("ffcb70"))
		feedback.text = "Aguarde o deploy do lobby e reconecte."
	else:
		status.text = "● ONLINE"
		status.add_theme_color_override("font_color", ACCENT)
		_refresh_rooms()
		if WebSocketClient.last_room_code != "" and not WebSocketClient.player_name.is_empty():
			_request({"type": "room_join", "code": WebSocketClient.last_room_code, "name": WebSocketClient.player_name})


func _on_message(message: Dictionary) -> void:
	match str(message.get("type", "")):
		"welcome":
			_online()
		"rooms_list":
			_clear(rooms_list)
			var rooms: Array = message.get("rooms", [])
			if rooms.is_empty():
				rooms_list.add_child(_label("Nenhuma sala aberta por enquanto.\nCrie uma e chame sua equipe!", 14, MUTED))
			for room: Dictionary in rooms:
				var code := str(room.get("code", ""))
				var capacity := int(room.get("capacity", 2))
				var button := _button("  %s     %s     %s/%s jogadores" % [code, room.get("host_name", "Anfitrião"), room.get("player_count", 0), capacity], _join_room.bind(code))
				button.clip_text = true
				button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				button.set_meta("full", int(room.get("player_count", 0)) >= capacity)
				rooms_list.add_child(button)
		"room_state":
			_finish_request()
			_render_room()
			feedback.text = "Compartilhe o código e marque Pronto quando estiver preparado."
		"room_left":
			_finish_request()
			_render_room()
			_refresh_rooms()
			feedback.text = "Você saiu da sala."
		"game_started":
			_finish_request()
			get_tree().change_scene_to_file("res://test_scene.tscn")
		"error":
			_finish_request()
			feedback.text = str(message.get("message", "Não foi possível concluir."))
	_update_controls()


func _finish_request() -> void:
	busy = false
	request_timer.stop()


func _on_disconnected(_code: int, _reason: String) -> void:
	_finish_request()
	status.text = "● DESCONECTADO"
	status.add_theme_color_override("font_color", Color("ff8585"))
	feedback.text = "A conexão caiu. Reconecte para entrar em uma nova sala."
	_clear(rooms_list)
	_render_room()
	_update_controls()


func _reconnect() -> void:
	if WebSocketClient.is_connected_to_server():
		WebSocketClient.disconnect_from_server()
		feedback.text = "Encerrando conexão. Clique em Reconectar novamente."
		return
	var error := WebSocketClient.connect_to_server()
	status.text = "Conectando…"
	feedback.text = "A primeira conexão pode demorar enquanto o servidor inicia."
	if error == ERR_ALREADY_IN_USE:
		feedback.text = "A conexão ainda está em andamento. Aguarde."
	_update_controls()


func _render_room() -> void:
	_clear(players_list)
	var room := WebSocketClient.current_room
	if room.is_empty():
		room_title.text = "Sala ainda não criada"
		var invitation := PanelContainer.new()
		invitation.add_theme_stylebox_override("panel", _box(Color("101927"), Color("26364a"), 12, 14))
		players_list.add_child(invitation)
		var invite_copy := VBoxContainer.new()
		invite_copy.add_theme_constant_override("separation", 4)
		invitation.add_child(invite_copy)
		invite_copy.add_child(_label("＋", 23, Color("6d819b")))
		invite_copy.add_child(_label("Sua vaga está esperando.", 15))
		invite_copy.add_child(_label("Crie uma sala ou entre com um código.", 12, MUTED))
		return
	room_title.text = "Sala  " + str(room.get("code", ""))
	var players: Array = room.get("players", [])
	for index in range(players.size()):
		players_list.add_child(_player_card(players[index], index, room))
	for _index in range(players.size(), int(room.get("capacity", 2))):
		var open_slot := PanelContainer.new()
		open_slot.add_theme_stylebox_override("panel", _box(Color("101927"), Color("26364a"), 12, 12))
		players_list.add_child(open_slot)
		open_slot.add_child(_label("＋  Vaga disponível para seu parceiro", 13, Color("73839a")))


func _player_card(player: Dictionary, index: int, room: Dictionary) -> PanelContainer:
	var is_host := player.get("id") == room.get("host_id")
	var is_you := player.get("id") == WebSocketClient.client_id
	var is_ready := bool(player.get("ready", false))
	var tint := Color("7ab8ff") if index == 0 else ACCENT
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("1a2637"), Color("314159"), 12, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var avatar := TextureRect.new()
	var texture: Texture2D = PLAYER_ONE if index == 0 else PLAYER_TWO
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(0, 0, texture.get_width() / 4.0, texture.get_height())
	avatar.texture = atlas
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	avatar.custom_minimum_size = Vector2(46, 48)
	row.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 2)
	row.add_child(details)
	var name_label := _label(str(player.get("name", "Jogador")), 15)
	name_label.clip_text = true
	name_label.tooltip_text = name_label.text
	details.add_child(name_label)
	var role := "ANFITRIÃO" if is_host else "JOGADOR 2"
	if is_you:
		role += "  ·  VOCÊ"
	details.add_child(_label(role, 10, tint))
	var ready_label := _label("● PRONTO" if is_ready else "○ PREPARANDO", 10, ACCENT if is_ready else MUTED)
	ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ready_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(ready_label)
	return card


func _update_controls() -> void:
	var online := WebSocketClient.is_connected_to_server() and WebSocketClient.lobby_version >= 1
	var room := WebSocketClient.current_room
	var inside := not room.is_empty()
	create_button.disabled = not online or inside or busy
	join_button.disabled = create_button.disabled
	name_input.editable = not inside and not busy
	code_input.editable = not inside and not busy
	copy_button.disabled = not inside
	leave_button.disabled = not inside or busy
	ready_button.disabled = not inside or busy
	ready_button.text = "Estou pronto"
	var all_ready := inside
	for player: Dictionary in room.get("players", []):
		all_ready = all_ready and bool(player.get("ready", false))
		if player.get("id") == WebSocketClient.client_id:
			ready_button.text = "✓  Pronto" if player.get("ready", false) else "Estou pronto"
	start_button.disabled = not all_ready or room.get("host_id", "") != WebSocketClient.client_id or busy
	start_button.text = "Iniciar partida  →" if room.get("host_id", "") == WebSocketClient.client_id else "Esperando o anfitrião"
	for child in rooms_list.get_children():
		if child is Button:
			child.disabled = not online or inside or busy or bool(child.get_meta("full", false))
