extends Node2D

func _ready() -> void:
	if not $Button.pressed.is_connected(_on_button_pressed):
		$Button.pressed.connect(_on_button_pressed)

func _on_button_pressed() -> void:
	var fade_rect = ColorRect.new()
	fade_rect.color = Color.BLACK
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.modulate.a = 0.0
	
	var canvas_layer = CanvasLayer.new()
	canvas_layer.layer = 100
	# FIX: Add it to 'self' so it gets deleted when the scene changes
	self.add_child(canvas_layer)
	canvas_layer.add_child(fade_rect)
	
	var tween = create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.5)
	await tween.finished
	
	var err = get_tree().change_scene_to_file("res://Scene/hub_scene.tscn")
	if err != OK:
		print("Failed to change scene! Error code: ", err)
