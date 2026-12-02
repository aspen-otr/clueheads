class_name CharacterSelect
extends HBoxContainer


@export var button_box: HBoxContainer
@export var char_select: Button

func _ready() -> void:
	char_select.set_text(Card.Suspect.keys()[0])
	for i in range(1, 6):
		var new_button = char_select.duplicate()
		button_box.add_child(new_button)
		new_button.set_text(Card.Suspect.keys()[i])
