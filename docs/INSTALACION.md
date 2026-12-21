# Guía de instalación — Orquesta multi-agente

> ¿Es tu primera vez con una terminal o con agentes de IA? Empieza por [docs/EMPEZAR_AQUI.md](EMPEZAR_AQUI.md): incluye un glosario sencillo, una lista con casillas paso a paso y soluciones rápidas.

Guía paso a paso para montar en tu ordenador la orquesta **Claude Code + Codex + Antigravity** coordinada con **claw-orchestrator (`clawo`)** y análisis de fallos con **AutoFA**, usando las reglas y hooks de este repositorio.

**Cómo leer esta guía según tu sistema:**
- **Linux / Ubuntu:** sigue los bloques marcados como **En Linux / Ubuntu** y los pasos comunes (no necesitas leer los de Windows).
- **Windows 11 nativo:** sigue los bloques marcados como **En Windows 11 nativo** (ejecuta bloques `powershell` en **PowerShell 5.1 o 7** y bloques `bash` en **Git Bash**) y los pasos comunes. Si un paso tiene subsección propia de Windows, usa solo esa y salta la de Linux.
- **macOS:** sigue los pasos de Linux / Ubuntu y revisa las notas específicas de macOS.

> **Avisos importantes antes de empezar**
> - **Cuentas personales (cuestan dinero):** cada persona usa sus propias cuentas, suscripciones o claves API (Claude de Anthropic, ChatGPT Plus o superior para Codex de OpenAI, y cuenta de Google para Antigravity). No compartas tokens, claves ni el archivo `~/.openclaw/server-token`.
> - **Copia de seguridad previa:** antes de copiar reglas o editar configuraciones existentes (`~/CLAUDE.md`, `~/AGENTS.md`, `~/.claude/settings.json`), haz una copia de seguridad.
> - **No sobrescribas `~/.claude/settings.json`:** fusiona únicamente el fragmento de hooks (`ejemplos/settings-hooks.json`) dentro de tu archivo actual para no perder tus ajustes previos.
> - Los comandos marcados con **(comprobar)** no están confirmados literalmente en la documentación local consultada; verifica las opciones con `--help` en tu entorno antes de ejecutarlos.

---

## 1. Requisitos previos

Antes de instalar los tres asistentes, tu ordenador necesita cuatro herramientas base disponibles en la terminal (`PATH`):

- **Node.js >= 22** y `npm`: los requieren Claude Code, Codex y `@enderfga/claw-orchestrator`.
- **Git**, **curl** y **bash**: necesarios para descargar los programas y ejecutar los avisos automáticos (hooks).
- **`uv`**: gestor de Python para instalar AutoFA (`uv` puede descargar Python 3.12 automáticamente).
- **Cuentas activas** en:
  - Anthropic (Claude Code o `ANTHROPIC_API_KEY`).
  - OpenAI (ChatGPT Plus o superior para Codex CLI, o `OPENAI_API_KEY`).
  - Google (Antigravity CLI con inicio de sesión Google OAuth).

### En Linux / Ubuntu

**Qué hace y por qué:** comprueba si ya tienes instalados Node.js, npm, Git y curl antes de continuar.

```bash
node --version
npm --version
git --version
curl --version
```

Si falta alguna herramienta:

- **Node.js LTS >= 22:** instálalo desde la página de descarga de `nodejs.org` (opción Linux) o con tu gestor habitual (`nvm`, `fnm`, NodeSource).
- **Git y curl:** instálalos con:

```bash
sudo apt update
sudo apt install -y git curl
```

- **`uv` (solo si vas a usar AutoFA):** descárgalo con el instalador oficial de Astral (`https://docs.astral.sh/uv/getting-started/installation/`):

```bash
# Instalar uv en Linux/macOS (comprobar en la guía oficial de Astral)
curl -LsSf https://astral.sh/uv/install.sh | sh
```

**Cómo saber que salió bien:** abre otra terminal nueva y repite las comprobaciones anteriores (`node --version`, `npm --version`, `git --version`, `curl --version`, y `uv --version` si instalaste AutoFA). Todos deben responder con un número de versión (`node` debe ser `v22` o superior).

- **Nota macOS:** puedes usar Homebrew para `node` y `uv` (`brew install node uv`) *(comprobar)*.

### En Windows 11 nativo

**Qué hace y por qué:** instala las herramientas base en este orden antes de instalar los asistentes:

1. **Node.js LTS >= 22:** descárgalo e instálalo desde `nodejs.org`.
2. **Git for Windows:** descárgalo e instálalo desde `git-scm.com/download/win` (obligatorio: Claude Code ejecuta los hooks con Git Bash, que incluye `bash` y GNU `date`).
3. **`uv` (solo si vas a usar AutoFA):** ejecuta en PowerShell **solo la primera orden** del bloque siguiente (la segunda con `winget` es únicamente una alternativa por si la primera falla):

```powershell
powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
# Alternativa con winget (comprobar):
winget install --id=astral-sh.uv -e
```

**Cómo saber que salió bien:** **cierra y vuelve a abrir PowerShell** antes de comprobar versiones. En la ventana nueva, `node --version` muestra `v22` o superior, `git --version` (y `uv --version` si instalaste AutoFA) imprimen su versión y puedes abrir **Git Bash** desde el menú Inicio.

