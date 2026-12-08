extends NPC
class_name StrategicNPC

var previously_shown_cards: Array[Card] = []
enum Behavior { CAUTIOUS, BALANCED, CALCULATING }
var behavior: Behavior = Behavior.BALANCED

func _init(p_player_color: Color, ident_: Card.Suspect) -> void:
	super(p_player_color, ident_)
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

func build_suggestion(current_room: Card.Room) -> Dictionary[Card.Type, int]:
	var suspect_pool: Array = get_clues(Card.Type.SUSPECT, clue_status.UNKNOWN)
	var weapon_pool: Array = get_clues(Card.Type.WEAPON, clue_status.UNKNOWN)

	# Fallback if a category is already solved: use an OWNED card to bluff/isolate the other slot
	if (suspect_pool.is_empty() or (behavior == Behavior.CALCULATING and suspect_pool.size() == 1 and weapon_pool.size() > 1)):
		var owned_suspects := get_clues_in_hand(Card.Type.SUSPECT)
		if (not owned_suspects.is_empty()):
			suspect_pool = owned_suspects

	if (weapon_pool.is_empty() or (behavior == Behavior.CALCULATING and weapon_pool.size() == 1 and suspect_pool.size() > 1)):
		var owned_weapons := get_clues_in_hand(Card.Type.WEAPON)
		if (not owned_weapons.is_empty()):
			weapon_pool = owned_weapons

	return {
		Card.Type.SUSPECT: (suspect_pool.pick_random() if not suspect_pool.is_empty() else Card.Suspect.values().pick_random()) as int,
		Card.Type.WEAPON: (weapon_pool.pick_random() if not weapon_pool.is_empty() else Card.Weapon.values().pick_random()) as int,
		Card.Type.ROOM: current_room as int,
	}

func suggest(locked_options: Array[Card] = []) -> void:
	pass
	
func accuse():
	var guess
	verify_accusation(guess)


func mark_clue(type: Card.Type, clue_card: Variant, status: clue_status, holder_index: int) -> void:
	match type:
		Card.Type.SUSPECT:
			npc_suspect_detective_sheet[clue_card] = [status, holder_index]
		Card.Type.WEAPON:
			npc_weapon_detective_sheet[clue_card] = [status, holder_index]
		Card.Type.ROOM:
			npc_room_detective_sheet[clue_card] = [status, holder_index]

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
