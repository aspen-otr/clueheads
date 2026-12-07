extends Node
class_name Connector

signal player_turn_started(player: Card.Suspect)
signal player_dice_rolled(values: Array[int])
signal player_suggested(cards: Set)
signal player_accused(cards: Set)
signal player_won(player: Card.Suspect)
signal player_disqualified(player: Card.Suspect)
signal player_received_card(to_player: Card.Suspect, from_player: Card.Suspect)
signal player_location_updated(player: Card.Suspect, new_location: Array[int])
signal player_positions_received(positions: Dictionary)
signal player_kicked_out(player: Card.Suspect)

signal accusation_checked(correct: bool)

signal player_chosen_to_disprove(guess: Set)
signal disprove_request_received(guess: Set)
signal disprove_response_received(revealed_card: Card)
signal disprove_cycle_ended


func end_turn(player: Card.Suspect):
	_local_signal.rpc_id(1, "player_turn_ended", player)


func fetch_player_positions():
	_fetch_player_positions.rpc_id(1, multiplayer.get_remote_sender_id())


@rpc("any_peer", "call_local")
func _fetch_player_positions(send_to: int):
	if not multiplayer.is_server():
		return
	var dict = {}
	for player: Player in Lobby.game.players:
		dict[player.ident] = player.position
	_local_signal.rpc_id(send_to, "player_positions_received", dict)


func send_position_update(player: Card.Suspect, new_position: Array[int]):
	_local_signal.rpc("player_location_updated", player, new_position)


@rpc("any_peer", "call_local")
func _local_signal(signal_name: String, args: Array):
	var real_args: Array = [signal_name]
	real_args.append_array(args)
	emit_signal.callv(real_args)


func start_suggestion(cards: Set):
	_local_signal.rpc("player_suggested", cards)


func end_suggestion():
	_local_signal.rpc("disprove_cycle_ended")


func start_accusation(cards: Set):
	_local_signal.rpc("player_accused", cards)


func end_accusation(correct: bool):
	_local_signal.rpc("accusation_checked", correct)


func ask_player_to_disprove(peer: int, guess: Set):
	_local_signal.rpc_id(peer, "disprove_request_received", guess)


func announce_card_received(from_player: Card.Suspect, to_player: Card.Suspect):
	_local_signal.rpc("player_received_card", from_player, to_player)