*(Si prefieres un entorno Linux completo en Windows, WSL2 con Ubuntu sigue exactamente los pasos de Linux / Ubuntu.)*

---

## 2. Instalar los 3 CLIs y autenticar cada cuenta

Instala cada asistente y completa su inicio de sesión con tu propia cuenta. `clawo` no guarda tus contraseñas: espera que cada programa ya tenga sesión abierta.

### 2.1. Claude Code (`claude`, >= 2.1.259)

**Qué hace y por qué:** instala el programa de Claude Code globalmente para que sea el director de tu equipo desde cualquier carpeta. Funciona igual en Linux / Ubuntu, macOS y Windows 11 nativo.

```bash
npm install -g @anthropic-ai/claude-code
```

**Qué hace y por qué:** conecta Claude Code con tu cuenta de Anthropic abriendo el programa y lanzando `/login` dentro.

```bash
claude
# Dentro de la sesión interactiva:
/login
```

*(Alternativa por API: exporta `ANTHROPIC_API_KEY` en tu entorno de shell.)*

**Importante tras iniciar sesión:** sal de Claude escribiendo `/exit` (o cerrando esa ventana) y continúa en una **terminal normal**. Las siguientes órdenes de instalación se escriben en la terminal, no en el chat de Claude.

**Cómo saber que salió bien:** el navegador o la terminal confirman el inicio de sesión y, al escribir `/exit`, vuelves al indicador normal de tu terminal.

### 2.2. OpenAI Codex CLI (`codex`, >= 0.119)

**Qué hace y por qué:** instala Codex CLI globalmente para que actúe como primer implementador y revisor. Funciona igual en Linux / Ubuntu, macOS y Windows 11 nativo.

```bash
npm install -g @openai/codex
```

**Qué hace y por qué:** inicia sesión en tu cuenta de OpenAI (ChatGPT Plus o superior). En Windows, hazlo en una ventana de terminal normal porque puede pedir abrir el navegador o pegar un código.

```bash
codex login
```

*(Alternativa por API: exporta `OPENAI_API_KEY` en tu entorno de shell.)*

**Cómo saber que salió bien:** `codex login` confirma que la sesión se guardó correctamente sin errores.

### 2.3. Antigravity CLI (`agy`)

**Qué hace y por qué:** instala Antigravity CLI para que actúe como segundo implementador, revisor de Codex y relevo del director, y conéctalo a tu cuenta de Google.

#### En Linux / Ubuntu (y macOS)

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

Inicia sesión ejecutando `agy login` (o `agy` la primera vez) y completando el flujo Google OAuth en el navegador:

```bash
agy login
```

- **Nota macOS:** si `agy` no aparece en tu terminal tras instalarlo, abre una nueva pestaña o recarga `~/.zshrc`.

#### En Windows 11 nativo (PowerShell)

Ejecuta el instalador oficial de PowerShell (instala en `%LOCALAPPDATA%\agy\bin` y lo añade al `PATH`; abre una terminal nueva si no aparece al instante):

```powershell
irm https://antigravity.google/cli/install.ps1 | iex
```

Después ejecuta `agy login` en una ventana de terminal normal (interactiva), porque el inicio de sesión de Google pide abrir el navegador o pegar un código.

**Cómo saber que salió bien:** `agy --version` responde con la versión instalada y el inicio de sesión con Google termina sin errores.

---

## 3. Instalar `claw-orchestrator` (`clawo`) y probar `clawo serve`

**Qué hace y por qué:** instala el coordinador `@enderfga/claw-orchestrator` (esta configuración está probada con la versión **8.14.0**) para que Claude pueda abrir y controlar sesiones de Codex y Antigravity. Funciona igual en Linux / Ubuntu, macOS y Windows 11 nativo.

```bash
npm install -g @enderfga/claw-orchestrator
```

Esto instala los binarios `clawo`, `clawo-mcp` y `clawo-acp` en tu `PATH`.

**Cómo saber que salió bien:** `clawo --version` imprime el número de versión sin error de comando no encontrado.

En el uso diario **el usuario no tiene que arrancar `clawo serve`**. No requiere autoarranque del sistema (si el servidor ya corre como servicio, se reutiliza): antes de consultar cuota o delegar, el director activo comprueba `clawo session-list`; si responde, reutiliza el servidor; si el puerto lo ocupa otro servicio o falla la autenticación, informa sin lanzar otra instancia; si no responde y no hay esos errores, arranca `clawo serve` en segundo plano y espera a que `clawo session-list` responda.

Para las comprobaciones de la sección 9.2, pide al director activo que aplique el procedimiento anterior. Si instalas sin director, comprueba antes con `clawo session-list`: si el puerto lo ocupa otro servicio o falla la autenticación, no lances otra instancia; solo si no responde y no hay esos errores, ejecuta `clawo serve` en una terminal.

Al arrancar, `clawo serve`:
- Escucha solo en local (`127.0.0.1:18796`). No lo expongas en `0.0.0.0` sin una capa de autenticación delante.
- Genera y guarda un token de acceso privado en `~/.openclaw/server-token` (permisos `0600` en Linux/macOS). El CLI lo lee automáticamente.
- Expone el panel web en `http://127.0.0.1:18796/dashboard` (para autenticarte en el navegador la primera vez, abre `http://127.0.0.1:18796/login?token=<token>&redirect=/dashboard`).

