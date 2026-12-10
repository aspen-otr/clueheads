extends NPC
class_name RandomNPC

var accusation_turns: int = 0
const ACCUSATION_MIN_TURNS: int = 5
const ACCUSATION_CHANCE: float = 0.15


func _init(p_player_color: Color, ident_: Card.Suspect, p_player_index: int) -> void:
	super(p_player_color, ident_, p_player_index)


func pick_card_to_show(suggestion: Set) -> Card:
	var matching = get_matching_cards(suggestion)
	if matching.is_empty():
		return null
	return matching.pick_random()




func pick_square_to_move_to(possible_squares, dieroll: int):
	if possible_squares.is_empty():
		return []

	return possible_squares.pick_random()

func build_suggestion(current_room: Card) -> Array[Card]:
	var suggestion: Array[Card] = []
	suggestion.append(make_card(Card.Type.SUSPECT, Card.Suspect.values().pick_random()))
	suggestion.append(make_card(Card.Type.WEAPON, Card.Weapon.values().pick_random()))
	suggestion.append(make_card(Card.Type.ROOM, current_room.value))
	return suggestion


func choose_suggestion(current_room: Card) -> Set:
	if (current_room == null or current_room.type != Card.Type.ROOM):
		return null
	var guess: Array[Card] = build_suggestion(current_room)
	return Set.new(guess)

	

func choose_accusation() -> Set:
	accusation_turns += 1

	if accusation_turns < ACCUSATION_MIN_TURNS or randf() >= ACCUSATION_CHANCE:
		return null

	var guess: Array[Card] = []

	for type in Set.types:
		var candidates: Array = Card.TYPE_VALS[type].keys()

		for card in cards:
			if card.type == type:
				# The original deck stores enum names as strings.
				var key = card.value if card.value is String else Card.TYPE_VALS[type].keys()[card.value]
				candidates.erase(key)

		if candidates.is_empty():
			for card in guess:
				card.free()
			return null

		guess.append(Card.new(type, candidates.pick_random()))

	return Set.new(guess)
