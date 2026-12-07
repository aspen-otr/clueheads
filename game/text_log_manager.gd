extends Node2D

@onready var game: Node2D = get_parent()

# TODO: connect to signals from connector
func _process(_delta: float) -> void:
	pass

func player_turn(player: int) -> void:
	var p_name = _get_name(player)
	var txt = p_name + "'s turn"
	Popups.text_log_new_line(txt)

func die_roll(player: int, roll: int) -> void:
	var p_name = _get_name(player)
	var txt = p_name + " rolled a " + str(roll)
	Popups.text_log_new_line(txt)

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

func card_shown(giving_player: int, receiving_player: int) -> void:
	var g_name = _get_name(giving_player)
	var r_name = _get_name(receiving_player)
	var txt = g_name + " showed " + r_name + " a card"
	Popups.text_log_new_line(txt)

func no_cards(player: int) -> void:
	var p_name = _get_name(player)
	var txt = p_name + " did not show a card"
	Popups.text_log_new_line(txt)

func received_card(giving_player: int, card: Card) -> void:
	var g_name = _get_name(giving_player)
	var txt = g_name + " showed you " + card.pretty()
	Popups.text_log_new_line(txt)

func player_eliminated(player: int) -> void:
	var p_name = _get_name(player)
	var txt = p_name + " was eliminated"
	Popups.text_log_new_line(txt)

func player_wins(player: int) -> void:
	var p_name = _get_name(player)
	var txt = p_name + " solved the case"
	Popups.text_log_new_line(txt)

func _get_name(player: int) -> String:
	var character = game.players[player].ident
	return Card.Suspect.keys()[character].capitalize()
