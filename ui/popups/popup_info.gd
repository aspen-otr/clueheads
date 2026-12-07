extends Window

signal ok_btn_pressed

func popup_info(title_txt, body_txt) -> bool:
	%PopupInfo/Contents/TitleText.text = title_txt
	%PopupInfo/Contents/BodyText.text = body_txt
	%PopupInfo.popup()
	await ok_btn_pressed
	return true

func _on_ok_btn_pressed() -> void:
	%PopupInfo.hide()
	ok_btn_pressed.emit()
