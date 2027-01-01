# Herramientas del proyecto

`node tareas comprobar claude` (o `codex`) mira si está todo. Léelo solo si falla algo.

**NonoDevHacker trabaja con Codex y Gonzalo con Claude Code.** Cada IA toca solo su propia configuración.

- Di qué falta y para qué sirve, y **pide permiso antes de instalarlo**.
- Si un comando no aparece, mira primero si basta con abrir otra terminal.
- Si falta la sesión de Unity, la persona ejecuta `unity auth login`. Nunca pidas ni escribas contraseñas.

| Quién | Qué | Para qué | Cómo se instala en Windows |
|---|---|---|---|
| Los dos | Unity CLI | Manejar Unity con comandos | `winget install Unity.CLI` |
| Los dos | Unity 6000.7.1f1 | El motor; todos la misma versión | Desde Unity Hub |
| Los dos | Git y Node.js 20 o posterior | Compartir el trabajo | Ver `README.md` |
| Claude Code | Plugin de Unity | Guías de Unity | `claude plugin marketplace add Unity-Technologies/unity-agent-plugin` y `claude plugin install unity@unity-agent-plugin` |
| Claude Code | C# | Detectar errores en el código | `winget install --id Microsoft.DotNet.SDK.11 --exact`, `dotnet tool install --global csharp-ls --source https://api.nuget.org/v3/index.json` y `claude plugin install csharp-lsp@claude-plugins-official` |
| Codex | Skills de Unity | Guías de Unity | `unity skill install codex` |

Para los modelos se usan además Meshy, con su conexión a la IA, y Blender 5.3. El comando no los comprueba.
