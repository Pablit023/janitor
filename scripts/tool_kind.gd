class_name ToolKind
## Herramientas de conserje: tipos, nombres y estado de la fregona.

enum Kind { NONE, MOP, SQUEEGEE, PLUNGER }
## Estado de la fregona: seca (limpia manchas), mojada (recién salida del cubo: limpia manchas
## o moja el suelo) o sucia (hay que meterla en el cubo).
enum MopState { DRY, WET, DIRTY }

const NAMES: Dictionary = {
	Kind.NONE: "nada",
	Kind.MOP: "fregona",
	Kind.SQUEEGEE: "limpiacristales",
	Kind.PLUNGER: "desatascador",
}
const MOP_STATE_NAMES: Dictionary = {
	MopState.DRY: "seca",
	MopState.WET: "mojada",
	MopState.DIRTY: "sucia",
}


static func display_name(kind: Kind, mop_state: int = -1) -> String:
	var text: String = NAMES.get(kind, "nada")
	if kind == Kind.MOP and MOP_STATE_NAMES.has(mop_state):
		text += " (%s)" % MOP_STATE_NAMES[mop_state]
	return text


## "la fregona", "el limpiacristales"...
static func with_article(kind: Kind) -> String:
	return ("la " if kind == Kind.MOP else "el ") + NAMES.get(kind, "nada")


static func build_model(kind: Kind, mop_state: int = MopState.DRY) -> Node3D:
	return Models.tool(kind, mop_state)
