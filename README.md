# Color Killer

Eres una bola blanca en un mundo de balas de colores. **Las balas de tu color no te hacen daño.**

- **Ritmo**: esquiva patrones que siguen la música.
- **Survivor**: sobrevive a las oleadas mientras disparas solo. Con el color del enemigo haces el doble de daño.

Arrastra para moverte. Un toque corto, u otro dedo, cambia de color. En el PC: flechas y espacio.

## Preparar tu ordenador (una sola vez)

1. Instala [Git](https://git-scm.com/downloads) y [Node.js](https://nodejs.org) (versión LTS). Todo "siguiente".
2. Crea una cuenta en [GitHub](https://github.com), dile tu usuario al arquitecto y acepta la invitación que te llegará por correo.
3. Abre una terminal y ejecuta, con tu nombre y tu usuario de GitHub:

   ```
   git config --global user.name "Tu nombre"
   git config --global user.email "TU_USUARIO@users.noreply.github.com"
   git clone https://github.com/GonzaloEsteban-Maths/color-killer.git
   ```

4. Abre la carpeta `color-killer` con tu IA. Ella lee sola las normas del proyecto (`AGENTS.md`).

La primera vez que compartas algo se abrirá el navegador para entrar en GitHub.

## El día a día

Puedes pedírselo a tu IA con estas palabras o escribirlo tú en la terminal:

| Dile a tu IA | Comando | Qué hace |
|---|---|---|
| "actualiza" | `node tareas actualizar` | Trae lo que han hecho los demás |
| "abre el juego" | `node tareas jugar` | Lo abre en el PC y en el móvil (misma wifi) |
| "guarda" | `node tareas guardar "enemigo nuevo"` | Comprueba que funciona y lo comparte |

**Tres normas:** actualiza antes de empezar, guarda cada vez que algo funcione y no toques los archivos de otra persona sin avisar.

## Cómo pedir las cosas

Una idea cada vez, diciendo qué se ve y qué se siente:

> Crea un enemigo nuevo para survivor que se llame Bomba. Es lento y, cuando está cerca, se para un segundo y dispara 8 balas en círculo. Que salga a partir del segundo 30. Dame el enlace para probarlo solo.

Si algo no te gusta, cuéntale lo que ves ("va demasiado rápido", "no da tiempo a esquivar") en vez de cómo arreglarlo. Si sale una caja roja de error, cópiasela entera.
