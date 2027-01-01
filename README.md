# Primal Defense

Juego de estrategia y defensa ambientado en el Paleolítico. Levantas un poblado alrededor de la gran hoguera, diriges a tu tribu y resistes oleadas de dinosaurios, cada uno con su propio comportamiento.

**El juego se está pasando de Godot, en 2D, a Unity, en 3D. La versión de Unity todavía no se puede jugar.** Cómo va está en [docs/estado-migracion.md](docs/estado-migracion.md).

![Así era la versión de Godot](docs/captura.png)

*La versión de Godot.*

## Jugar a la versión de Godot

1. Instala [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), la versión estándar (sin .NET).
2. Descomprime `copia_godot/primal-defense-godot-2027-01-01.zip` **fuera de la carpeta del proyecto**.
3. En Godot, pulsa **Importar**, elige el `project.godot` de la carpeta descomprimida y ejecuta el juego con F5.

## Preparar tu ordenador

1. Instala [Git](https://git-scm.com/downloads) y [Node.js](https://nodejs.org) 20 o posterior.
2. Instala [Unity Hub](https://unity.com/download) y, desde él, **Unity 6000.7.1f1**. Todos tenemos que usar la misma versión.

El proyecto de Unity está en la carpeta `unity/`. Añádela en Unity Hub (**Add > Add project from disk**) y abre la escena `Assets/Escenas/Prueba.unity`. De momento solo enseña los modelos, quietos.

Para compartir cambios hace falta acceso al repositorio. `node tareas actualizar` trae lo de los demás y `node tareas guardar "qué se ha hecho"` comparte lo tuyo.

## Documentación

| Documento | Contenido |
|---|---|
| [Spec.md](Spec.md) | Reglas, aspecto y decisiones pendientes |
| [docs/valores-del-juego.md](docs/valores-del-juego.md) | Números y comportamientos sacados del código de Godot |
| [docs/estado-migracion.md](docs/estado-migracion.md) | Qué está hecho y qué falta |
| [docs/efectos-visuales.md](docs/efectos-visuales.md) | Efectos aprobados y lo que se aprendió |
| [docs/como-anadir-efectos.md](docs/como-anadir-efectos.md) | Pasos para añadir un efecto |
| [AGENTS.md](AGENTS.md) | Normas para los asistentes de IA |

## Créditos

- **Música de las partidas:** «Green Forests» y «The Great Oasis», de [Tribal Music](https://opengameart.org/node/126120), por Alexandr Zhelanov, con licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es).
- **Resto de sonidos:** autores y licencias en [sonidos/LICENCIAS.md](sonidos/LICENCIAS.md).
- **Tipografías:** Finger Paint y Averia Sans Libre, con licencia SIL Open Font License.
