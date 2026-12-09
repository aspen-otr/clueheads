extends Control

@onready var current_label: Label = %TextLog/Panel/VBoxContainer/CurrentLabel
@onready var history_label: Label = %TextLog/Panel/VBoxContainer/ScrollContainer/HistoryLabel

func new_line(txt: String) -> void:
	visible = true
	history_label.text = current_label.text + "\n" + history_label.text
	current_label.text = txt

func clear_history() -> void:
	history_label.text = ""

func clear() -> void:
	visible = false
	history_label.text = ""
	current_label.text = ""
