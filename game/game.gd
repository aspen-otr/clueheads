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

var _real_player_lut: Array[bool] = []

var deck: Deck
var accusation_answer: Dictionary[Card.Type, int]

@onready var game_board: Node2D = $GameBoard


func place_players():
	for p in players:
		game_board.active_players.append(p)
	for i in range(len(game_board.active_players)):
		game_board.move_player(i, game_board.spawn_tile_coords[i])
	for idx in range(Card.Suspect.size()):
		self._real_player_lut[idx] = idx in real_players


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
		if current_player in eliminated_players:
			advance_player()
			continue
		turn_started.emit(current_player)
		roll_dice()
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

		if not game_finished:
			advance_player()


func roll_dice() -> int:
	last_dice_roll = dice.roll()
	last_roll_total = dice.total(last_dice_roll)

	dice_rolled.emit(current_player, last_dice_roll, last_roll_total)

	return last_roll_total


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


func suggest(locked_options: Array[Card] = []) -> void:
	var guess = await Popups.popup_suggest_accuse(
		Popups.PopupSuggestAccuse.SUGGESTION, locked_options
	)
	if guess == null:
		return
	conn.start_suggestion(guess)
	disprove.rpc_id(1, guess)


func accuse():
	var guess = await Popups.popup_suggest_accuse(Popups.PopupSuggestAccuse.ACCUSATION)
	if guess == null:
		return
	conn.start_accusation(guess)
	verify_accusation.rpc_id(1, guess)
	var is_correct = await conn.accusation_checked


@rpc("any_peer", "call_local")
func disprove(guess: Set):
	var id = multiplayer.get_remote_sender_id()
	# We can't use advance_player because it changes the board itself.
	var player_to_disprove = (((self.current_player as int) + 1) % player_count) as Card.Suspect
	var did_send = false
	while player_to_disprove != self.current_player:
		if self.is_npc(player_to_disprove):
			pass
		else:
			var pid = self.players[player_to_disprove].peer_id
			self.conn.ask_player_to_disprove(pid, guess)
			var sent = await disprove_response_received
			if sent is not null:
				did_send = true
				# TODO: Implement this function
				# Lobby.game.reveal_card.rpc_id(id, pid, sent)
				var to_suspect = self.players[self.current_player].ident
				var from_suspect = self.players[player_to_disprove].ident
				self.conn.announce_card_received(to_suspect, from_suspect)
				break
	if not did_send:
		Lobby.game.reveal_card.rpc_id(id, -1, null)
	self.conn.end_suggestion()


@rpc("any_peer", "call_local")
func verify_accusation(guess: Set):
	if not multiplayer.is_server():
		return  # Bro IDK.
	for card in guess.cards:
		if not self.deck.case_file.has(card):
			self.conn.end_accusation(false)
			# TODO: Kick out player here.
			return
	self.conn.end_accusation(true)


#region Utility instance functions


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

	# player setup
	var available_sus = setup_real_players(real_players, peer_ids)
	setup_npcs(npc_behaviors, available_sus)
	place_players()

	# other setup
	deal_cards()
	players[0].show_cards()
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


func deal_cards() -> void:
	deck = Deck.new()
	for i in range(len(players)):
		players[i].cards = deck.deal_to_player(len(players), i)

#endregion
