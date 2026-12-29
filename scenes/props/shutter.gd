@tool
class_name Shutter
extends Barrier
## Persiana metálica de una puerta de la calle, con su botonera al lado. A última hora del día se cierran
## para que de noche los ladrones tengan que forzarlas (tardan y hacen ruido, así que se les oye).
## El nodo va en el suelo, en el centro de la puerta, mirando hacia la calle por -Z.

const PANEL_THICKNESS: float = 0.07
const SLAT_HEIGHT: float = 0.18
const BOX_HEIGHT: float = 0.34
## La botonera, por dentro del edificio.
const BUTTON_AT: Vector3 = Vector3(2.75, 1.25, 0.22)
const FORCE_SECONDS: float = 9.0

var _curtain: Node3D
var _lights: Array[MeshInstance3D] = []


func _build() -> void:
	var half: float = width * 0.5
	var metal: Material = LowPoly.mat(Color(0.62, 0.64, 0.66), 0.45, 0.6)
	var dark: Material = LowPoly.mat(Color(0.42, 0.44, 0.47), 0.5, 0.6)
	var fixed := Node3D.new()
	LowPoly.box(fixed, Vector3(width + 0.3, BOX_HEIGHT, 0.36), Vector3(0, height - BOX_HEIGHT * 0.5, 0), dark)
	for side: float in [-1.0, 1.0]:
		LowPoly.box(fixed, Vector3(0.08, height, 0.16), Vector3(side * (half - 0.04), height * 0.5, 0), dark)
	LowPoly.box(fixed, Vector3(0.3, 0.42, 0.1), BUTTON_AT, LowPoly.mat(Color(0.95, 0.75, 0.1), 0.6))
	LowPoly.box(fixed, Vector3(0.24, 0.36, 0.02), BUTTON_AT + Vector3(0, 0, 0.05), LowPoly.mat(Color(0.15, 0.15, 0.17), 0.6))
	_add_model(fixed, Vector3(0.6, 0.8, 0.3), BUTTON_AT)
	for i: int in 2:
		var lamp: MeshInstance3D = LowPoly.cyl(self, 0.045, 0.03, BUTTON_AT + Vector3(0, 0.08 - i * 0.16, 0.07), null, Vector3(PI * 0.5, 0, 0))
		lamp.set_meta("generated", true)
		_lights.append(lamp)

	# La cortina: láminas que bajan de la caja.
	_curtain = Node3D.new()
	_generated(_curtain)
	var slats := Node3D.new()
	var count: int = ceili((height - BOX_HEIGHT) / SLAT_HEIGHT)
	for i: int in count:
		LowPoly.box(slats, Vector3(width - 0.12, SLAT_HEIGHT * 0.94, PANEL_THICKNESS), Vector3(0, (i + 0.5) * SLAT_HEIGHT, 0), metal, Vector3.ZERO, 0.03)
	LowPoly.box(slats, Vector3(width - 0.1, 0.1, 0.12), Vector3(0, 0.05, 0), dark)
	_curtain.add_child(LowPoly.merged(slats))
	slats.free()
	_add_blocker()


func full_name() -> String:
	return "la persiana de %s" % label


func force_seconds() -> float:
	return FORCE_SECONDS


func use_point() -> Vector3:
	return to_global(BUTTON_AT)


func interaction_hint(player: Player) -> String:
	if player.is_ghost:
		return ""
	return "%s: %s %s" % [key("interact"), "abrir" if closed else "cerrar", full_name()]


func server_interact(game: Game, player: Player) -> void:
	if closed or not _still_open_to_public(game, player):
		set_closed.rpc(not closed)


func sabotage_hint() -> String:
	return "abrir la persiana sin hacer ruido" if closed else ""


func server_sabotage(_game: Game, _player: Player) -> bool:
	if not closed:
		return false
	set_closed.rpc(false, true)
	return true


## 0 bajada del todo, 1 recogida en la caja.
func _place(openness: float) -> void:
	var travel: float = height - BOX_HEIGHT
	_curtain.scale.y = maxf(1.0 - openness, 0.02)
	_curtain.position.y = travel * openness
	_curtain.visible = openness < 0.99


func _play_sound() -> void:
	Sfx.play_at("shutter", global_position + Vector3.UP * 1.5, 2.0)


func _refresh() -> void:
	if _lights.size() < 2:
		return
	_lights[0].material_override = LowPoly.glow(Color(0.25, 0.95, 0.35), 2.0) if closed else LowPoly.mat(Color(0.1, 0.25, 0.12))
	_lights[1].material_override = LowPoly.mat(Color(0.3, 0.1, 0.1)) if closed else LowPoly.glow(Color(1.0, 0.25, 0.2), 2.0)