---

## 4. Registrar el servidor MCP `clawo-mcp` en Claude Code

**Qué hace y por qué:** conecta Claude Code con `clawo` a nivel de usuario (`--scope user`) para que pueda lanzar sesiones de Codex y Antigravity (`session_start`, `session_send`, `session_stop`, `engine_quota`, etc.) desde cualquier carpeta, no solo desde el directorio actual.

```bash
claude mcp add --scope user clawo -- clawo-mcp
```

*(Si prefieres configurarlo a mano, añade la entrada `clawo` con `"command": "clawo-mcp"` bajo `"mcpServers"` en `~/.claude.json` o en el `.mcp.json` del proyecto.)*

> **Opcional (solo si también quieres usar herramientas de `clawo` desde Codex):**
> ```bash
> codex mcp add clawo -- clawo-mcp
> ```

**Cómo saber que salió bien:** el comando termina sin errores y `clawo` aparece luego al ejecutar `claude mcp list` (paso 9.3).

---

## 5. Configurar los valores por defecto con `clawo config`

Los defaults de motor, modelo, esfuerzo y modo de permisos viven en `~/.claw-orchestrator/config.json` (se aplican automáticamente a cada nueva sesión sin reiniciar `clawo serve`).

**Qué hace y por qué:** guarda nuestra configuración de referencia para no tener que escribir el modelo y el esfuerzo en cada encargo (sustituye los modelos si tu cuenta usa otros).

```bash
clawo config set defaults.engine claude
clawo config set engines.codex.model gpt-6.3-astra
clawo config set engines.codex.effort medium
clawo config set engines.agy.model gemini-4-neon-medium
clawo config set engines.agy.permissionMode auto
```

> **Aviso sobre `permissionMode auto` en Antigravity:** el modo `auto` permite que `agy` realice ciertas escrituras en el workspace sin pedir confirmación interactiva. Si prefieres una alternativa restrictiva que pida permiso antes de modificar archivos, usa `manual`:
> ```bash
> clawo config set engines.agy.permissionMode manual
> ```

**Qué hace y por qué:** muestra en pantalla la configuración guardada para comprobar que no hay erratas.

```bash
clawo config
```

**Cómo saber que salió bien:** ves listados `defaults.engine: claude`, `gpt-6.3-astra` (`medium`) para Codex y `gemini-4-neon-medium` (`auto` o `manual`) para Antigravity.

---

## 6. Copiar las reglas y hooks de este repositorio

Antes del paso 6.1, necesitas tener este repositorio en tu ordenador y abrir una terminal dentro de su carpeta:

- **Opción principal (con Git, ya instalado en el paso 1):** entra en la página del repositorio en GitHub. Pulsa el botón verde **Code**, selecciona **HTTPS** y copia la dirección. En la primera orden del bloque siguiente, sustituye `<URL del repositorio>` completo, incluidos los signos `<` y `>`, por la dirección que acabas de copiar. Ejecuta las dos órdenes en orden:

```bash
git clone <URL del repositorio>
cd orquesta-multiagente
```

- **Alternativa sin comandos:** en GitHub, pulsa **Code → Download ZIP** y extrae la carpeta comprimida en tu ordenador.
- **Cómo abrir una terminal en esa carpeta:** en **Windows**, haz clic derecho dentro de la carpeta → **Abrir en Terminal**; en **Ubuntu**, clic derecho dentro de la carpeta → **Abrir en una terminal**.

Comprueba que estás dentro de la carpeta que contiene `README.md`, `CLAUDE.md`, `AGENTS.md`, `hooks` y `ejemplos`. Si descargaste el ZIP, su nombre puede terminar en `-main`.

**Qué terminal usar en cada subpaso del paso 6:** en **Ubuntu / Linux**, usa tu terminal normal para todos los bloques; en **Windows 11 nativo**, ejecuta los bloques `powershell` (6.1 y 6.2) en **PowerShell** y los bloques `bash` (6.3) en **Git Bash**.

### 6.1. Copia de seguridad previa

**Qué hace y por qué:** guarda una copia de seguridad de tus reglas, enlaces y ajustes actuales en una carpeta con fecha antes de tocar nada, para que puedas deshacer cualquier cambio.

#### En Linux / Ubuntu (y macOS)

```bash
BACKUP_DIR="$HOME/.orquesta-backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
chmod 700 "$HOME/.orquesta-backup" "$BACKUP_DIR"

[ -f ~/CLAUDE.md ] && cp -pL ~/CLAUDE.md "$BACKUP_DIR/CLAUDE.md"
[ -f ~/AGENTS.md ] && cp -pL ~/AGENTS.md "$BACKUP_DIR/AGENTS.md"
[ -f ~/.codex/AGENTS.md ] && cp -pL ~/.codex/AGENTS.md "$BACKUP_DIR/codex-AGENTS.md"
[ -f ~/.gemini/config/AGENTS.md ] && cp -pL ~/.gemini/config/AGENTS.md "$BACKUP_DIR/gemini-AGENTS.md"
[ -f ~/.claude/settings.json ] && cp -a ~/.claude/settings.json "$BACKUP_DIR/settings.json"
[ -d ~/.claude/hooks ] && cp -a ~/.claude/hooks "$BACKUP_DIR/hooks"
```

#### En Windows 11 nativo (PowerShell)

