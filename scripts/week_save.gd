class_name WeekSave
## La semana a medias, en el disco del anfitrión: si se corta la partida o lo dejáis para otro día,
## se sigue desde el principio del último turno (ver docs/adr/0005-guardar-la-semana.md).

const PATH: String = "user://semana.json"
const FORMAT: int = 1

## Los tests usan otro archivo para no tocar la partida de nadie.
static var path: String = PATH


## `names` es peer_id -> nombre: lo embolsado se guarda por nombre, porque los números cambian al reconectar.
static func store(week: WorkWeek, map_id: String, names: Dictionary) -> void:
	var data: Dictionary = week.to_dict()
	var pockets: Dictionary = {}
	for id: int in week.pockets:
		if names.has(id):
			pockets[names[id]] = week.pockets[id]
	data["pockets"] = pockets
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("No se pudo guardar la semana: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"format": FORMAT, "map": map_id, "week": data}))


static func clear() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## {"week": WorkWeek, "map": String}, o vacío si no hay semana guardada o no se entiende.
static func read(names: Dictionary = {}) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not saved is Dictionary or int(saved.get("format", 0)) != FORMAT or not saved.get("week") is Dictionary:
		return {}
	var data: Dictionary = saved["week"]
	var by_name: Dictionary = data.get("pockets", {}) if data.get("pockets") is Dictionary else {}
	data.erase("pockets")
	var week: WorkWeek = WorkWeek.from_dict(data)
	for id: int in names:
		if by_name.has(names[id]):
			week.pockets[id] = int(by_name[names[id]])
	var map_id: String = str(saved.get("map", GameMap.DEFAULT_MAP))
	return {"week": week, "map": map_id if GameMap.CATALOG.has(map_id) else GameMap.DEFAULT_MAP}
