extends Node2D

@onready var game: Node2D = get_parent()

# TODO: connect to signals from connector
func _process(_delta: float) -> void:
	pass

func suggest_accuse(player: int, guess: Set, type: Popups.PopupSuggestAccuse = Popups.PopupSuggestAccuse.SUGGESTION) -> void:
	var character = game.players[player].ident
	var p_name = Card.Suspect.keys()[character].capitalize()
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
	var g_character = game.players[giving_player].ident
	var g_name = Card.Suspect.keys()[g_character].capitalize()
	var r_character = game.players[receiving_player].ident
	var r_name = Card.Suspect.keys()[r_character].capitalize()
	var txt = g_name + " showed " + r_name + " a card"
	Popups.text_log_new_line(txt)
