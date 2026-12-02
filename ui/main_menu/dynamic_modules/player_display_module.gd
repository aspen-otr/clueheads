class_name PlayerDisplayModule
extends PanelContainer

signal char_select_pressed(vert)

var peer_id: int:
	set(val):
		peer_id = val
		if peer_id == Lobby.client_info.id:
			char_select.disabled = false

@export var player_number: Label
@export var player_name: Label
@export var ready_status: Button
@export var char_select: Button

func emit_char_select_pressed() -> void:
	char_select_pressed.emit(global_position.y)
