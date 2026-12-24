@tool
class_name DropOff
extends Interactable
## Donde se entregan las cosas que se llevan en la mano: el contenedor de fuera (bolsas de basura)
## o la caja de objetos perdidos de la garita.

@export var takes: ToolKind.Kind = ToolKind.Kind.BAG


func _build() -> void:
	var model := Node3D.new()
	if takes == ToolKind.Kind.BAG:
		var green: Material = LowPoly.mat(Color(0.16, 0.36, 0.24), 0.6, 0.2)
		LowPoly.box(model, Vector3(2.0, 1.1, 1.1), Vector3(0, 0.7, 0), green, Vector3.ZERO, 0.06)
		LowPoly.box(model, Vector3(2.1, 0.08, 1.2), Vector3(0, 1.27, 0), LowPoly.mat(Color(0.1, 0.12, 0.12), 0.7), Vector3(0.06, 0, 0))
		LowPoly.box(model, Vector3(1.2, 0.34, 0.02), Vector3(0, 0.8, 0.56), LowPoly.mat(Color(0.88, 0.88, 0.84), 0.7))
		for x: float in [-0.85, 0.85]:
			for z: float in [-0.42, 0.42]:
				LowPoly.cyl(model, 0.09, 0.07, Vector3(x, 0.09, z), LowPoly.mat(Color(0.08, 0.08, 0.08)), Vector3(0, 0, PI * 0.5))
		_add_model(model, Vector3(2.2, 1.5, 1.4), Vector3(0, 0.75, 0))
		_add_sign("BASURA", Vector3(0, 0.8, 0.58), 64)
	else:
		var wood: Material = LowPoly.mat(Color(0.62, 0.46, 0.3), 0.8)
		LowPoly.box(model, Vector3(0.8, 0.5, 0.05), Vector3(0, 0.25, 0.25), wood)
		LowPoly.box(model, Vector3(0.8, 0.5, 0.05), Vector3(0, 0.25, -0.25), wood)
		for x: float in [-0.38, 0.38]:
			LowPoly.box(model, Vector3(0.05, 0.5, 0.5), Vector3(x, 0.25, 0), wood)
		LowPoly.box(model, Vector3(0.76, 0.04, 0.46), Vector3(0, 0.1, 0), LowPoly.mat(Color(0.4, 0.3, 0.2)))
		LowPoly.ball(model, 0.12, Vector3(-0.15, 0.35, 0), LowPoly.mat(Color(0.7, 0.35, 0.35), 1.0))
		LowPoly.box(model, Vector3(0.2, 0.3, 0.05), Vector3(0.18, 0.4, 0.05), LowPoly.mat(Color(0.25, 0.4, 0.6)), Vector3(0.2, 0.3, 0.3))
		_add_model(model, Vector3(1.0, 0.9, 0.8), Vector3(0, 0.4, 0))
		_add_sign("OBJETOS PERDIDOS", Vector3(0, 0.27, 0.285), 28)


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	if player.held_tool == takes:
		return "%s: %s" % [key("interact"), "tirar la bolsa" if takes == ToolKind.Kind.BAG else "dejar aquí %s" % ToolKind.with_article(player.held_tool, player.tool_state)]
	return "Contenedor: trae aquí las bolsas de basura" if takes == ToolKind.Kind.BAG else "Aquí van los objetos perdidos"


func server_interact(game: Game, player: Player) -> void:
	if player.held_tool == takes:
		game.deliver_held(player)


func _add_sign(text: String, at: Vector3, size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.004
	label.position = at
	label.modulate = Color(0.15, 0.15, 0.15) if takes == ToolKind.Kind.BAG else Color(1, 0.95, 0.85)
	label.outline_size = 0
	_generated(label)
