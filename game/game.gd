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
var game_finished: bool = false
var eliminated_players: Array[int] = []

var dice: Dice = Dice.new()
var last_dice_roll: Array[int] = []
var last_roll_total: int = 0

var deck: Deck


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
		awaiting_player_move = false


func advance_player() -> int:
	self.current_player = (current_player + 1) % players.size()
	game_board.current_player = self.current_player
	return self.current_player


func game_loop():
	while not game_finished:
		if eliminated_players.size() == players.size() - 1:
			game_finished = true
			break
		while current_player in eliminated_players:
			advance_player()

		Lobby.con.start_turn(players[current_player].ident)

		

		turn_started.emit(current_player)
		roll_dice()
		Lobby.con.send_dice_roll(last_dice_roll)
		game_board.queue_redraw()
		if self.is_npc(current_player):
			
			await npc_turn(current_player)
		elif self.is_client(current_player):
			pass
		else:
			awaiting_player_move = true
			await move_completed
			awaiting_player_move = false
			if players[current_player].current_room != null:
				await suggest([players[current_player].current_room])
			if (
				await Popups.popup_yn("Would you like to make a FINAL accusation?")
				== Popups.PopupYN.YES
			):
				await accuse()
		if game_finished:
			break # We need to preserve the current player.
		advance_player()
	print("hey")
	await Popups.popup_info(
		"{0} won the game!".format(
			[Card.new(Card.Type.SUSPECT, players[current_player].ident).pretty()]
		),
		"Return to Main Menu"
	)
	$/root/MainMenu.restart_postgame()

func roll_dice() -> int:
	last_dice_roll = dice.roll()
	last_roll_total = dice.total(last_dice_roll)

	dice_rolled.emit(current_player, last_dice_roll, last_roll_total)

	return last_roll_total


#
func set_next_room_path(strategic_npc: StrategicNPC):
	if strategic_npc.next_room == null:
		choose_next_room(strategic_npc)
	if strategic_npc.next_room != null:
		strategic_npc.path_to_next_room = game_board.find_path(strategic_npc.player_coords, get_interior_room_tile(strategic_npc.next_room))
	else:
		strategic_npc.path_to_next_room = []
	strategic_npc.path_index = 0
	strategic_npc.needs_new_path = false
func choose_next_room(strategic_npc: StrategicNPC) -> void:
	var best_length := INF
	var unknown_rooms = strategic_npc.get_unknown_clues(Card.Type.ROOM)
	if (not strategic_npc.current_room in unknown_rooms):
		for room in unknown_rooms:
			var room_object: Room = game_board.get_room_by_type((room as int) as Board_tile.ROOM_TYPE)
			if (room_object == null or room_object.room_type == Board_tile.ROOM_TYPE.STAIRCASE):
				continue
			if (room_object.room_type in strategic_npc.visited_rooms or room_object == strategic_npc.current_room_object):
				continue
			var path: Array = game_board.find_path(strategic_npc.player_coords, get_interior_room_tile(room_object))
			if (not path.is_empty() and path.size() < best_length):
				best_length = path.size()
				strategic_npc.next_room = room_object

func try_enter_room(strategic_npc: NPC, npc_index: int) -> bool:
	if (strategic_npc.next_room == null or not (strategic_npc.player_coords in strategic_npc.next_room.doors)):
		return false
	game_board.move_player(npc_index, get_interior_room_tile(strategic_npc.next_room))
	strategic_npc.visited_rooms.append(strategic_npc.next_room.room_type)
	strategic_npc.next_room = null
	return true
func get_interior_room_tile(room_object: Room) -> Array:
	var top_left: Board_tile = game_board.get_tile(room_object.room_coords)
	if top_left != null and top_left.room_type == room_object.room_type:
		return room_object.room_coords

	for x in range(room_object.room_width):
		for y in range(room_object.room_height):
			var coords: Array = [room_object.room_coords[0] + x, room_object.room_coords[1] + y]
			var tile: Board_tile = game_board.get_tile(coords)
			if tile != null and tile.room_type == room_object.room_type:
				return coords

	return room_object.room_coords

func npc_turn(npc_index: int) -> void:
	await get_tree().create_timer(1.0).timeout
	var targets: Array = game_board.valid_targets(npc_index, last_roll_total)
	
	
	var entered := false
	if (players[npc_index] is StrategicNPC):
		var strategic_npc := players[npc_index] as StrategicNPC
		set_next_room_path(strategic_npc)
	entered = try_enter_room(players[npc_index], npc_index)   

	if (not entered):
		var selected_target: Array = players[npc_index].pick_square_to_move_to(targets, last_roll_total)
		if (not selected_target.is_empty()):
			game_board.show_npc_path(selected_target)
			await get_tree().create_timer(1.0).timeout
			game_board.move_player(npc_index, selected_target)
			game_board.clear_npc_path()
			if (players[npc_index] is StrategicNPC):
				try_enter_room(players[npc_index] as StrategicNPC, npc_index)  
			await get_tree().create_timer(1.0).timeout
	
	
	var opponent: NPC = players[npc_index] as NPC
	var accusation: Set = opponent.choose_accusation()
	if accusation != null:
		verify_accusation(accusation)
		for card in accusation.cards:
			card.free()
		accusation.free()
	else:
		var suggestion: Set = opponent.choose_suggestion(opponent.current_room)
		if (suggestion != null):
			await disprove(suggestion)


	



