@abstract
class_name NPC
extends Player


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

var accusation_turns: int = 0
const ACCUSATION_MIN_TURNS: int = 5
const ACCUSATION_CHANCE: float = 0.15

func choose_accusation() -> Set:
	accusation_turns += 1
	if accusation_turns < ACCUSATION_MIN_TURNS or randf() >= ACCUSATION_CHANCE:
		return null

	var guess: Array[Card] = []
	for type in Set.types:
		var candidates: Array = Card.TYPE_VALS[type].keys()
		for card in cards:
			if card.type == type:
				
				var key = card.value if card.value is String else Card.TYPE_VALS[type].keys()[card.value]
				candidates.erase(key)
		if candidates.is_empty():
			for card in guess:
				card.free()
			return null
		guess.append(Card.new(type, candidates.pick_random()))
	return Set.new(guess)
