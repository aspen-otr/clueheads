class_name MainMenu
extends Control

# Connect to this signal to create the actual game scene after NPC selection.
signal game_setup_selected(human_player_count: int, npc_behaviors: Array[int])
var game_scene = preload("res://game/game.tscn")
var game: Node2D

# i scrapped what i was originally going to do with these
# but they might be useful later, so i'm keeping them
enum display { MAIN, HOST, JOIN, LOBBY, OPTIONS }
var current_display

@export var main_menu_buttons: MainMenuButtons
@export var lobby_buttons: LobbyButtons
@export var lobby_ui: LobbyUI
@export var options: Options
@export var multiplayer_info: MultiplayerInfo
@export var fade: Panel
@onready var npc_setup_popup: PopupNPCSetup = $PopupNPCSetup

var selected_npc_behaviors: Array[int] = []

var connecting: bool = false


func _ready() -> void:
	main_menu_buttons.host_button.pressed.connect(open_host)
	main_menu_buttons.join_button.pressed.connect(open_join)
	main_menu_buttons.quit_button.pressed.connect(quit_game)
	main_menu_buttons.singleplayer_button.pressed.connect(launch_singleplayer)
	main_menu_buttons.options_button.pressed.connect(open_options)

	lobby_buttons.back_pressed.connect(close_lobby_buttons)
	lobby_buttons.host_game.pressed.connect(host_lobby)
	lobby_buttons.join_game.pressed.connect(join_lobby)

	options.back_button.pressed.connect(close_options)

	lobby_ui.close_lobby.connect(leave_lobby)
	lobby_ui.start_game.connect(launch_multiplayer)

	multiplayer_info.name_input.text_changed.connect(update_client_name)

	current_display = display.MAIN
	multiplayer_info.name_input.set_text(SavedData.player_name)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if lobby_buttons.visible and !connecting:
			close_lobby_buttons()
		elif options.visible:
			close_options()


#region : ui display
func open_host() -> void:
	fade.visible = true
	lobby_buttons.visible = true
	lobby_buttons.host_parent.visible = true

	current_display = display.HOST


func open_join() -> void:
	fade.visible = true
	lobby_buttons.visible = true
	lobby_buttons.join_parent.visible = true

	current_display = display.JOIN


func open_options() -> void:
	fade.visible = true
	options.visible = true


func close_options() -> void:
	fade.visible = false
	options.visible = false


func close_lobby_buttons() -> void:
	fade.visible = false
	lobby_buttons.visible = false
	lobby_buttons.host_parent.visible = false
	lobby_buttons.join_parent.visible = false

	current_display = display.MAIN

	var display_name = Lobby.client_name
	if display_name == "Player":
		display_name = ""


func open_lobby() -> void:
	if SavedData.can_chat == null:
		var age_ask = await Popups.popup_yn("Are you over 13?")
		if age_ask == Popups.PopupYN.YES:
			SavedData.can_chat = true
		else:
			SavedData.can_chat = false
	close_lobby_buttons()
	main_menu_buttons.visible = false
	lobby_ui.visible = true

	current_display = display.LOBBY
	lobby_ui.lobby_open()


func close_lobby() -> void:
	lobby_ui.visible = false
	main_menu_buttons.visible = true

	current_display = display.MAIN


#endregion


#region : game logic
func start_game(
	real_players: Array[Card.Suspect], peer_ids: Array[int], npc_behaviors: Array[int]
) -> void:
	visible = false

	Lobby.game = game_scene.instantiate()
	get_tree().root.add_child(Lobby.game)
	Lobby.game.setup(real_players, peer_ids, npc_behaviors)
	client_start_game.rpc()

@rpc
func client_start_game() -> void:
	visible = false
	Lobby.game = game_scene.instantiate()
	get_tree().root.add_child(Lobby.game)
	Lobby.message_host("I am ready for board setup")
	Lobby.game.set_ready.rpc_id(1)

func launch_singleplayer() -> void:
	# Singleplayer has one human; the popup permits 1-5 NPCs.
	var npc_behaviors: Array[int] = await npc_setup_popup.choose_npcs(1)
	if npc_behaviors.is_empty():
		return  # User cancelled.

	selected_npc_behaviors = npc_behaviors.duplicate()
	game_setup_selected.emit(1, selected_npc_behaviors)
	# Game scene creation / NPC decision-making is outside the supplied UI ZIP.
	# Have your game controller connect to game_setup_selected to start the game.
	var selected_character: Array[Card.Suspect] = [Card.Suspect.MissScarlett]
	start_game(selected_character, [0], npc_behaviors)


func launch_multiplayer() -> void:
	var npc_behaviors: Array[int] = await npc_setup_popup.choose_npcs(lobby_ui.player_count)
	if npc_behaviors.is_empty():
		return
	selected_npc_behaviors = npc_behaviors.duplicate()
	game_setup_selected.emit(1, selected_npc_behaviors)
	# Game scene creation / NPC decision-making is outside the supplied UI ZIP.
	# Have your game controller connect to game_setup_selected to start the game.
	var selected_characters: Array[Card.Suspect]
	for i in lobby_ui.player_count:
		selected_characters.append(Card.Suspect[Card.Suspect.keys()[i]])
	start_game(selected_characters, Lobby.local_states.keys(), npc_behaviors)


func host_lobby() -> void:
	var port = lobby_buttons.host_port_input.text
	if port:
		if typeof(port) != Variant.Type.TYPE_INT:
			printerr("Invalid port")
			lobby_buttons.host_port_input.clear()
			return

	var error = Lobby.create_game(port)

	if error:
		printerr(error)
		return

	open_lobby()


func join_lobby() -> void:
	var port = lobby_buttons.join_port_input.text
	var address = lobby_buttons.join_address_input.text
	if port:
		if typeof(port) != Variant.Type.TYPE_INT:
			printerr("Invalid port")
			lobby_buttons.host_port_input.clear()
			return

	var error = Lobby.join_game(address, port)

	if error:
		printerr(error)
		Popups.popup_info("Something went wrong", "")
		return

	connecting = true
	lobby_buttons.start_join_loading()
	var result = await Lobby.connection_result
	connecting = false
	lobby_buttons.stop_join_loading()
	if !result:
		Popups.popup_info("Connection failed", "Could not connect to server")
		return

	open_lobby()

	var player_name = multiplayer_info.name_input.text
	if !player_name:
		player_name = "Player"
	Lobby.client_name = player_name


func leave_lobby() -> void:
	if multiplayer.is_server():
		Lobby.close_game()
	Lobby.remove_player()
	close_lobby()

func restart_postgame() -> void:
	Lobby.game.visible = false
	Popups.disable_card_display()
	Popups.disable_detective_sheet()
	Popups.text_log_clear()
	leave_lobby()
	Lobby.game.queue_free()
	visible = true

func quit_game() -> void:
	get_tree().quit()


func update_client_name(new_text: String) -> void:
	print_debug("Test")
	SavedData.player_name = new_text

#endregion
