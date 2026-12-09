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
var page_margin: MarginContainer
var hero_panel: PanelContainer
var hero_title: Label


func _ready() -> void:
	_build_ui()
	resized.connect(_apply_responsive_layout)
	_apply_responsive_layout()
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
	skin.default_font_size = 15
	skin.set_color("font_color", "Label", Color("f1f5ff"))
	skin.set_color("font_color", "Button", Color("eaf1ff"))
	skin.set_color("font_disabled_color", "Button", Color("718096"))
	skin.set_stylebox("normal", "Button", _box(Color("25364d"), Color("344b65"), 10, 10))
	skin.set_stylebox("hover", "Button", _box(Color("344c65"), Color("5f7893"), 10, 10))
	skin.set_stylebox("pressed", "Button", _box(Color("1d3b30"), Color("5b8d54"), 10, 10))
	skin.set_stylebox("disabled", "Button", _box(Color("1b293a"), Color("29394d"), 10, 10))
	skin.set_stylebox("normal", "LineEdit", _box(Color("0b1422"), Color("30445d"), 9, 10))
	skin.set_stylebox("focus", "LineEdit", _box(Color("101d2d"), ACCENT, 9, 10))
	skin.set_color("font_color", "LineEdit", Color("f1f5ff"))
	skin.set_color("font_placeholder_color", "LineEdit", Color("7788a0"))
	theme = skin

	var background := ColorRect.new()
	background.color = Color("080f1b")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var glow_gradient := Gradient.new()
	glow_gradient.set_color(0, Color(0.24, 0.53, 0.36, 0.2))
	glow_gradient.set_color(1, Color(0.24, 0.53, 0.36, 0.0))
	var glow_texture := GradientTexture2D.new()
	glow_texture.gradient = glow_gradient
	glow_texture.fill = GradientTexture2D.FILL_RADIAL
	glow_texture.fill_from = Vector2(0.5, 0.5)
	glow_texture.fill_to = Vector2(1.0, 0.5)
	glow_texture.width = 512
	glow_texture.height = 512
	var glow := TextureRect.new()
	glow.texture = glow_texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.anchor_left = 0.48
	glow.anchor_top = 0.0
	glow.anchor_right = 1.0
	glow.anchor_bottom = 0.9
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var edge_line := ColorRect.new()
	edge_line.color = Color("a5ef72")
	edge_line.anchor_right = 1.0
	edge_line.offset_top = 0.0
	edge_line.offset_bottom = 3.0
	edge_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(edge_line)

	page_margin = MarginContainer.new()
	page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := page_margin
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	# Compact brand bar keeps the connection controls visible at 1152x648.
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 38
	header.add_theme_constant_override("separation", 12)
	layout.add_child(header)
	var brand_stack := VBoxContainer.new()
	brand_stack.add_theme_constant_override("separation", 0)
	header.add_child(brand_stack)
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 0)
	brand_stack.add_child(brand)
	brand.add_child(_label("SURVIVAL", 21, Color("f1f5ff")))
	brand.add_child(_label(" ARENA", 21, ACCENT))
	brand_stack.add_child(_label("MONTE SUA EQUIPE · SOBREVIVA À HORDA", 10, MUTED))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	status = _label("● CONECTANDO", 12, MUTED)
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(status)
	var reconnect := _button("Reconectar", _reconnect)
	reconnect.custom_minimum_size = Vector2(112, 36)
	header.add_child(reconnect)

	# Short illustrated banner; the rest of the height belongs to the controls.
	hero_panel = PanelContainer.new()
	var hero := hero_panel
	hero.custom_minimum_size.y = 80
	hero.add_theme_stylebox_override("panel", _box(Color("142337"), Color("35506c"), 14, 12))
	layout.add_child(hero)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 10)
	hero.add_child(hero_row)
	var hero_copy := VBoxContainer.new()
	hero_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_copy.add_theme_constant_override("separation", 2)
	hero_row.add_child(hero_copy)
	hero_copy.add_child(_label("COOPERATIVO ONLINE", 10, ACCENT))
	hero_title = _label("Dois jogadores. Uma arena. Sobrevivam juntos.", 22)
	hero_copy.add_child(hero_title)
	var showcase := HBoxContainer.new()
	showcase.alignment = BoxContainer.ALIGNMENT_CENTER
	showcase.add_theme_constant_override("separation", 8)
	hero_row.add_child(showcase)
	showcase.add_child(_showcase_player(PLAYER_ONE, "AZUL", Color("7ab8ff")))
	showcase.add_child(_label("✦", 16, Color("7a8da6")))
	showcase.add_child(_showcase_player(PLAYER_TWO, "VERMELHO", Color("ff8c77")))

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	layout.add_child(columns)
	var browse := _panel(columns, 1.05)
	browse.add_child(_label("01  /  PROCURAR PARTIDA", 11, ACCENT))
	browse.add_child(_label("Entre na arena", 21))
	browse.add_child(_label("Crie uma sala ou encontre seus amigos.", 12, MUTED))
	browse.add_child(_label("SEU NOME", 10, MUTED))
	name_input = LineEdit.new()
	name_input.placeholder_text = "Como você quer ser chamado?"
	name_input.max_length = 24
	name_input.text = WebSocketClient.player_name
	name_input.custom_minimum_size.y = 38
	browse.add_child(name_input)
	create_button = _button("＋  CRIAR NOVA SALA", _create_room)
	create_button.custom_minimum_size.y = 40
	_style_button(create_button, ACCENT, Color("102017"))
	browse.add_child(create_button)
	browse.add_child(_label("ENTRE COM CÓDIGO", 10, MUTED))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 7)
	browse.add_child(join_row)
	code_input = LineEdit.new()
	code_input.placeholder_text = "CÓDIGO DE 6 LETRAS"
	code_input.max_length = 6
	code_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_input.custom_minimum_size.y = 38
	code_input.text_submitted.connect(func(_text: String): _join_room(code_input.text))
	join_row.add_child(code_input)
	join_button = _button("ENTRAR  →", func(): _join_room(code_input.text))
	join_button.custom_minimum_size = Vector2(100, 38)
	join_row.add_child(join_button)
	var rooms_header := HBoxContainer.new()
	rooms_header.add_theme_constant_override("separation", 8)
	browse.add_child(rooms_header)
	var rooms_title := _label("SALAS ABERTAS", 11)
	rooms_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_header.add_child(rooms_title)
	var refresh := _button("↻  ATUALIZAR", _refresh_rooms)
	refresh.custom_minimum_size = Vector2(104, 32)
	rooms_header.add_child(refresh)
	rooms_list = VBoxContainer.new()
	rooms_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rooms_list.add_theme_constant_override("separation", 5)
	browse.add_child(rooms_list)
	rooms_list.add_child(_label("Conectando para procurar salas…", 12, MUTED))

	var team := _panel(columns, 0.95)
	team.add_child(_label("02  /  SEU ESQUADRÃO", 11, ACCENT))
	room_title = _label("Sala ainda não criada", 21)
	team.add_child(room_title)
	team.add_child(_label("Até 2 sobreviventes na mesma equipe.", 12, MUTED))
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 7)
	team.add_child(code_row)
	var code_hint := _label("CÓDIGO DA SALA", 10, MUTED)
	code_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_row.add_child(code_hint)
	copy_button = _button("COPIAR", func():
		DisplayServer.clipboard_set(str(WebSocketClient.current_room.get("code", "")))
		feedback.text = "Código copiado. Envie para sua equipe!"
	)
	copy_button.custom_minimum_size = Vector2(100, 32)
	code_row.add_child(copy_button)
	team.add_child(_label("JOGADORES", 10, MUTED))
	players_list = VBoxContainer.new()
	players_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	players_list.add_theme_constant_override("separation", 5)
	team.add_child(players_list)
	ready_button = _button("ESTOU PRONTO", _toggle_ready)
	ready_button.custom_minimum_size.y = 38
	_style_button(ready_button, Color("a5ef72"), Color("102017"))
	team.add_child(ready_button)
	start_button = _button("INICIAR PARTIDA  →", func(): _request({"type": "game_start"}))
	start_button.custom_minimum_size.y = 38
	_style_button(start_button, Color("a5ef72"), Color("102017"))
	team.add_child(start_button)
	leave_button = _button("SAIR DA SALA", func(): _request({"type": "room_leave"}))
	leave_button.custom_minimum_size.y = 32
	team.add_child(leave_button)
	feedback = _label("Crie uma sala e convide alguém para jogar.", 12, MUTED)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(feedback)


