
@abstract class_name Player
extends Node2D

var player_coords: Array
var player_hand: Array[Card]


signal room_changed(player, new_room)
signal card_shown(player, card)

var ident: Card.Suspect
var is_NPC: bool
var character_name: String = "Unknown"
var current_room: Card = null
var player_color: Color


func _init(p_player_color: Color, ident_: Card.Suspect):
	player_color = p_player_color
	self.ident = ident_
	player_coords = [-1,-1]
	

var cards: Array[Card] = []

func set_cards(new_cards: Array[Card]) -> void:
	cards = new_cards.duplicate()

func get_matching_cards(suggestion: Set) -> Array[Card]:
	return cards.filter(suggestion.has)



@abstract func pick_card_to_show(suggestion: Set) -> Card # Index of card returned.
@abstract func pick_square_to_move_to(possible_squares) # TODO: Square type?


class HumanPlayer extends Player:
	var peer_id: int
	
	func _init(p_player_color: Color, ident_: Card.Suspect, peer_id_: int):
		super(p_player_color, ident_)
		peer_id = peer_id_
	
	
	func pick_from_cards(cards_available: Array[Card]) -> Card:
		return await Popups.popup_single_choice(cards_available)

	func pick_card_to_show(suggestion: Set) -> Card:
		var choose_from = get_matching_cards(suggestion)
		var pick = await pick_from_cards(choose_from)
		if (pick != null):
			card_shown.emit(self, pick)
			return pick
		return null

	func pick_square_to_move_to(possible_squares: Array) -> Array:
		return []
