@abstract
class_name NPC
extends Player



#npc detective sheet and decision making variables
enum clue_status {UNKNOWN, NOT_GUILTY, CONFIRMED_GUILTY }

#@onready var game_board: Node2D = $GameBoard 

var npc_room_detective_sheet: Dictionary[Card.Room, Array]
var npc_suspect_detective_sheet: Dictionary[Card.Suspect, Array]
var npc_weapon_detective_sheet: Dictionary[Card.Weapon, Array]
var npc_detective_sheet: Dictionary[Card.Type, Dictionary] 

func init_detective_sheet() -> void:
	for raw_type in Card.TYPE_VALS:
		var type: Card.Type = raw_type as Card.Type
		match type:
			Card.Type.SUSPECT:
				for raw_value in Card.Suspect.values():
					var suspect_states: Array
					for i in range(6):
						suspect_states.append(clue_status.UNKNOWN)
					npc_suspect_detective_sheet[raw_value as Card.Suspect] = suspect_states
				npc_detective_sheet[type] = npc_suspect_detective_sheet
			Card.Type.WEAPON:
				for raw_value in Card.Weapon.values():
					var weapon_states: Array
					for i in range(6):
						weapon_states.append(clue_status.UNKNOWN)
					npc_weapon_detective_sheet[raw_value as Card.Weapon] = weapon_states
				npc_detective_sheet[type] = npc_weapon_detective_sheet
			Card.Type.ROOM:
				for raw_value in Card.Room.values():
					var suspect_states: Array
					for i in range(6):
						suspect_states.append(clue_status.UNKNOWN)
					npc_room_detective_sheet[raw_value as Card.Room]  = suspect_states
				npc_detective_sheet[type] = npc_room_detective_sheet

func mark_clue(type: Card.Type, clue_card: Variant, status: clue_status, holder_index: int) -> void:
	if holder_index < 0 or holder_index >= 6:
		return
	var key: int = to_enum_int(type, clue_card)
	match type:
		Card.Type.SUSPECT:
			npc_suspect_detective_sheet[key][holder_index] = status
		Card.Type.WEAPON:
			npc_weapon_detective_sheet[key][holder_index] = status
		Card.Type.ROOM:
			npc_room_detective_sheet[key][holder_index] = status

static func to_enum_int(type: Card.Type, value) -> int:
	if typeof(value) == TYPE_STRING:
		return Card.TYPE_VALS[type][value]
	return value
static func to_name(type: Card.Type, value) -> String:
	if typeof(value) == TYPE_STRING:
		return value
	return Card.TYPE_VALS[type].keys()[value]
static func make_card(type: Card.Type, value) -> Card:
	return Card.new(type, to_name(type, value))


func _init(p_player_color: Color, ident_: Card.Suspect, p_player_index: int) -> void:
	super(p_player_color, ident_, p_player_index) 
	init_detective_sheet()
	character_name = Card.Suspect.keys()[ident_]

func set_cards(new_cards: Array[Card]) -> void:
	cards = new_cards.duplicate()
	
func set_known_cards():
	for card in cards:
		mark_clue(card.type, card.value, clue_status.NOT_GUILTY, player_index)


func get_matching_card_indices(suggestion: Set) -> Array[int]:
	var matching_indices: Array[int] = []

	for i in range(cards.size()):
		if suggestion.has(cards[i]):
			matching_indices.append(i)

	return matching_indices




@abstract func pick_square_to_move_to(possible_squares: Array, dieroll: int) -> Array

@abstract func choose_suggestion(current_room: Card) -> Set
@abstract func choose_accusation() -> Set
	

func verify_accusation(_accusation: Set):
	# TODO: check with the deck if an accusation is correct.
	# If it is: current_player is the winner
	# If it isn't: current_player is "kicked out"
	pass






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


func choose_destination(possible_squares, dieroll: int):
	if possible_squares.is_empty():
		return null

	var selected_square = pick_square_to_move_to(possible_squares, dieroll)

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
