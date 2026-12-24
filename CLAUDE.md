# CLAUDE.md: juego co-op de conserjes (Godot 4)

Juego 3D cooperativo y caótico ("friendslop") para 1 a 4 amigos: conserjes de día y guardas de seguridad de noche, con voz de proximidad. Motor: Godot 4 con GDScript. El diseño está en `docs/diseño.md`: léelo antes de proponer mecánicas.

> Adaptado de las reglas comunes de ECC (affaan-m/ECC, `rules/common/`) y del AGENTS.md de Dalibex/urban-incidence-manager, reescrito para Godot.
> Vive en la raíz del repo del juego.

## Reglas para el agente

- Trabaja contra el estado real del repo. No inventes archivos, comandos, funcionalidad ni resultados de tests.
- Distingue propuesta de decisión: algo es una decisión solo si está en un ADR aceptado o lo dijo la persona.
- Resuelve con criterio las elecciones locales pequeñas. Consulta cuando una decisión cambia el diseño del juego, la red, el alcance o el coste.
- Si no puedes correr una verificación, di qué falta y por qué; nunca digas que pasó.
- No mezcles una feature con refactors no relacionados. Cambios pequeños y revisables.

## Antes de escribir código

1. **Lee** el README, este archivo, los ADR aceptados de `docs/adr/` que toquen la tarea y el código y tests cercanos.
2. **Busca antes de inventar.** Revisa la documentación oficial de Godot 4 para tu versión, la Asset Library y los addons conocidos antes de escribir algo a mano. Si un addon resuelve el 80% del problema, propónlo.
3. **Planifica.** Para una feature, usa el agente `game-planner`. Si la tarea ocupa más de un PR, usa la skill `godot-blueprint` y trabaja paso a paso según el plan en `plans/`.
4. **Decisiones difíciles de revertir** (red, modelo de autoridad, formato de guardado, física): escríbelas como ADR con `docs/adr/template.md` y añádelas al índice `docs/adr/README.md`. No hace falta ADR para cambios fáciles de deshacer.

## Estructura del proyecto

```
project.godot
scenes/        # escenas organizadas por feature: scenes/game/ (systems/: un archivo por mecánica), scenes/lobby/
scripts/       # solo scripts sin escena (autoloads, utilidades; rules/: reglas sin escenas ni red)
tools/         # utilidades de desarrollo: generadores de los mapas, bot, capturas y rendimiento
assets/        # modelos, texturas, audio (importados)
addons/        # GUT u otros addons de terceros, sin modificar
test/          # tests GUT: test/unit/, test/integration/
docs/adr/      # decisiones de arquitectura
plans/         # planes generados por godot-blueprint
.claude/agents/  # game-planner y godot-code-reviewer
.github/       # CI, plantillas de PR e issues
CHANGELOG.md
```

- Organiza por feature, no por tipo: la escena y su script viven juntos (`scenes/janitor/janitor.tscn` + `janitor.gd`).
- Una escena = una responsabilidad. Prefiere componer escenas pequeñas a una escena gigante.
- Scripts de 200 a 400 líneas es lo normal; más de 800 es señal de dividir.

## Estilo GDScript

Sigue la guía de estilo oficial de GDScript:

- Archivos y carpetas en `snake_case`. `class_name` y nombres de nodos en `PascalCase`. Funciones y variables en `snake_case`. Constantes y enums en `CONSTANT_CASE`.
- **Tipado estático siempre**: `var speed: float = 5.0`, `func clean(tile: Tile) -> void:`. Usa `:=` solo cuando el tipo es obvio.
- Señales en pasado: `signal trash_collected(amount: int)`.
- Prefijo `_` para miembros privados y callbacks (`_on_body_entered`).
- `@export` para valores que diseña el jugador/diseñador; `@onready` para referencias a nodos hijos. Nada de rutas `get_node("../../X")` frágiles: usa `%NombreUnico` o exporta la referencia.
- Nada de números mágicos: constantes con nombre o recursos (`.tres`) para ajustes de gameplay.
- Comunicación: "llamar hacia abajo, señalar hacia arriba". Un nodo padre llama métodos de sus hijos; los hijos emiten señales. Autoloads solo para estado realmente global (red, ajustes, guardado).
- Retornos tempranos en vez de anidar condicionales.
- No dejes `print()` de depuración en el código que va al PR; usa `push_warning()` / `push_error()` para problemas reales.

