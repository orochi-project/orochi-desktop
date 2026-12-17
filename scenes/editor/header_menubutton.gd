extends MenuButton


func _ready() -> void:
	var popup: PopupMenu = self.get_popup()

	# font
	popup.add_theme_font_size_override("font_size", 28)

	# gaps
	popup.add_theme_constant_override("h_separation", 8)
	popup.add_theme_constant_override("v_separation", 8)
