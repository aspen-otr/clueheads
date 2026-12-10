extends NPC
class_name StrategicNPC

var previously_shown_cards: Array[Card] = []
enum Behavior { CAUTIOUS, BALANCED, CALCULATING }
var behavior: Behavior = Behavior.BALANCED
var path_to_next_room: Array
var path_index: int 
var needs_new_path: bool = true
var next_room: Room
var visited_rooms: Array = []


@onready var game_board: Node2D = $GameBoard 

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
	for card: Card in cards:
		if card.type == type:
			in_hand.append(card.value)
	return in_hand

func show_card(suggestion: Set) -> Card:
	var selected_card = super.show_card(suggestion)

	if selected_card != null:
		if not selected_card in previously_shown_cards:
			previously_shown_cards.append(selected_card)

	return selected_card



func choose_suggestion(current_room: Card) -> Set:
	var suggestion: Set
	if (current_room == null or current_room.type != Card.Type.ROOM):
		return null
	return build_suggestion(current_room)
	
func choose_accusation() -> Set:
	var accusation: Array[Card] = []
	for type: Card.Type in [Card.Type.SUSPECT, Card.Type.WEAPON, Card.Type.ROOM]:
		var unknown: Array = get_unknown_clues(type)
		if (unknown.size() != 1):
			for choice in accusation:
				choice.free()
			return null
		accusation.append(make_card(type, unknown[0]))
	return Set.new(accusation)

func build_suggestion(current_room: Card) -> Set:
	var suggestion: Array[Card] = []
	for type: Card.Type in [Card.Type.SUSPECT, Card.Type.WEAPON, Card.Type.ROOM]:
		if (type == Card.Type.ROOM):
			suggestion.append(make_card(type, current_room.value))
			continue
		var unknown: Array = get_unknown_clues(type)
		if (unknown.is_empty()):
			unknown = npc_detective_sheet[type].keys()
		suggestion.append(make_card(type, unknown.pick_random()))
	return Set.new(suggestion)





#gets clues of type (weapon, suspect or room), that 
#are (unknown, not guilty, or confirmed guilty), and 
#returns them in an array
func get_unknown_clues(type: Card.Type) -> Array:
	var clues: Array
	var sheet: Dictionary = npc_detective_sheet[type]
	for clue in sheet:
		if (not clue_status.NOT_GUILTY in sheet[clue] and not clue_status.CONFIRMED_GUILTY in sheet[clue] ):
			if (not clue in clues ):
					clues.append(clue)
	return clues




func pick_square_to_move_to(possible_squares, dieroll: int) -> Array:
	if possible_squares.is_empty():
		return []
	var path: Array = path_to_next_room.slice(path_index, path_index+dieroll+1)
	for i in range(len(path)-1, 0, -1):
		var step_coords: Array = path[i]
		if (step_coords in possible_squares):
			path_index += i
			return step_coords
	
	return possible_squares.pick_random()
