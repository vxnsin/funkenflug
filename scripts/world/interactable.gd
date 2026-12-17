class_name Interactable
extends StaticBody3D
## Etwas, das man anschauen und mit E benutzen kann. Ohne prompt_text ist es nur ein fester Körper.

signal interacted(player: Node)

var prompt_text: String = ""
var enabled: bool = true


func is_interactive() -> bool:
	return enabled and prompt_text != ""


func interact(player: Node) -> void:
	if is_interactive():
		interacted.emit(player)
