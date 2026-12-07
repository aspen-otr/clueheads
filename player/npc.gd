@abstract
class_name NPC
extends Player

enum State {UNKNOWN, NOT_GUILTY, CONFIRMED_GUILTY }

#npc detective sheet
var room_detective_sheet: Dictionary[Card.Room, State]
var suspect_detective_sheet: Dictionary[Card.Suspect, State]
var weapon_detective_sheet: Dictionary[Card.Weapon, State]
var detective_sheet: Dictionary[Card.Type, Dictionary] ={
	Card.Type.SUSPECT: suspect_detective_sheet,
	Card.Type.WEAPON: weapon_detective_sheet,
	Card.Type.ROOM: room_detective_sheet,
}
func init_detective_sheet() -> void:
	for type: Card.Type in Card.TYPE_VALS:
		var enum_dictionary: Dictionary = Card.TYPE_VALS[type]
		for enum_value: int in enum_dictionary.values():
			detective_sheet[type][enum_value] = []


func _init(p_player_color: Color, ident_: Card.Suspect) -> void:
	super(p_player_color, ident_) 
	character_name = Card.Suspect.keys()[ident_]

func set_cards(new_cards: Array[Card]) -> void:
	cards = new_cards.duplicate()


func get_matching_card_indices(suggestion: Set) -> Array[int]:
	var matching_indices: Array[int] = []

	for i in range(cards.size()):
		if suggestion.has(cards[i]):
			matching_indices.append(i)

	return matching_indices




@abstract func pick_square_to_move_to(possible_squares: Array) -> Array

func show_card(suggestion: Set) -> Card:
	var matching = get_matching_cards(suggestion)

	if matching.is_empty():
		card_shown.emit(self, null)
		return null

	var selected = pick_card_to_show(suggestion)

	if not selected in matching:
		push_error("NPC selected an invalid card")
		card_shown.emit(self, null)
		return null

	card_shown.emit(self, selected)
	return selected


func choose_destination(possible_squares):
	if possible_squares.is_empty():
		return null

	var selected_square = pick_square_to_move_to(possible_squares)

	if not selected_square in possible_squares:
		push_error("NPC selected an invalid square")
		return null

	return selected_square


func move_to_room(room_name: Card) -> void:
	current_room = room_name
	room_changed.emit(self, room_name)


func get_npc_info() -> Dictionary:
	return {
		"name": character_name,
		"ident": ident,
		"room": current_room,
		"card_count": cards.size()
	}