```powershell
$ErrorActionPreference = 'Stop'
$BackupDir = Join-Path "$HOME\.orquesta-backup" (Get-Date -Format "yyyyMMdd-HHmmss")
New-Item -ItemType Directory -Force $BackupDir | Out-Null

if (Test-Path "$HOME\CLAUDE.md") { Copy-Item "$HOME\CLAUDE.md" "$BackupDir\CLAUDE.md" }
if (Test-Path "$HOME\AGENTS.md") { Copy-Item "$HOME\AGENTS.md" "$BackupDir\AGENTS.md" }
if (Test-Path "$HOME\.codex\AGENTS.md") { Copy-Item "$HOME\.codex\AGENTS.md" "$BackupDir\codex-AGENTS.md" }
if (Test-Path "$HOME\.gemini\config\AGENTS.md") { Copy-Item "$HOME\.gemini\config\AGENTS.md" "$BackupDir\gemini-AGENTS.md" }
if (Test-Path "$HOME\.claude\settings.json") { Copy-Item "$HOME\.claude\settings.json" "$BackupDir\settings.json" }
if (Test-Path "$HOME\.claude\hooks") { Copy-Item -Recurse "$HOME\.claude\hooks" "$BackupDir\hooks" }
```

**Cómo saber que salió bien:** el bloque termina sin mensajes de error y aparece una carpeta nueva dentro de `~/.orquesta-backup/`.

> **Si falla cualquier copia de seguridad, detén la instalación** y resuelve el error antes de continuar con el paso 6.2.

### 6.2. Copiar reglas globales, enlazar `AGENTS.md` y copiar hooks

**Qué hace y por qué:** instala las reglas del director (`~/CLAUDE.md`), el archivo maestro de reglas comunes (`~/AGENTS.md`), los enlaces para que Codex (`~/.codex/AGENTS.md`) y Antigravity (`~/.gemini/config/AGENTS.md`) lean ese mismo archivo, y los scripts de los hooks en `~/.claude/hooks/`.

> **Aviso:** este paso **sustituye** `~/CLAUDE.md`, `~/AGENTS.md` y los hooks en `~/.claude/hooks/`; si ya tenías reglas propias, fusiónalas a mano desde la copia de seguridad del paso 6.1.

#### En Linux / Ubuntu (y macOS)

```bash
# Reglas del director (Claude Code) y reglas comunes canónicas (Codex y Antigravity)
cp CLAUDE.md ~/CLAUDE.md
cp AGENTS.md ~/AGENTS.md

# Enlaces para que Codex y Antigravity lean el canónico ~/AGENTS.md
mkdir -p ~/.codex ~/.gemini/config
ln -sf ~/AGENTS.md ~/.codex/AGENTS.md
ln -sf ~/AGENTS.md ~/.gemini/config/AGENTS.md

# Hooks y reglas de colaboradores
mkdir -p ~/.claude/hooks
cp hooks/* ~/.claude/hooks/
```

*(No hace falta `chmod +x` en `aviso_autofa.sh` porque el hook lo invoca con `bash`.)*

#### En Windows 11 nativo (PowerShell)

Sin el Modo Desarrollador activado, Windows no permite crear enlaces simbólicos sin privilegios elevados; por eso aquí se usan **hardlinks** hacia `"$HOME\AGENTS.md"`:

```powershell
Copy-Item CLAUDE.md "$HOME\CLAUDE.md"
Copy-Item AGENTS.md "$HOME\AGENTS.md"

New-Item -ItemType Directory -Force "$HOME\.codex", "$HOME\.gemini\config", "$HOME\.claude\hooks" | Out-Null
if (Test-Path "$HOME\.codex\AGENTS.md") { Remove-Item "$HOME\.codex\AGENTS.md" }
if (Test-Path "$HOME\.gemini\config\AGENTS.md") { Remove-Item "$HOME\.gemini\config\AGENTS.md" }
New-Item -ItemType HardLink -Path "$HOME\.codex\AGENTS.md" -Target "$HOME\AGENTS.md"
New-Item -ItemType HardLink -Path "$HOME\.gemini\config\AGENTS.md" -Target "$HOME\AGENTS.md"

Copy-Item hooks\* "$HOME\.claude\hooks\"
```

> **Aviso sobre hardlinks en Windows:** un hardlink se rompe si un editor guarda el archivo creando uno nuevo (escribe en temporal y renombra) y las copias dejan de estar sincronizadas. Tras editar `AGENTS.md`, comprueba que siguen enlazados ejecutando (deben aparecer las tres rutas: `AGENTS.md`, `.codex\AGENTS.md` y `.gemini\config\AGENTS.md`):
> ```powershell
> fsutil hardlink list "$HOME\AGENTS.md"
> ```

**Cómo saber que salió bien:** existen `~/CLAUDE.md`, `~/AGENTS.md`, los dos enlaces y los tres archivos dentro de `~/.claude/hooks/` (en Windows, `fsutil hardlink list` muestra las tres rutas apuntando al mismo archivo).

