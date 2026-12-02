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

func get_peer_from_suspect(s: Card.Suspect) -> int:
	if not multiplayer.is_server():
		return 0
	for player in Lobby.game.players:
		if player.suspect == s:
			if player is NPC:
				return -1
			return player.peer_id
	return 0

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

func start_accusation(cards: Set):
	_local_signal.rpc("player_accused", cards)

func reveal_card_to(player: Card.Suspect, card: Card):
	_local_signal.rpc_id(get_peer_from_suspect(player), card)
