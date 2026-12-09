extends NPC
class_name StrategicNPC

var previously_shown_cards: Array[Card] = []
enum Behavior { CAUTIOUS, BALANCED, CALCULATING }
var behavior: Behavior = Behavior.BALANCED

func _init(p_player_color: Color, ident_: Card.Suspect, p_player_index: int) -> void:
	super(p_player_color, ident_, p_player_index)
	init_detective_sheet()


func pick_card_to_show(suggestion: Set) -> Card:
	var matching = get_matching_cards(suggestion)
	if matching.is_empty():
		return null
	# Prefer showing a card already revealed
	for card in matching:
		if card in previously_shown_cards:
			return card
	return matching[0]

func get_clues_in_hand(type: Card.Type) -> Array:
	var in_hand: Array = []
	for card: Card in player_hand:
		if (card.type == type):
			in_hand.append(card.value)
	return in_hand

func show_card(suggestion: Set) -> Card:
	var selected_card = super.show_card(suggestion)

	if selected_card != null:
		if not selected_card in previously_shown_cards:
			previously_shown_cards.append(selected_card)

	return selected_card



func choose_suggestion(current_room: Card.Room) -> Set:
	var suggestion: Array[Card] = []
	suggestion = build_suggestion(current_room)
	return Set.new(suggestion)
	
func choose_accusation() -> Set:
	var accusation: Array[Card] = []
	
	return Set.new(accusation)

func build_suggestion(current_room: Card.Room) -> Array[Card]:
	var suggestion
	
	return suggestion




#gets clues of type (weapon, suspect or room), that 
#are (unknown, not guilty, or confirmed guilty), and 
#returns them in an array
func get_clues(type: Card.Type, p_clue_status: clue_status) -> Array:
	var clues: Array = []
	var sheet: Dictionary = npc_detective_sheet[type]
	for clue in sheet:
		for i in range(len(sheet[clue])):
			if (sheet[clue][i] == p_clue_status):
				clues.append(clue)
	return clues




func pick_square_to_move_to(possible_squares):
	if possible_squares.is_empty():
		return []

	return possible_squares[0]