## Multijugador

- **Servidor autoritativo** salvo que un ADR diga otra cosa: el host decide el estado del juego; los clientes envían intenciones (input), no resultados.
- Valida en el servidor todo lo que llega por RPC. Nunca confíes en datos del cliente.
- Marca cada RPC explícitamente: `@rpc("any_peer", "call_remote", "reliable")` solo donde haga falta; por defecto `@rpc("authority")`.
- Usa `MultiplayerSpawner` y `MultiplayerSynchronizer` para replicar en vez de RPCs a mano cuando sea posible.
- Comprueba `is_multiplayer_authority()` antes de mover o modificar algo replicado.
- Para probar co-op, lanza dos instancias (host + cliente) y verifica que ambas ven lo mismo.

## Rendimiento

- Nada pesado en `_process` / `_physics_process`: cachea referencias, evita `get_node` y búsquedas por grupo en cada frame.
- Física en `_physics_process`, visual en `_process`.
- Reutiliza objetos frecuentes (basura, partículas) con pools si el profiler muestra picos.
- Antes de optimizar, mide con el profiler de Godot. No optimices a ciegas.

## Tests

- Framework: **GUT** en `addons/gut/`, tests en `test/`, archivos `test_*.gd`.
- Prueba la lógica de gameplay que se pueda aislar: reglas, puntuación, inventario, máquina de estados de los conserjes. No hace falta testear lo puramente visual.
- Para lógica nueva, escribe el test primero cuando sea práctico, verifica que falla, luego implementa.
- Si un test falla, arregla el código, no el test (salvo que el test esté mal).
- Prueba comportamiento, no implementación. Para un bug, añade un test de regresión cuando se pueda.
- Tests deterministas: nada de depender del tiempo real, del orden de ejecución ni de la red. Inyecta una semilla para lo aleatorio y un reloj controlable cuando el tiempo importe.

## Verificación antes de un PR

1. Revisa el diff y quita cambios accidentales (ojo con el ruido en `.tscn`).
2. Usa la skill `godot-verify`: el proyecto carga sin errores en headless y los tests GUT pasan. La CI (`.github/workflows/ci.yml`) repite estas comprobaciones.
3. Pasa el agente `godot-code-reviewer` sobre el cambio y arregla lo crítico y alto.
4. Si es feature o fix, añade la entrada en `CHANGELOG.md` bajo `[Unreleased]` en el mismo PR.
5. Informa qué cambió, cómo se verificó y qué queda pendiente.

## Git

- GitHub Flow: `main` siempre estable, ramas cortas, PR enlazado a un issue, squash merge.
- Ramas: `<tipo>/<issue>-<slug>`, por ejemplo `feature/12-recoger-basura` o `fix/30-cliente-no-ve-fregona`.
- Commits y títulos de PR con Conventional Commits: `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `perf:`, `ci:`, `chore:`, `art:` (la CI `pr-title` lo comprueba).
- El PR sigue `.github/pull_request_template.md`: resumen, `Closes #N`, informe de `godot-verify` y prueba co-op si aplica.
- Issues con las plantillas de `.github/ISSUE_TEMPLATE/` (feature, bug, tarea).
- Los assets binarios grandes (modelos, audio) van con Git LFS si el repo lo tiene configurado. No subas la carpeta `.godot/` (es caché); los `.import` junto a los assets sí se suben.
