extends Control

var line_num = 0

func _on_add_line_pressed() -> void:
	Popups.text_log_new_line("Action #" + str(line_num))
	line_num += 1

func _on_clear_history_pressed() -> void:
	Popups.text_log_clear_history()

func _on_clear_pressed() -> void:
	Popups.text_log_clear()
