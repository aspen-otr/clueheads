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


func place_players():
	for p in players:
		game_board.active_players.append(p)
	for i in range(len(game_board.active_players)):
		game_board.move_player(i, game_board.spawn_tile_coords[i])
	

	
	

#region Static functions


	
func complete_current_move() -> void:
	if (awaiting_player_move):
		move_completed.emit()
#endregion Static functions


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
			if await Popups.popup_yn("Would you like to make a FINAL accusation?") == Popups.PopupYN.YES:
				await accuse()

		if not game_finished:
			advance_player()


func roll_dice() -> int:
	last_dice_roll = dice.roll()
	last_roll_total = dice.total(last_dice_roll)

	dice_rolled.emit(
		current_player,
		last_dice_roll,
		last_roll_total
	)

	return last_roll_total

func npc_turn(npc: int):
	await get_tree().create_timer(1.0).timeout
	var targets = game_board.valid_targets(npc, last_roll_total)
	var selected_target = players[npc].pick_square_to_move_to(targets)
	game_board.move_player(npc, selected_target)
	await get_tree().create_timer(1.0).timeout
	
	if not players[npc] is RandomNPC:
		return
	var opponent: RandomNPC = players[npc] as RandomNPC
	var accusation: Set = opponent.choose_accusation()
	if accusation != null:
		verify_accusation(accusation)
		for card in accusation.cards:
			card.free()
		accusation.free()

func suggest(locked_options: Array[Card] = []) -> void:
	var guess = await Popups.popup_suggest_accuse(Popups.PopupSuggestAccuse.SUGGESTION, locked_options)
	if guess == null:
		return
	disprove(guess)


func accuse():
	var guess = await Popups.popup_suggest_accuse(Popups.PopupSuggestAccuse.ACCUSATION)
	if guess == null:
		return
	verify_accusation(guess)

func disprove(_suggestion: Set) -> Variant:
	# [Card.Suspect, Card]

	assert(false, "unimplemented")

	var current_disprover: Card.Suspect = game_board.advance_player(
		self.current_player
	)

	while current_disprover != self.current_player:
		current_disprover = game_board.advance_player(
			current_disprover
		)

	return []

func verify_accusation(accusation: Set):
	
	var correct: bool = accusation.cards.size() == deck.case_file.cards.size()
	for guessed in accusation.cards:
		var matched: bool = false
		for answer in deck.case_file.cards:
			if guessed.type == answer.type and guessed.pretty() == answer.pretty():
				matched = true
				break
		if not matched:
			correct = false
			break

	var name_text: String = Card.Suspect.keys()[players[current_player].ident]
	var guess_text: String = ""
	for card in accusation.cards:
		guess_text += card.pretty() + " | "
	if correct:
		game_finished = true
		Popups.popup_info("Game over", name_text + " wins!\n" + guess_text)
	else:
		if current_player not in eliminated_players:
			eliminated_players.append(current_player)
		print(name_text + " made an incorrect accusation: " + guess_text)
		if eliminated_players.size() == players.size():
			game_finished = true
			Popups.popup_info("Game over", "No players remain.")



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

func setup(real_players: Array[Card.Suspect], peer_ids: Array[int], npc_behaviors: Array[int]) -> void:
	# Initialize card lookup tables.
	Card.set_all_lut()
	
	# player setup
	var available_sus = setup_real_players(real_players, peer_ids)
	setup_npcs(npc_behaviors, available_sus)
	place_players()
	
	# other setup
	deal_cards()
	players[0].show_cards()
	
	# start game
	game_loop()

# returns unused suspects
func setup_real_players(real_players: Array[Card.Suspect], peer_ids: Array[int]) -> Array[Card.Suspect]:
	var unused: Array[Card.Suspect]
	for sus in Card.Suspect.values():
		unused.append(sus)
	for i in range(len(real_players)):
		players.append(Player.HumanPlayer.new(game_board.PLAYER_COLORS[real_players[i]], real_players[i], peer_ids[i]))
		unused.remove_at(unused.find(real_players[i]))
	return unused
		
func setup_npcs(npc_behaviors: Array[int], available_sus: Array[Card.Suspect]) -> void:
	for behavior in npc_behaviors:
		if (available_sus.is_empty()):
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