> **Nota sobre `CLAUDE.md` por proyecto:** si prefieres aplicar `CLAUDE.md` solo a un repositorio concreto en lugar de forma global, cópialo en la raíz de ese repositorio (y no en `~/CLAUDE.md`). En ese caso, si no quieres que los hooks se disparen en el resto de proyectos, fusiona `ejemplos/settings-hooks.json` en `.claude/settings.json` dentro de ese repositorio en lugar de en `~/.claude/settings.json`. `~/AGENTS.md` conviene mantenerlo global (con sus enlaces) para que Codex y Antigravity lo lean junto al `AGENTS.md` local de cada proyecto.

### 6.3. Fusionar `ejemplos/settings-hooks.json` en `~/.claude/settings.json`

**Qué hace y por qué:** activa los dos avisos automáticos (hooks) en Claude Code sin borrar tus ajustes actuales.

**Dónde está `~` (tu carpeta personal):**
- **Windows:** abre el Explorador de archivos, escribe `%USERPROFILE%` en la barra de direcciones y pulsa `Intro` (ahí dentro verás la carpeta `.claude`).
- **Ubuntu / Linux:** abre tu carpeta personal y pulsa `Ctrl+H` para mostrar archivos y carpetas ocultos (los que empiezan por punto, como `.claude`).

**No copies `ejemplos/settings-hooks.json` encima de `~/.claude/settings.json`**: si ya tienes ajustes en Claude Code, los perderías.

Según lo que encuentres en `~/.claude/settings.json`, hay **tres casos**:

1. **El archivo no existe:** usa el comando de inicialización de abajo para crearlo a partir de `ejemplos/settings-hooks.json`.
2. **El archivo existe, pero no tiene sección `"hooks"`:** añade la sección `"hooks"` dentro de las llaves principales (ver ejemplo *ANTES* y *DESPUÉS*).
3. **El archivo existe y ya tiene `"hooks"`:** conserva las entradas que ya tengas en cada evento (`UserPromptSubmit` y `SessionStart`) y añade las nuevas dentro del array correspondiente, sin borrar las anteriores.

Ejemplo de fusión para el caso 2 (**ANTES**):

```json
{
  "theme": "dark"
}
```

Ejemplo tras añadir los hooks (**DESPUÉS**):