func _apply_responsive_layout() -> void:
	if page_margin == null or hero_panel == null or hero_title == null:
		return
	var compact := size.x < 960.0 or size.y < 660.0
	var horizontal_margin := clampi(roundi(size.x * 0.023), 14, 28)
	page_margin.add_theme_constant_override("margin_left", horizontal_margin)
	page_margin.add_theme_constant_override("margin_right", horizontal_margin)
	page_margin.add_theme_constant_override("margin_top", 10 if compact else 16)
	page_margin.add_theme_constant_override("margin_bottom", 8 if compact else 14)
	hero_panel.custom_minimum_size.y = 72 if compact else 84
	hero_title.add_theme_font_size_override("font_size", 18 if size.x < 900.0 else 22)


func _box(color: Color, border: Color = Color.TRANSPARENT, radius: int = 10, padding: int = 14) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	box.border_color = border
	box.set_border_width_all(1)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0, 3)
	return box


func _panel(parent: Control, expand_ratio: float = 1.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = expand_ratio
	panel.add_theme_stylebox_override("panel", _box(SURFACE, BORDER, 14, 12))
	parent.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	panel.add_child(content)
	return content


func _style_button(button: Button, background: Color, foreground: Color) -> void:
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground)
	button.add_theme_stylebox_override("normal", _box(background, background.lightened(0.1), 10, 8))
	button.add_theme_stylebox_override("hover", _box(background.lightened(0.08), background.lightened(0.18), 10, 8))
	button.add_theme_stylebox_override("pressed", _box(background.darkened(0.08), background.lightened(0.05), 10, 8))
	button.add_theme_stylebox_override("disabled", _box(Color("243044"), Color("2b3b50"), 10, 8))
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
	avatar.custom_minimum_size = Vector2(42, 42)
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
				rooms_list.add_child(_label("Nenhuma sala aberta. Crie a primeira!", 12, MUTED))
			var visible_rooms := mini(rooms.size(), 3)
			for index in range(visible_rooms):
				var room: Dictionary = rooms[index]
				var code := str(room.get("code", ""))
				var capacity := int(room.get("capacity", 2))
				var button := _button("  %s     %s     %s/%s jogadores" % [code, room.get("host_name", "Anfitrião"), room.get("player_count", 0), capacity], _join_room.bind(code))
				button.clip_text = true
				button.alignment = HORIZONTAL_ALIGNMENT_LEFT
				button.custom_minimum_size.y = 28
				button.add_theme_font_size_override("font_size", 11)
				button.add_theme_stylebox_override("normal", _box(Color("1c2a3d"), Color("2d4058"), 8, 4))
				button.add_theme_stylebox_override("hover", _box(Color("2b4059"), Color("6b8aa8"), 8, 4))
				button.add_theme_stylebox_override("pressed", _box(Color("1d3b30"), Color("5b8d54"), 8, 4))
				button.set_meta("full", int(room.get("player_count", 0)) >= capacity)
				rooms_list.add_child(button)
			if rooms.size() > visible_rooms:
				rooms_list.add_child(_label("+ %d outras salas · entre pelo código" % (rooms.size() - visible_rooms), 10, MUTED))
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
		invitation.add_theme_stylebox_override("panel", _box(Color("101927"), Color("26364a"), 10, 8))
		players_list.add_child(invitation)
		var empty_label := _label("＋  Sua vaga está esperando por você e seu parceiro.", 12, MUTED)
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		invitation.add_child(empty_label)
		return
	room_title.text = "Sala  " + str(room.get("code", ""))
	var players: Array = room.get("players", [])
	for index in range(players.size()):
		players_list.add_child(_player_card(players[index], index, room))
	for _index in range(players.size(), int(room.get("capacity", 2))):
		var open_slot := PanelContainer.new()
		open_slot.add_theme_stylebox_override("panel", _box(Color("101927"), Color("26364a"), 10, 8))
		players_list.add_child(open_slot)
		var slot_label := _label("＋  Vaga disponível para seu parceiro", 12, Color("73839a"))
		slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		open_slot.add_child(slot_label)


