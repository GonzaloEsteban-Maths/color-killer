# Tower defense del Paleolítico

Juego de ordenador en 2D, de tipo tower defense, ambientado en el Paleolítico y creado con Godot. Las decisiones están en [Spec.md](Spec.md).

Tambi?n puedes ver la [prueba guerrero unity](juego/Valle/README.md) con cuatro guerreros, capturas y una versi?n para el navegador.

## Preparar tu ordenador (una sola vez)

1. Instala [Git](https://git-scm.com/downloads) y [Node.js](https://nodejs.org) (versión LTS). Todo "siguiente".
   Instala también [Godot 4.8](https://godotengine.org/download/archive/4.8-stable/), la versión normal (sin .NET).
2. Crea una cuenta en [GitHub](https://github.com), dile tu usuario al arquitecto y acepta la invitación que te llegará por correo.
3. Abre una terminal y ejecuta, con tu nombre y tu usuario de GitHub:

   ```
   git config --global user.name "Tu nombre"
   git config --global user.email "TU_USUARIO@users.noreply.github.com"
   git clone https://github.com/GonzaloEsteban-Maths/color-killer.git
   ```

4. Abre la carpeta `color-killer` con tu IA. Ella lee sola las normas del proyecto (`AGENTS.md`).

Para probar el juego, abre Godot, pulsa "Importar", elige el archivo `project.godot` de la carpeta y dale a F5.

**Modo desarrollador:** con el juego abierto, pulsa F1 para probar tropas, cartas, oleadas y enemigos sin jugar la partida entera. Solo sale al jugar desde Godot.

La primera vez que compartas algo se abrirá el navegador para entrar en GitHub.

## El día a día

Puedes pedírselo a tu IA con estas palabras o escribirlo tú en la terminal:

| Dile a tu IA | Comando | Qué hace |
|---|---|---|
| "actualiza" | `node tareas actualizar` | Trae lo que han hecho los demás |
| "guarda" | `node tareas guardar "enemigo nuevo"` | Lo comparte con todos |

**Tres normas:** actualiza antes de empezar, guarda cada vez que algo funcione y no toques los archivos de otra persona sin avisar.

## Cómo pedir las cosas

Una idea cada vez, diciendo qué se ve y qué se siente:

> Quiero un enemigo nuevo que sea lento pero aguante muchos golpes. Enséñame cómo queda.

Si algo no te gusta, cuéntale lo que ves ("va demasiado rápido", "no da tiempo a reaccionar") en vez de cómo arreglarlo. Si sale un error, cópiaselo entero.
