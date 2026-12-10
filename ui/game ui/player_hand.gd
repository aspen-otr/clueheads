class_name PlayerHand
extends Control

const CARD_DISPLAY = preload("uid://qe0nvymivry7")

var player: Player.HumanPlayer
@export var holder: BoxContainer

func display_cards() -> void:
	for i in player.cards:
		var new_card = CARD_DISPLAY.instantiate()
		new_card.get_child(0).set_text(i.pretty())
		holder.add_child(new_card)
	if !multiplayer.is_server():
		Lobby.message_host("Hand Displayed")
