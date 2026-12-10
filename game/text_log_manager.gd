extends Node2D

@onready var game: Node2D = get_parent()

func _ready() -> void:
	Lobby.con.player_turn_started.connect(_player_turn_started)
	Lobby.con.player_dice_rolled.connect(_player_dice_rolled)
	Lobby.con.player_suggested.connect(_player_suggested)
	Lobby.con.player_accused.connect(_player_accused)
	Lobby.con.player_won.connect(_player_won)
	Lobby.con.player_disqualified.connect(_player_disqualified)
	Lobby.con.player_received_card.connect(_player_received_card)
	Lobby.con.player_shown_card.connect(_player_shown_card)
	Lobby.con.player_kicked_out.connect(_player_kicked_out)

#region Signal Functions

func _player_turn_started(player: int) -> void:
	var p_name = _character_name(player)
	var txt = p_name + "'s turn"
	Popups.text_log_new_line(txt)

func _player_dice_rolled(values: Array[int]) -> void:
	var p_name = _get_name(game.current_player)
	var txt = p_name + " rolled "
	for i in range(len(values)):
		txt += str(values[i]) + " "
		if i < len(values) - 1:
			txt += "and "
	Popups.text_log_new_line(txt)

func _player_suggested(cards) -> void:
	suggest_accuse(game.current_player, Set.decode(cards), Popups.PopupSuggestAccuse.SUGGESTION)

func _player_accused(cards) -> void:
	suggest_accuse(game.current_player, Set.decode(cards), Popups.PopupSuggestAccuse.ACCUSATION)

func _player_won(player_num: int) -> void:
	var player = Lobby.game.players[player_num].ident
	var p_name = _character_name(player)
	var txt = p_name + " solved the case"
	Popups.text_log_new_line(txt)

func _player_disqualified(player_num: int) -> void:
	var player = Lobby.game.players[player_num].ident
	var p_name = _character_name(player)
	var txt = p_name + " was eliminated"
	Popups.text_log_new_line(txt)

func _player_received_card(to_player_num: int, from_player_num: int) -> void:
	var to_player = Lobby.game.players[to_player_num].ident
	var from_player = Lobby.game.players[from_player_num].ident
	var t_name = _character_name(to_player)
	var f_name = _character_name(from_player)
	var txt = t_name + " showed " + f_name + " a card"
	Popups.text_log_new_line(txt)

func _player_shown_card(from_num: int, card: String) -> void:
	if (card != null):
		var from = Lobby.game.players[from_num].ident
		var f_name = _character_name(from)
		var txt = f_name + " showed you " + card
		Popups.text_log_new_line(txt)

func _player_kicked_out(player_num: int) -> void:
	var player = Lobby.game.players[player_num].ident
	var p_name = _character_name(player)
	var txt = p_name + " was kicked out"
	Popups.text_log_new_line(txt)

#endregion

#region Helper Functions

func _character_name(character: Card.Suspect) -> String:
	return Card.Suspect.keys()[character].capitalize()

func _get_name(player: int) -> String:
	var character = game.players[player].ident
	return _character_name(character)

func suggest_accuse(player: int, guess: Set, type: Popups.PopupSuggestAccuse = Popups.PopupSuggestAccuse.SUGGESTION) -> void:
	var p_name = _get_name(player)
	var verb
	var suspect
	var room
	var weapon

	match type:
		Popups.PopupSuggestAccuse.ACCUSATION:
			verb = "accused"
		Popups.PopupSuggestAccuse.SUGGESTION:
			verb = "suggested"

	for card in guess.cards:
		match card.type:
			Card.Type.SUSPECT:
				suspect = card.pretty()
			Card.Type.ROOM:
				room = card.pretty()
			Card.Type.WEAPON:
				weapon = card.pretty()

	var txt = p_name + " " + verb + " " + suspect + " in the " + room + " with the " + weapon
	Popups.text_log_new_line(txt)

#endregion
