class_name ToolKind
## Lo que se puede llevar en la mano: herramientas de conserje, bolsas de basura y objetos perdidos.

enum Kind { NONE, MOP, SQUEEGEE, PLUNGER, BAG, LOST, KEY, LADDER }
## Estado de la fregona: seca (limpia manchas), mojada (recién salida del cubo: limpia manchas
## o moja el suelo) o sucia (hay que meterla en el cubo).
enum MopState { DRY, WET, DIRTY }

## Nombre con su artículo, que se quita cuando no hace falta.
const NAMES: Dictionary = {
	Kind.NONE: "nada",
	Kind.MOP: "la fregona",
	Kind.SQUEEGEE: "el limpiacristales",
	Kind.PLUNGER: "el desatascador",
	Kind.BAG: "la bolsa de basura",
	Kind.LOST: "el objeto perdido",
	Kind.KEY: "la llave",
	Kind.LADDER: "la escalera",
}
const MOP_STATE_NAMES: Dictionary = {
	MopState.DRY: "seca",
	MopState.WET: "mojada",
	MopState.DIRTY: "sucia",
}
## Objetos perdidos: cuál es va en el mismo sitio que el estado de la fregona.
const LOST_NAMES: Array[String] = ["el móvil", "la cartera", "el paraguas", "el peluche", "la dentadura"]


static func display_name(kind: Kind, state: int = -1) -> String:
	var text: String = with_article(kind, state)
	text = text.trim_prefix("la ").trim_prefix("el ")
	if kind == Kind.MOP and MOP_STATE_NAMES.has(state):
		text += " (%s)" % MOP_STATE_NAMES[state]
	return text


## "la fregona", "el limpiacristales"...
static func with_article(kind: Kind, state: int = -1) -> String:
	if kind == Kind.LOST and state >= 0:
		return LOST_NAMES[state % LOST_NAMES.size()]
	return NAMES.get(kind, "nada")


## Si es una tarea en sí misma (hay que llevarla a su sitio) y no una herramienta.
static func is_delivery(kind: Kind) -> bool:
	return kind == Kind.BAG or kind == Kind.LOST


static func build_model(kind: Kind, state: int = 0) -> Node3D:
	return Models.tool(kind, state)
