extends Node
class_name Set

static var types: Array[Card.Type] = Card.DEFAULT_TYPES
var cards: Array[Card]

static func add_type(type: Card.Type):
	if type not in Set.types:
		Set.types.append(type)

static func remove_type(type: Card.Type):
	if type in Set.types:
		Set.types.remove_at(Set.types.find(type))

func has(card: Card) -> bool:
	for c in cards:
		if c.pretty() == card.pretty():
			return true
	return false

func _init(cards_: Array[Card]):
	self.cards = cards_
	assert(len(self.cards) == len(Set.types))
	self.cards.sort_custom(func(x, y): return x.type < y.type)

static func encode(given: Set):
	var ret_array: Array = []
	for i in given.cards:
		ret_array.append(i.pretty())
	return ret_array

static func decode(given: Array) -> Set:
	var card_array: Array[Card] = []
	print_debug(given)
	for i in given:
		card_array.append(Card.from_string(i))
	for i in card_array:
		print_debug(i.pretty())
	return Set.new(card_array)