```json
{
  "theme": "dark",
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "cat \"$HOME/.claude/hooks/recordatorio_reparto.txt\"",
            "timeout": 5
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "bash \"$HOME/.claude/hooks/aviso_autofa.sh\"",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

Los dos eventos hacen lo siguiente:

- **`UserPromptSubmit`**: ejecuta `cat "$HOME/.claude/hooks/recordatorio_reparto.txt"` (recuerda al director las reglas de reparto y delegación en cada mensaje).
- **`SessionStart`**: ejecuta `bash "$HOME/.claude/hooks/aviso_autofa.sh"` (avisa al abrir sesión cuando toca revisión periódica con AutoFA).

**Qué hace y por qué:** muestra el contenido de `ejemplos/settings-hooks.json` para que veas exactamente qué bloque fusionar.

```bash
cat ejemplos/settings-hooks.json
```

**Qué hace y por qué:** solo si `~/.claude/settings.json` todavía no existe en tu ordenador, lo crea a partir del ejemplo.

```bash
mkdir -p ~/.claude
[ ! -f ~/.claude/settings.json ] && cp ejemplos/settings-hooks.json ~/.claude/settings.json
```

**Qué hace y por qué:** comprueba con `node` que `~/.claude/settings.json` no tiene errores de sintaxis (funciona igual en Linux, macOS y Windows PowerShell/Git Bash).

```bash
node -e "const fs = require('fs'), path = require('path'), os = require('os'); JSON.parse(fs.readFileSync(path.join(os.homedir(), '.claude', 'settings.json'), 'utf8')); console.log('JSON válido');"
```

**Cómo saber que salió bien:** el comando imprime `JSON válido` sin errores. Si da error de sintaxis, **no sigas**: recupera tu `settings.json` desde la copia de seguridad del [paso 6.1](#61-copia-de-seguridad-previa) y vuelve a intentarlo.

---

## 7. Instalar AutoFA y registrar la skill `autofa-driver`

**Este paso es opcional.** Si solo quieres utilizar los tres asistentes, pasa directamente al [paso 8](#8-crear-la-carpeta-autofa-y-sus-archivos-de-seguimiento).

AutoFA (`NVIDIA/AutoFA`) se usa bajo demanda para analizar lotes de trazas o evaluaciones y detectar patrones de fallo recurrentes.

### 7.1. Clonar e instalar el entorno

**Qué hace y por qué:** descarga AutoFA en `~/AutoFA` y prepara su entorno Python con `uv` para poder lanzar análisis de fallos repetidos cuando lo pidas. Funciona igual en Linux / Ubuntu, macOS y Windows 11 nativo (en Git Bash o PowerShell).

```bash
git clone https://github.com/NVIDIA/AutoFA.git ~/AutoFA
cd ~/AutoFA
uv sync --python 3.12 --inexact
```

> Usa siempre `--inexact` para no eliminar paquetes opcionales que instales más adelante. AutoFA no instala por defecto LibreOffice ni codecs de audio/vídeo; si en el futuro los necesitas, consulta `~/AutoFA/docs/artifact-dependencies.md`.

**Cómo saber que salió bien:** `uv sync` termina sin errores y existe la carpeta `~/AutoFA`.

### 7.2. Registrar la skill `autofa-driver`

**Qué hace y por qué:** enseña a Claude Code, Codex y Antigravity cómo manejar AutoFA cuando escribes `/autofa-driver` (o `$autofa-driver`).

#### En Linux / Ubuntu (y macOS)

Comprueba primero si ya existe una instalación anterior:

```bash
ls -la ~/.claude/skills/autofa-driver 2>/dev/null
readlink -f ~/.claude/skills/autofa-driver 2>/dev/null
```

Si no existe (o tras confirmar que quieres sustituirlo), crea el enlace simbólico para invocar la skill como `/autofa-driver` en Claude Code:

```bash
# En Claude Code
mkdir -p ~/.claude/skills
ln -s ~/AutoFA/agent-skills/autofa-driver ~/.claude/skills/autofa-driver
```

Opcionalmente, en Codex (`$autofa-driver`; comprueba primero si tu instalación usa `~/.agents/skills` o `~/.codex/skills` y si ya existe `autofa-driver`):

```bash
ls -la ~/.agents/skills/autofa-driver 2>/dev/null
readlink -f ~/.agents/skills/autofa-driver 2>/dev/null
mkdir -p ~/.agents/skills
ln -s ~/AutoFA/agent-skills/autofa-driver ~/.agents/skills/autofa-driver
```

#### En Windows 11 nativo (PowerShell)

Para **Claude Code** y **Codex**, crea **junctions** (funcionan sin Modo Desarrollador ni administrador):

```powershell
New-Item -ItemType Directory -Force "$HOME\.claude\skills", "$HOME\.agents\skills" | Out-Null
New-Item -ItemType Junction -Path "$HOME\.claude\skills\autofa-driver" -Target "$HOME\AutoFA\agent-skills\autofa-driver"
New-Item -ItemType Junction -Path "$HOME\.agents\skills\autofa-driver" -Target "$HOME\AutoFA\agent-skills\autofa-driver"
```

#### En Antigravity (`agy`) — ambos sistemas

Para **Antigravity**, **no** uses junction en `~/.agents/skills` en Windows (Antigravity no sigue junctions en esa carpeta). Tanto en Linux/macOS como en Windows 11 nativo, registra `~/AutoFA/agent-skills` en `~/.gemini/config/skills.json` (**si el archivo ya existe, fusiona el objeto dentro del array `"entries"`** en lugar de sobrescribirlo):

```json
{
  "entries": [
    {
      "path": "~/AutoFA/agent-skills"
    }
  ]
}
```

**Qué hace y por qué:** valida que `~/.gemini/config/skills.json` es JSON correcto antes de usarlo.

```bash
node -e "const fs = require('fs'), path = require('path'), os = require('os'); JSON.parse(fs.readFileSync(path.join(os.homedir(), '.gemini', 'config', 'skills.json'), 'utf8')); console.log('JSON válido');"
```

Si tenías Claude Code abierto, ejecuta `/reload-skills` dentro de la sesión para que detecte la nueva skill sin reiniciar.

**Cómo saber que salió bien:** la validación imprime `JSON válido` y los enlaces o junctions apuntan a `~/AutoFA/agent-skills/autofa-driver`.

- **Aviso de privacidad:** AutoFA envía las trazas seleccionadas al proveedor del modelo configurado. Limpia siempre datos personales, secretos o IPs antes de lanzar un análisis.

---

## 8. Crear la carpeta `~/.autofa/` y sus archivos de seguimiento

El director activo registra el cierre de cada encargo delegado en `~/.autofa/encargos.jsonl` (fuera de los repositorios) y el hook `aviso_autofa.sh` comprueba `~/.autofa/ultima_revision.txt` para avisar según la regla: **50 encargos nuevos, o 30 días desde la última revisión si hay al menos un encargo nuevo; siempre con el sí del usuario**.

**Qué hace y por qué:** crea la carpeta `~/.autofa/` y los dos archivos vacíos iniciales con permisos privados sin sobrescribir nada si ya existían. En Windows 11 nativo, ejecuta este bloque en **Git Bash**.

```bash
mkdir -p ~/.autofa
chmod 700 ~/.autofa

# touch crea el archivo si no existe y conserva su contenido si ya existe
touch ~/.autofa/encargos.jsonl
chmod 600 ~/.autofa/encargos.jsonl

