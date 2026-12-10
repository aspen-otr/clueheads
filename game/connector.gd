extends Node
class_name Connector

signal player_turn_started(player: int)
signal player_dice_rolled(values: Array[int])
signal player_suggested(cards: Array)
signal player_accused(cards: Array)
signal player_won(player: int)
signal player_disqualified(player: int)
signal player_received_card(to_player: int, from_player: int)
signal player_shown_card(from: String, card: String)
signal player_location_updated(player_index, new_location)
signal player_positions_received(positions: Dictionary)
signal player_hand_received(hand)
signal player_kicked_out(player: int)
signal player_turn_ended()

signal accusation_checked(correct: bool)

signal player_chosen_to_disprove(guess: Array)
signal disprove_request_received(guess: Array)
signal disprove_response_received(revealed_card: String)
signal disprove_cycle_ended


func start_turn(player: int):
	_local_signal.rpc("player_turn_started", [player])


func fetch_player_positions():
	_fetch_player_positions.rpc_id(1, multiplayer.get_remote_sender_id())

func fetch_player_hand():
	_fetch_player_hand.rpc_id(1)

@rpc("any_peer", "call_local")
func _fetch_player_positions(send_to: int):
	if not multiplayer.is_server():
		return
	var dict = {}
	for player: Player in Lobby.game.players:
		dict[player.ident] = player.position
	_local_signal.rpc_id(send_to, "player_positions_received", [dict])

@rpc("any_peer", "call_local")
func _fetch_player_hand():
	if !multiplayer.is_server():
		return
	for i in Lobby.game.players:
		if i is Player.HumanPlayer and i.peer_id == multiplayer.get_remote_sender_id():
			var player_hand_data := []
			for j in i.cards:
				player_hand_data.append(j.pretty())
			print_debug(player_hand_data)
			_local_signal.rpc_id(i.peer_id, "player_hand_received", [player_hand_data])

func send_dice_roll(roll: Array):
	_local_signal.rpc("player_dice_rolled", [roll])


func send_position_update(player, new_position):
	_local_signal.rpc("player_location_updated", [player, new_position])


@rpc("any_peer", "call_local")
func _local_signal(signal_name: String, args):
	var real_args: Array = [signal_name]
	real_args.append_array(args as Array)
	print_debug(real_args)
	emit_signal.callv(real_args)


func show_card(peer: int, from: int, card):
	_local_signal.rpc_id(peer, "player_shown_card", [from, card])


func start_suggestion(cards: Array):
	_local_signal.rpc("player_suggested", [cards])


func end_suggestion():
	_local_signal.rpc("disprove_cycle_ended")


func start_accusation(cards: Array):
	_local_signal.rpc("player_accused", [cards])


func end_accusation(correct: bool):
	_local_signal.rpc("accusation_checked", [correct])


func ask_player_to_disprove(peer: int, guess: Array):
	_local_signal.rpc_id(peer, "disprove_request_received", [guess])


func give_disprove_card(card: String):
	_local_signal.rpc_id(1, "disprove_response_received", [card])


func announce_card_received(from_player: int, to_player: int):
	_local_signal.rpc("player_received_card", [from_player, to_player])

func complete_turn():
	_local_signal.rpc("player_turn_ended", [])