func _player_card(player: Dictionary, index: int, room: Dictionary) -> PanelContainer:
	var is_host: bool = player.get("id") == room.get("host_id")
	var is_you: bool = player.get("id") == WebSocketClient.client_id
	var is_ready := bool(player.get("ready", false))
	var tint := Color("7ab8ff") if index == 0 else ACCENT
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("1a2637"), Color("314159"), 10, 7))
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
	avatar.custom_minimum_size = Vector2(38, 42)
	row.add_child(avatar)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_theme_constant_override("separation", 2)
	row.add_child(details)
	var name_label := _label(str(player.get("name", "Jogador")), 13)
	name_label.clip_text = true
	name_label.tooltip_text = name_label.text
	details.add_child(name_label)
	var role := "ANFITRIÃO" if is_host else "JOGADOR 2"
	if is_you:
		role += "  ·  VOCÊ"
	details.add_child(_label(role, 9, tint))
	var ready_label := _label("● PRONTO" if is_ready else "○ PREPARANDO", 9, ACCENT if is_ready else MUTED)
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
	ready_button.text = "ESTOU PRONTO"
	var all_ready := inside
	for player: Dictionary in room.get("players", []):
		all_ready = all_ready and bool(player.get("ready", false))
		if player.get("id") == WebSocketClient.client_id:
			ready_button.text = "✓  PRONTO" if player.get("ready", false) else "ESTOU PRONTO"
	start_button.disabled = not all_ready or room.get("host_id", "") != WebSocketClient.client_id or busy
	start_button.text = "INICIAR PARTIDA  →" if room.get("host_id", "") == WebSocketClient.client_id else "ESPERANDO O ANFITRIÃO"
	for child in rooms_list.get_children():
		if child is Button:
			child.disabled = not online or inside or busy or bool(child.get_meta("full", false))
