extends Node2D
class_name Game

# The game behavior wherein the gameplay loop is performed.
# Not including the main menu, etc.

signal move_completed
signal turn_started(Player: Card.Suspect)
signal dice_rolled(Player: Card.Suspect, dice: Array[int], total: int)
var awaiting_player_move: bool = false

var players: Array[Player]

var current_player: int = 0
var local_player_index: int = 0
var game_finished: bool = false
var eliminated_players: Array[int] = []

var dice: Dice = Dice.new()
var last_dice_roll: Array[int] = []
var last_roll_total: int = 0

var deck: Deck
var accusation_answer: Dictionary[Card.Type, int]

var clients_ready: int = 1
var num_clients: int
signal multiplayer_ready

@onready var game_board: Node2D = $GameBoard
@export var player_hand: PlayerHand

func place_players():
	for p in players:
		game_board.active_players.append(p)
	for i in range(len(game_board.active_players)):
		game_board.move_player(i, game_board.spawn_tile_coords[i])

func complete_current_move() -> void:
	if awaiting_player_move:
		move_completed.emit()

@rpc
func advance_player() -> void:
	current_player = (current_player + 1) % players.size()

func game_loop():
	while not game_finished:
		if eliminated_players.size() == players.size() - 1:
			game_finished = true
			break
		while current_player in eliminated_players:
			advance_player()
		Lobby.con.start_turn(current_player)
		turn_started.emit(current_player)
		roll_dice()
		Lobby.con.send_dice_roll(last_dice_roll)
		game_board.queue_redraw()
		if self.is_npc(current_player):
			await npc_turn(current_player)
		else:
			player_turn.rpc_id(players[current_player].peer_id)
			await Lobby.con.player_turn_ended
		if game_finished:
			print_debug("game finished")
			end_game.rpc()
			break # We need to preserve the current player.
		advance_player()
		advance_player.rpc()

@rpc("call_local")
func player_turn() -> void:
	awaiting_player_move = true
	await move_completed
	awaiting_player_move = false
	Lobby.message_host("I am taking my turn")
	if players[local_player_index].current_room != null:
		await suggest([players[local_player_index].current_room])
	if (
		await Popups.popup_yn("Would you like to make a FINAL accusation?")
		== Popups.PopupYN.YES
	):
		await accuse()
	Lobby.con.complete_turn()

@rpc("call_local")
func end_game() -> void:
	await Popups.popup_info(
		"{0} won the game!".format(
			[Card.new(Card.Type.SUSPECT, players[current_player].ident).pretty()]
		),
		"Return to Main Menu"
	)
	$/root/MainMenu.restart_postgame()

func complete_client_turn() -> void:
	game_board.queue_redraw()

func roll_dice() -> int:
	last_dice_roll = dice.roll()
	last_roll_total = dice.total(last_dice_roll)

	dice_rolled.emit(current_player, last_dice_roll, last_roll_total)

	return last_roll_total

@rpc
func update_dice(roll):
	last_dice_roll = roll
	last_roll_total = dice.total(last_dice_roll)


func npc_turn(npc: int):
	await get_tree().create_timer(1.0).timeout
	var targets = game_board.valid_targets(npc, last_roll_total)
	var selected_target = players[npc].pick_square_to_move_to(targets)
	game_board.move_player(npc, selected_target)
	await get_tree().create_timer(1.0).timeout

	var opponent: NPC = players[npc] as NPC
	var accusation: Set = opponent.choose_accusation()
	if accusation != null:
		verify_accusation(accusation)
		for card in accusation.cards:
			card.free()
		accusation.free()
	Lobby.con.complete_turn()


func suggest(locked_options: Array[Card] = []) -> void:
	var guess = await Popups.popup_suggest_accuse(
		Popups.PopupSuggestAccuse.SUGGESTION, locked_options
	)
	if guess == null:
		return
	Lobby.con.start_suggestion(Set.encode(guess))
	disprove.rpc_id(1, Set.encode(guess))


func accuse():
	var guess = await Popups.popup_suggest_accuse(Popups.PopupSuggestAccuse.ACCUSATION)
	if guess == null:
		return
	Lobby.con.start_accusation(Set.encode(guess))
	verify_accusation.rpc_id(1, Set.encode(guess))


func kick_current_player():
	eliminated_players.append(current_player)


@rpc("any_peer", "call_local")
func disprove(given: Array):
	var guess = Set.decode(given)
	var id = multiplayer.get_remote_sender_id()
	# We can't use advance_player because it changes the board itself.
	var player_to_disprove = (current_player + 1) % players.size()
	var send = null
	while player_to_disprove != self.current_player:
		if self.is_npc(player_to_disprove):
			send = players[player_to_disprove].pick_card_to_show(guess)
			if send != null:
				var to_suspect = players[self.current_player].ident
				var from_suspect = players[player_to_disprove].ident
				if not is_npc(current_player):
					Lobby.con.show_card(
						(players[current_player] as Player.HumanPlayer).peer_id, from_suspect, send
					)
				Lobby.con.announce_card_received(from_suspect, to_suspect)
				break
		else:
			var pid = players[player_to_disprove].peer_id
			Lobby.con.ask_player_to_disprove(pid, Set.encode(guess))
			send = await Lobby.con.disprove_response_received

			if send != null:
				var to_suspect = players[current_player].ident
				var from_suspect = players[player_to_disprove].ident
				if not is_npc(current_player):
					Lobby.con.show_card(
						(players[current_player] as Player.HumanPlayer).peer_id, from_suspect, send
					)
				Lobby.con.announce_card_received(from_suspect, to_suspect)
				break
		player_to_disprove = (player_to_disprove + 1) % players.size()
	if send == null:
		Lobby.con.show_card(id, players.size(), "")