func suggest(locked_options: Array[Card] = []) -> void:
	var guess = await Popups.popup_suggest_accuse(
		Popups.PopupSuggestAccuse.SUGGESTION, locked_options)
	if guess == null:
		return

	Lobby.con.start_suggestion(guess)
	disprove.rpc_id(1, guess)

	disprove(guess)
func accuse():
	var guess = await Popups.popup_suggest_accuse(Popups.PopupSuggestAccuse.ACCUSATION)
	if guess == null:
		return
	Lobby.con.start_accusation(guess)
	verify_accusation.rpc_id(1, guess)




func kick_current_player():
	eliminated_players.append(current_player)





@rpc("any_peer", "call_local")
func disprove(guess: Set):
	# We can't use advance_player because it changes the board itself.
	var requester_id := multiplayer.get_remote_sender_id()
	var suggester := current_player
	var disprover := (suggester + 1) % players.size()
	var shown: Card = null

	while (disprover != suggester):
		if is_npc(disprover):
			shown = players[disprover].show_card(guess)
		else:
			var pid = players[disprover].peer_id
			Lobby.con.ask_player_to_disprove(pid, guess)
			shown = await Lobby.con.disprove_response_received

		if shown != null:
			card_disproved(suggester, disprover, shown)
			return
		disprover = (disprover + 1) % players.size()

	
	if (not is_npc(suggester)):
		Lobby.con.show_card(requester_id, players.size(), null)


func card_disproved(suggester: int, disprover: int, card: Card) -> void:
	var to_suspect = players[suggester].ident
	var from_suspect = players[disprover].ident

	if is_npc(suggester):
		
		(players[suggester] as NPC).mark_clue(card.type, card.value, NPC.clue_status.NOT_GUILTY, disprover)
	else:
		Lobby.con.show_card(
			(players[suggester] as Player.HumanPlayer).peer_id, from_suspect, card)
	Lobby.con.announce_card_received(from_suspect, to_suspect)


@rpc("any_peer", "call_local")
func verify_accusation(guess: Set):
	for card in guess.cards:
		if not self.deck.case_file.has(card):
			Lobby.con.end_accusation(false)
			kick_current_player()
			return
	game_finished = true
	Lobby.con.end_accusation(true)
	return []
	



#region Utility instance functions


func local_player() -> Player:
	var this_id = multiplayer.get_unique_id()
	var first_human: Player = null
	for player in players:
		if player is Player.HumanPlayer:
			if first_human == null:
				first_human = player
			if player.peer_id == this_id:
				return player
	return first_human if multiplayer.multiplayer_peer is OfflineMultiplayerPeer else null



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
	real_players: Array[Card.Suspect], peer_ids: Array[int], npc_behaviors: Array[int]) -> void:
	# Initialize card lookup tables.
	Card.set_all_lut()

	Lobby.con.disprove_request_received.connect(_handle_disprove_request)

	# player setup
	var available_sus = setup_real_players(real_players, peer_ids)
	setup_npcs(npc_behaviors, available_sus)
	place_players()

	# other setup
	deal_cards()

	#players[0].show_cards()
	

	if (not npc_behaviors.is_empty()):
		for player in players:
			if (is_npc(player.player_index)):
				player.set_known_cards()
	player_hand.player = players[0]
	player_hand.display_cards()

	Popups.enable_detective_sheet()

	game_loop()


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
				game_board.PLAYER_COLORS[real_players[i]], real_players[i], i, peer_ids[i]
			)
		)
		
		unused.remove_at(unused.find(real_players[i]))
	return unused


func setup_npcs(npc_behaviors: Array[int], available_sus: Array[Card.Suspect]) -> void:
	var player_index = len(players)
	for behavior in npc_behaviors:
		if available_sus.is_empty():
			return
		var sus = available_sus.pop_back()
		if behavior == PopupNPCSetup.NPCBehavior.RANDOM:
			players.append(RandomNPC.new(game_board.PLAYER_COLORS[sus], sus, player_index))
		elif behavior == PopupNPCSetup.NPCBehavior.STRATEGIC:
			players.append(StrategicNPC.new(game_board.PLAYER_COLORS[sus], sus, player_index))
		player_index +=1


func deal_cards() -> void:
	deck = Deck.new()
	for i in range(len(players)):
		players[i].cards = deck.deal_to_player(len(players), i)


#endregion


func _handle_disprove_request(guess: Set):
	var player = local_player()
	var card = await player.pick_card_to_show(guess)
	Lobby.con.give_disprove_card(card)
