# Keeps the `aspect_ratio` uniform of every child ShaderMaterial in sync with the
# node size, so the noise stays round when the window is resized.
# MIT License, (c) 2026 DIVELUX Inc.
extends Control


func _ready() -> void:
	resized.connect(_update)
	_update()


func _update() -> void:
	if size.y <= 0.0:
		return
	for child in get_children():
		if child is CanvasItem and child.material is ShaderMaterial:
			(child.material as ShaderMaterial).set_shader_parameter("aspect_ratio", size.x / size.y)
