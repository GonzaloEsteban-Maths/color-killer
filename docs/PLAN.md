# Plan de la jam

## Antes de que lleguen (arquitecto)

- [ ] Invitar a cada primo: GitHub → repositorio → Settings → Collaborators
- [ ] Pedirles que instalen Git y Node y tengan cuenta de GitHub
- [ ] Probar el juego en tu móvil con `node tareas jugar`

## La tarde

| Cuándo | Qué |
|---|---|
| 0:00 | Jugar todos a los dos modos. Preparar los ordenadores |
| 0:20 | Repartir zonas. Cada uno cambia un número, lo prueba y **guarda**: así se comprueba que a todos les funciona |
| 0:40 | Primera ronda: una idea pequeña por persona |
| 1:30 | Parada: actualizar, jugar juntos y decidir qué mola |
| 1:45 | Segunda ronda. Si un modo gusta mucho más, centrarse en ese |
| 2:45 | Se acabó añadir cosas: ajustar dificultad y arreglar fallos |
| 3:15 | Campeonato con la versión final |

## Reparto

Cada zona es una carpeta distinta, así que no os pisaréis.

| Zona | Carpeta | Quién |
|---|---|---|
| Patrones de balas | `ritmo/patrones` | |
| Música | `ritmo/canciones` | |
| Enemigos | `survivor/enemigos` | |
| Armas y mejoras | `survivor/armas`, `survivor/mejoras` | |
| Núcleo, modos y problemas de git | todo lo demás | Gonzalo |

## Ideas

Apuntadlas aquí en vez de empezarlas todas a la vez.

- Jefe final cada dos minutos
- Vibración al recibir un golpe
- Patrón que obliga a cambiar de color al ritmo

## Si algo se rompe (arquitecto)

- **Conflicto al guardar**: ve al PC de esa persona y pide a la IA: "soy el arquitecto, ayúdame a resolver este conflicto conservando los dos cambios".
- **La web va mal por un cambio**: `git log --oneline` para encontrarlo, `git revert CODIGO` para deshacerlo y `node tareas guardar "deshago X"` para publicarlo.
- **El móvil no abre el enlace local**: misma wifi (no la de invitados) y permitir Node en el aviso del cortafuegos de Windows.
