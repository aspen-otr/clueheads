class_name CharacterSelect
extends HBoxContainer

const PLAYER_COLORS = {
	Card.Suspect.MissScarlett: Color.RED,
	Card.Suspect.ColonelMustard: Color.YELLOW,
	Card.Suspect.ProfessorPlum: Color.PURPLE,
	Card.Suspect.MrGreen: Color.GREEN,
	Card.Suspect.MrsPeacock: Color.BLUE,
	Card.Suspect.DrOrchid: Color.HOT_PINK
}

@export var button_box: VBoxContainer
@export var char_select: Button

func _ready() -> void:
	for i in range(5):
		var new_button = char_select.duplicate()
		button_box.add_child(new_button)
	var base_stylebox = get_theme_stylebox("normal", "Button").duplicate()
	var children = button_box.get_children()
	var suspects = Card.Suspect.keys()
	for i in range(6):
		var new_box = base_stylebox.duplicate()
		new_box.bg_color = PLAYER_COLORS[Card.Suspect[suspects[i]]]
		new_box.border_color = Color.WHITE
		children[i].set_text(suspects[i])
		children[i].add_theme_stylebox_override("normal", new_box)
		children[i].add_theme_color_override("font_color", Color.WHITE)