@rpc("any_peer", "call_local")
func verify_accusation(given):
	var guess = Set.decode(given)
	for card in guess.cards:
		print_debug(card.pretty())
		if not self.deck.case_file.has(card):
			Lobby.con.end_accusation(false)
			kick_current_player()
			return
	game_finished = true
	Lobby.con.end_accusation(true)


#region Utility instance functions


func local_player() -> Player:
	var this_id = multiplayer.get_unique_id()
	for player in players:
		if player.peer_id == this_id:
			return player
	return null


func is_in_room(player: Card.Suspect) -> bool:
	return self.room(player) != Card.Room.size()


func room(_player: Card.Suspect) -> Card.Room:
	# If x < Card.Room.size(), we have a room.
	# Assume we're not in one for now.

	return Card.Room.size() as Card.Room


func is_npc(p: int) -> bool:
	return players[p] is NPC


func is_client(p: int) -> bool:
	return players[p] is Player.HumanPlayer and players[p].peer_id > 1


#endregion

#region Setup


func setup(
	real_players: Array[Card.Suspect], peer_ids: Array[int], npc_behaviors: Array[int]
) -> void:
	# Initialize card lookup tables.
	Card.set_all_lut()

	Lobby.con.disprove_request_received.connect(_handle_disprove_request)
	Lobby.con.player_location_updated.connect(client_move)

	# player setup
	var available_sus = setup_real_players(real_players, peer_ids)
	setup_npcs(npc_behaviors, available_sus)
	place_players()

	# other setup
	deal_cards()
	#players[0].show_cards()
	player_hand.player = players[0]
	player_hand.display_cards()
	Popups.enable_detective_sheet()

	game_loop()

	# multiplayer setup
	if multiplayer.get_peers():
		num_clients = Lobby.master_data.client_data.size()
		if !(clients_ready==num_clients):
			await multiplayer_ready
		print_debug("Setting up client players")
		var client_players = []
		for i in players:
			client_players.append(Player.encode(i))
		setup_client_players.rpc(client_players)

@rpc("any_peer", "call_local")
func set_ready():
	clients_ready += 1
	if clients_ready == num_clients:
		multiplayer_ready.emit()

func client_setup():
	Card.set_all_lut()
	Lobby.con.player_turn_ended.connect(complete_client_turn)
	Lobby.con.player_location_updated.connect(client_move)
	Lobby.con.player_dice_rolled.connect(update_dice)
	Lobby.message_host("Setting up my game board")
	place_players()
	Popups.enable_detective_sheet()

@rpc
func client_move(player_index, new_pos):
	if player_index == local_player_index:
		return
	if multiplayer.is_server() and is_npc(player_index):
		return
	game_board.move_player(player_index, new_pos)

# returns unused suspects
func setup_real_players(
	real_players: Array[Card.Suspect], peer_ids: Array[int]
) -> Array[Card.Suspect]:
	var unused: Array[Card.Suspect]
	for sus in Card.Suspect.values():
		unused.append(sus)
	for i in range(len(real_players)):
		players.append(
			Player.HumanPlayer.new(
				game_board.PLAYER_COLORS[real_players[i]], real_players[i], peer_ids[i]
			)
		)
		unused.remove_at(unused.find(real_players[i]))
	return unused


func setup_npcs(npc_behaviors: Array[int], available_sus: Array[Card.Suspect]) -> void:
	for behavior in npc_behaviors:
		if available_sus.is_empty():
			return
		var sus = available_sus.pop_back()
		if behavior == PopupNPCSetup.NPCBehavior.RANDOM:
			players.append(RandomNPC.new(game_board.PLAYER_COLORS[sus], sus))
		elif behavior == PopupNPCSetup.NPCBehavior.STRATEGIC:
			players.append(StrategicNPC.new(game_board.PLAYER_COLORS[sus], sus))

@rpc
func setup_client_players(playerlist):
	Lobby.message_host("Setting up players")
	if playerlist.is_empty():
		Lobby.message_host("Player data not sent")
		return
	for i in playerlist:
		if i["id"] == Lobby.client_info.id:
			var new_player = Player.HumanPlayer.new(i["Color"], i["Ident"], i["id"])
			players.append(new_player)
			local_player_index = players.size()-1
			Lobby.con.player_hand_received.connect(receive_hand, CONNECT_ONE_SHOT)
			Lobby.con.fetch_player_hand()
		else:
			players.append(Player.ClientPlayer.new(i))
	Lobby.message_host(str("I have ", players.size(), " players"))
	client_setup()

func receive_hand(new_hand):
	Lobby.message_host(str("Received new hand: ", new_hand))
	var hand: Array[Card] = []
	for i in new_hand:
		hand.append(Card.from_string(i))
	players[local_player_index].cards = hand
	player_hand.player = players[local_player_index]
	player_hand.display_cards()

func deal_cards() -> void:
	deck = Deck.new()
	for i in range(len(players)):
		players[i].cards = deck.deal_to_player(len(players), i)


#endregion


func _handle_disprove_request(guess: Set):
	print_debug(guess)
	var player = local_player()
	var card = player.pick_card_to_show(guess)
	Lobby.con.give_disprove_card(card)