# Crear ultima_revision.txt solo si no existe todavía
[ -f ~/.autofa/ultima_revision.txt ] || printf 'fecha=%s\nlineas=0\n' "$(date +%F)" > ~/.autofa/ultima_revision.txt
chmod 600 ~/.autofa/ultima_revision.txt
```

**Cómo saber que salió bien:** existen `~/.autofa/encargos.jsonl` y `~/.autofa/ultima_revision.txt` (con la fecha de hoy y `lineas=0`).

- **Nota Windows 11 nativo:** en NTFS los permisos POSIX de `chmod` son sintéticos y no modifican las ACL reales de Windows; en un equipo compartido, revisa los permisos de `%USERPROFILE%\.autofa` con `icacls` o desde las propiedades de la carpeta.

---

## 9. Comprobaciones finales

Ejecuta estas comprobaciones para verificar que todo está listo.

### 9.1. Binarios y versiones

**Qué hace y por qué:** confirma que los cuatro programas están instalados y accesibles desde la terminal.

```bash
claude --version
codex --version
agy --version
clawo --version
```

**Salida esperada:** cada comando imprime su versión sin errores de `command not found` (referencia probada: `claude >= 2.1.259`, `codex >= 0.119`, `clawo 8.14.0`).

### 9.2. Servidor `clawo serve`, configuración y cuota

**Qué hace y por qué:** verifica que el servidor de coordinación responde, que tus modelos por defecto están guardados y que cada asistente tiene sesión activa.

```bash
clawo session-list
clawo config
clawo quota
```

**Salida esperada:**
- `clawo session-list`: responde sin error de conexión (vacío o lista de sesiones activas).
- `clawo config`: muestra la ruta `~/.claw-orchestrator/config.json` junto con `defaults.engine: claude` y los valores de referencia configurados para `engines.codex` (p. ej. `gpt-6.3-astra`, `medium`) y `engines.agy` (p. ej. `gemini-4-neon-medium`, `auto`).
- `clawo quota`: muestra el estado de cuota de los motores autenticados (o indica el motivo si algún motor no expone lectura de cuota).

> **Si `clawo session-list` aún no responde:** comprueba primero que no haya un fallo de autenticación ni otro servicio ocupando el puerto `18796` (en esos casos no lances otra instancia; consulta [Problemas frecuentes](#10-problemas-frecuentes)). Si simplemente el servidor no está arrancado, abre otra terminal, ejecuta `clawo serve` y repite las comprobaciones.

### 9.3. Registro MCP en Claude Code

**Qué hace y por qué:** comprueba desde fuera del repositorio (por ejemplo `~`) que `clawo` quedó registrado en ámbito de usuario y funciona en cualquier carpeta.

#### En Linux / Ubuntu (y macOS)

```bash
# Comprobar lista de servidores MCP registrados en ámbito de usuario (comprobar)
cd ~ && claude mcp list
```

#### En Windows 11 nativo (PowerShell)

*(PowerShell 5.1 no soporta `&&`; usa `;`):*

```powershell
Set-Location $HOME; claude mcp list
```

**Salida esperada:** aparece el servidor `clawo` apuntando a `clawo-mcp` (con ámbito `user`). También puedes abrir `claude` en cualquier proyecto y ejecutar `/mcp` dentro de la sesión para confirmar que el servidor está conectado y expone las herramientas.

### 9.4. Reglas, enlaces de `AGENTS.md`, hooks y carpeta `~/.autofa/`

> **En Windows 11 nativo:** ejecuta los bloques `bash` de esta sección en **Git Bash**.

**Qué hace y por qué:** comprueba que todos los archivos de reglas, enlaces y hooks están en su sitio y que el script de AutoFA no tiene errores de sintaxis.

```bash
ls -la ~/CLAUDE.md ~/AGENTS.md ~/.codex/AGENTS.md ~/.gemini/config/AGENTS.md ~/.claude/hooks ~/.autofa
bash -n ~/.claude/hooks/aviso_autofa.sh
bash ~/.claude/hooks/aviso_autofa.sh
```

**Qué hace y por qué:** vuelve a la carpeta del proyecto (`orquesta-multiagente`, la misma del paso 6) —en **Windows**, abre **Git Bash** en esa carpeta (clic derecho → **Open Git Bash here** o navega hasta ella); en **Ubuntu**, abre una terminal allí— y pasa la batería de pruebas automáticas del hook para confirmar que avisa solo cuando corresponde.

```bash
bash tests/test_aviso_autofa.sh
```

**Salida esperada:**
- Existen `~/CLAUDE.md`, `~/AGENTS.md`, los enlaces `~/.codex/AGENTS.md` y `~/.gemini/config/AGENTS.md` apuntando al canónico, y los tres archivos en `~/.claude/hooks/` (`aviso_autofa.sh`, `recordatorio_reparto.txt`, `reglas_colaboradores.md`).
- En Linux/macOS, `~/.autofa` tiene permisos `drwx------` (`700`) y `encargos.jsonl` / `ultima_revision.txt` tienen `-rw-------` (`600`). En Windows 11 nativo (NTFS), los permisos mostrados por Git Bash son sintéticos; comprueba además los hardlinks en PowerShell con `fsutil hardlink list "$HOME\AGENTS.md"`.
- `bash -n` y `bash ~/.claude/hooks/aviso_autofa.sh` terminan con código `0` y sin salida (al haber 0 encargos nuevos no corresponde aviso).
- `bash tests/test_aviso_autofa.sh` devuelve todos los casos en `PASS` y código de salida `0` (exit 0).

### 9.5. Entorno de AutoFA y skill *(solo si completaste el paso 7)*

Si empezaste sin instalar AutoFA, **salta directamente al [paso 9.6](#96-reglas-globales-cargadas-en-cada-motor)** (manteniendo igualmente creada la carpeta `~/.autofa/` del paso 8).

**Qué hace y por qué:** confirma que AutoFA arranca desde tu clon local, que la skill `autofa-driver` es legible y que `skills.json` de Antigravity es válido.

```bash
cd ~/AutoFA
uv run --no-sync autofa --help
uv run --no-sync python -c "import autofa; print(autofa.__file__)"
readlink -f ~/.claude/skills/autofa-driver
ls -la ~/.claude/skills/autofa-driver/SKILL.md
node -e "const fs = require('fs'), path = require('path'), os = require('os'); JSON.parse(fs.readFileSync(path.join(os.homedir(), '.gemini', 'config', 'skills.json'), 'utf8')); console.log('skills.json válido');"
```

**Salida esperada:**
- `autofa --help` imprime los subcomandos de AutoFA.
- `python -c ...` imprime una ruta dentro de `~/AutoFA/...` (confirmando que importa el clon local).
- `readlink -f` resuelve a `~/AutoFA/agent-skills/autofa-driver` (en Windows nativo, comprueba el junction con `Get-Item "$HOME\.claude\skills\autofa-driver" | Select-Object LinkType, Target`) y `SKILL.md` es legible.
- `~/.gemini/config/skills.json` valida como JSON correcto y contiene `~/AutoFA/agent-skills`.

### 9.6. Reglas globales cargadas en cada motor

Abre una sesión nueva de **Codex** y otra de **Antigravity** fuera de este repositorio (por ejemplo en un directorio vacío) y, **sin pedirles que lean ningún archivo**, pregúntales qué regla del equipo limita las líneas por función o quién puede ejecutar `git push`.

**Salida esperada:** ambos motores citan las reglas de `AGENTS.md` sin leerlo manualmente (máximo 30 líneas por función; solo Claude ejecuta `git commit`/`git push`). Si alguno no las conoce, revisa los enlaces de la sección 6.2.

---

## 10. Problemas frecuentes

### `command not found` para `clawo-mcp`, `claude`, `codex` o `agy`
- **Causa:** el directorio de binarios globales de `npm` o `~/.local/bin` no está en el `PATH` del entorno desde el que arranca el host MCP.
- **Solución:** comprueba las rutas con `which clawo-mcp claude codex agy`. Añade el directorio a tu `PATH` en `~/.bashrc` / `~/.zshrc` o indica el binario explícitamente con las variables `CLAUDE_BIN`, `CODEX_BIN` y `AGY_BIN` en la configuración MCP.

### Error `Port 18796 in use` al ejecutar `clawo serve`
- **Causa:** ya hay otra instancia de `clawo serve` (o un gateway de OpenClaw) escuchando en ese puerto.
- **Solución:** comprueba qué proceso lo usa:
  ```bash
  # Linux / macOS
  lsof -i :18796
  ```
  ```powershell
  # Windows 11 nativo (PowerShell)
  Get-NetTCPConnection -LocalPort 18796
  ```
  Si `clawo session-list` responde, reutiliza la instancia existente. Si el puerto lo ocupa otro servicio o falla la autenticación, informa sin detener procesos ni lanzar otra instancia de `clawo serve`.

### `clawo` devuelve `Failed: ...` al conectar con el servidor
- **Causa:** `clawo serve` no está corriendo, el puerto lo ocupa otro servicio o el token de `~/.openclaw/server-token` falla la autenticación.
- **Solución:** comprueba `clawo session-list`. Si responde, reutiliza el servidor. Si el puerto lo ocupa otro servicio o falla la autenticación, informa y revisa el proceso en el puerto o `~/.openclaw/server-token` sin lanzar otra instancia. Si simplemente no responde y no hay esos errores, arranca `clawo serve` en segundo plano (en el uso diario lo hace el director activo) y espera a que `clawo session-list` responda.

### Errores `401` o de autenticación al abrir una sesión
- **Causa:** sesión caducada en uno de los CLIs o falta la variable de API en el entorno del proceso.
- **Solución:** vuelve a iniciar sesión en el CLI correspondiente (en Claude Code abre `claude` y ejecuta `/login`; en Codex `codex login`; en Antigravity `agy login` — en Windows haz los logins OAuth en una ventana de terminal normal) y verifica con `clawo quota`.

### El hook `aviso_autofa.sh` o su test no funcionan por días en macOS
- **Causa:** tanto `hooks/aviso_autofa.sh` como `tests/test_aviso_autofa.sh` utilizan `date -d` (sintaxis GNU `coreutils`), que no existe en el `date` BSD que trae macOS por defecto. Cuando `date -d` falla, el hook deja `dias=0` y no avisa por antigüedad (solo avisará al llegar a 50 encargos nuevos). En Windows 11 nativo, Git Bash ya incluye GNU `date`.
- **Solución:** en macOS, instala GNU coreutils (`brew install coreutils`) *(comprobar)* y añade su directorio `gnubin` al `PATH` del hook, o sustituye `date -d` por `gdate -d` en `~/.claude/hooks/aviso_autofa.sh`.

### Claude Code ignora los hooks o reporta error en `settings.json`
- **Causa:** JSON mal formado tras fusionar `ejemplos/settings-hooks.json`, falta de Git for Windows en Windows nativo, o ruta incorrecta hacia los archivos en `~/.claude/hooks/` (el hook se invoca con `bash`, así que no necesita permiso de ejecución).
- **Solución:** ejecuta el comando de validación de JSON del [paso 6.3](#63-fusionar-ejemplossettings-hooksjson-en-claudesettingsjson) y comprueba con `ls -la ~/.claude/hooks/` que los tres archivos existen con el nombre exacto.

### AutoFA no encuentra `uv` o hereda una configuración antigua
- **Causa:** `uv` recién instalado no está en el `PATH` de la sesión actual, o ya existía un `~/.autofa/config.toml` previo.
- **Solución:** abre una nueva terminal (o añade `~/.local/bin` al `PATH`) y revisa si existe `~/.autofa/config.toml` antes de crear una campaña nueva.
