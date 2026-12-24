# Descripción

Qué cambia y por qué, en dos o tres frases.

Closes #

## Tipo de cambio

- [ ] Gameplay / feature nueva
- [ ] Bug
- [ ] Refactor
- [ ] Arte / audio / assets
- [ ] Red / multijugador
- [ ] Tests
- [ ] Documentación / mantenimiento

## Cambios

-

## Cómo se probó

Resultado de `godot-verify` (pega el informe):

```
GODOT VERIFY
...
```

Prueba manual:

- [ ] Partida en solitario
- [ ] Co-op: host + cliente, ambos ven lo mismo
- [ ] No aplica (solo docs/tests)

## Checklist

- [ ] El proyecto carga en headless sin errores de script.
- [ ] Los tests GUT pasan.
- [ ] No hay `print()` ni `breakpoint` de depuración.
- [ ] No se sube `.godot/` ni secretos.
- [ ] Entrada en `CHANGELOG.md` bajo `[Unreleased]` si es feature o fix.
- [ ] ADR nuevo o actualizado si hay una decisión difícil de revertir.
- [ ] El PR solo contiene cambios de esta tarea.
