# Primal Defense

Juego de estrategia y defensa en 2D, ambientado en el Paleolítico y creado con Godot. Levantas un poblado alrededor de la gran hoguera, diriges a tu tribu y resistes oleadas de dinosaurios, cada uno con su propio comportamiento.

![Una oleada de velocirraptores llega al poblado de la selva](docs/captura.png)

- **Cuatro mapas:** la selva, selva 2, el valle nevado y el volcán, este último de una versión anterior y sin mantenimiento.
- **Siete tipos de tropa,** formaciones y mando directo de los escuadrones durante el combate.
- **Murallas, puertas, torretas y trampas** en los mapas de selva.
- **Bendiciones:** tras las oleadas 3, 6 y 9 se elige una tropa, un héroe o un poder.
- **Diez oleadas y un combate final** contra Sarka, la Matriarca, en la selva, selva 2 y el valle nevado.

El proyecto está en desarrollo. Las reglas completas están en [Spec.md](Spec.md).

## Jugar

1. Instala [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), la versión estándar (sin .NET).
2. Descarga este repositorio.
3. En Godot, pulsa **Importar**, elige `project.godot` y ejecuta el juego con F5.

### Controles

| Acción | Control |
|---|---|
| Elegir un escuadrón | Clic izquierdo, o arrastrar un recuadro para elegir varios |
| Mover o atacar a un enemigo | Clic derecho |
| Avanzar atacando | Ctrl + clic derecho |
| Girar / cambiar de formación | R / F |
| Abrir el menú de construcción | B |
| Muralla / puertas / torreta (selva) | Q / E / T |
| Mover la cámara | WASD, flechas o el ratón en el borde de la pantalla |
| Acercar o alejar | Rueda del ratón |
| Ajustes y pausa | Esc |

Las teclas se pueden cambiar en **Ajustes → Controles**. Al ejecutar el juego desde Godot, F1 abre un panel de desarrollo para probar tropas, oleadas y enemigos.

## Colaborar

### Preparación

1. Instala [Git](https://git-scm.com/downloads) y [Node.js](https://nodejs.org) 20 o posterior.
2. Pide acceso al repositorio al responsable del proyecto y acepta la invitación de [GitHub](https://github.com).
3. Configura Git y descarga el proyecto:

   ```
   git config --global user.name "Tu nombre"
   git config --global user.email "TU_USUARIO@users.noreply.github.com"
   git clone https://github.com/GonzaloEsteban-Maths/color-killer.git
   ```

La primera vez que compartas un cambio, el navegador pedirá iniciar sesión en GitHub.

### Flujo de trabajo

| Comando | Qué hace |
|---|---|
| `node tareas actualizar` | Trae los cambios del equipo |
| `node tareas guardar "qué se ha hecho"` | Comparte tus cambios con el equipo |

- Actualiza antes de empezar y comparte cambios pequeños que ya hayas probado.
- No modifiques los archivos de otra persona sin avisar.
- Al proponer un cambio o informar de un error, describe qué ocurre en el juego y copia completo el mensaje de error.

Si trabajas con un asistente de IA, las normas que debe seguir están en [AGENTS.md](AGENTS.md).

### Documentación

| Documento | Contenido |
|---|---|
| [Spec.md](Spec.md) | Reglas, identidad visual y decisiones pendientes |
| [docs/efectos-visuales.md](docs/efectos-visuales.md) | Gestor de efectos y medidas de rendimiento |
| [docs/como-anadir-efectos.md](docs/como-anadir-efectos.md) | Guía para añadir un efecto |
| [juego/Valle](juego/Valle/README.md) | Prueba independiente de un guerrero en Unity, con versión para el navegador |

## Créditos

- **Música de las partidas:** «Green Forests» y «The Great Oasis», de [Tribal Music](https://opengameart.org/node/126120), por Alexandr Zhelanov, con licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.es).
- **Resto de sonidos:** autores y licencias en [sonidos/LICENCIAS.md](sonidos/LICENCIAS.md).
- **Tipografías:** Finger Paint y Averia Sans Libre, con licencia SIL Open Font License.
