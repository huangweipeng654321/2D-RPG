extends Control


signal new_game_pressed(origin: String)
signal setting_pressed(origin: String)
signal about_pressed(origin: String)
signal exit_pressed(origin: String)


func _on_new_game_pressed() -> void:
	new_game_pressed.emit("main_menu")


func _on_setting_pressed() -> void:
	setting_pressed.emit("main_menu")


func _on_about_pressed() -> void:
	about_pressed.emit("main_menu")


func _on_exit_pressed() -> void:
	exit_pressed.emit("main_menu")
