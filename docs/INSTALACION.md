# Guía de instalación — Orquesta multi-agente

Guía paso a paso para montar en un equipo de trabajo la orquesta **Claude Code + Codex + Antigravity** coordinada con **claw-orchestrator (`clawo`)** y análisis de fallos con **AutoFA**, usando las reglas y hooks de este repositorio.

La guía está pensada para **Linux / Ubuntu**. Donde **macOS** o **Windows** requieran un paso distinto, se indica con una nota breve.

> **Avisos importantes antes de empezar**
> - **Cuentas personales:** cada persona usa sus propias cuentas, suscripciones o claves API (Anthropic, OpenAI y Google). No compartas tokens, claves ni el archivo `~/.openclaw/server-token`.
> - **Copia de seguridad previa:** antes de copiar reglas o editar configuraciones existentes (`~/CLAUDE.md`, `~/AGENTS.md`, `~/.claude/settings.json`), haz una copia de seguridad.
> - **No sobrescribas `~/.claude/settings.json`:** fusiona únicamente el fragmento de hooks (`ejemplos/settings-hooks.json`) dentro de tu archivo actual para no perder tus ajustes previos.
> - Los comandos marcados con **(comprobar)** no están confirmados literalmente en la documentación local consultada; verifica las opciones con `--help` en tu entorno antes de ejecutarlos.

---

## 1. Requisitos previos

Asegúrate de tener instalados y disponibles en tu `PATH`:

- **Node.js >= 22** (requisito de `@enderfga/claw-orchestrator`) y `npm`.
- **Git**, **curl** y **bash**.
- **`uv`** (gestor de entornos Python para AutoFA; `uv` puede descargar Python 3.12 automáticamente).
- **Cuentas activas** en:
  - Anthropic (Claude Code o `ANTHROPIC_API_KEY`).
  - OpenAI (Codex CLI o `OPENAI_API_KEY`).
  - Google (Antigravity CLI con inicio de sesión Google OAuth).

Comprueba las versiones base en Ubuntu/Linux:

```bash
node --version
npm --version
git --version
curl --version
```

Si te falta Node.js 22+ o `uv`, instálalos con el gestor que uses habitualmente (`nvm`, `fnm`, NodeSource, etc.) y desde la guía oficial de Astral para `uv` (`https://docs.astral.sh/uv/getting-started/installation/`):

```bash
# Instalar uv en Linux/macOS (comprobar en la guía oficial de Astral)
curl -LsSf https://astral.sh/uv/install.sh | sh
```

- **Nota macOS:** puedes usar Homebrew para `node` y `uv` (`brew install node uv`) *(comprobar)*.
- **Nota Windows:** se recomienda usar **WSL2 (Ubuntu)** para que los hooks en `bash`, permisos POSIX (`chmod`) y `clawo serve` funcionen igual que en Linux.

---

## 2. Instalar los 3 CLIs y autenticar cada cuenta

Instala cada CLI y completa su inicio de sesión con tu propia cuenta. `clawo` no gestiona credenciales: espera que cada binario ya esté autenticado.

### 2.1. Claude Code (`claude`, >= 2.1.259)

```bash
npm install -g @anthropic-ai/claude-code
```

Inicia sesión con tu cuenta:

```bash
claude /login
```

*(Alternativa por API: exporta `ANTHROPIC_API_KEY` en tu entorno de shell.)*

### 2.2. OpenAI Codex CLI (`codex`, >= 0.119)

```bash
npm install -g @openai/codex
```

Inicia sesión con tu cuenta:

```bash
codex login
```

*(Alternativa por API: exporta `OPENAI_API_KEY` en tu entorno de shell.)*

### 2.3. Antigravity CLI (`agy`)

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

Inicia sesión ejecutando `agy` una vez y completando el flujo Google OAuth en el navegador:

```bash
agy
```

- **Nota macOS:** el instalador de `agy` usa el mismo script `curl ... | bash`; si `agy` no aparece en tu terminal, abre una nueva pestaña o recarga `~/.zshrc`.
- **Nota Windows:** en WSL2 usa los mismos comandos que en Ubuntu. En Windows nativo (PowerShell), comprueba el instalador oficial de cada CLI *(comprobar)*.

---

## 3. Instalar `claw-orchestrator` (`clawo`) y arrancar `clawo serve`

Instala globalmente el paquete `@enderfga/claw-orchestrator` (esta configuración está probada con la versión **8.14.0**):

```bash
npm install -g @enderfga/claw-orchestrator
```

Esto instala los binarios `clawo`, `clawo-mcp` y `clawo-acp` en tu `PATH`.

Arranca el servidor local embebido (`127.0.0.1:18796`). Puedes dejarlo en una terminal dedicada o en segundo plano:

```bash
# En primer plano (útil la primera vez para ver logs y URL del dashboard)
clawo serve
```

O en segundo plano:

```bash
clawo serve &
```

Al arrancar, `clawo serve`:
- Escucha solo en local (`127.0.0.1:18796`). No lo expongas en `0.0.0.0` sin una capa de autenticación delante.
- Genera y guarda un token de acceso privado en `~/.openclaw/server-token` (permisos `0600`). El CLI lo lee automáticamente.
- Expone el panel web en `http://127.0.0.1:18796/dashboard` (para autenticarte en el navegador la primera vez, abre `http://127.0.0.1:18796/login?token=<token>&redirect=/dashboard`).

- **Nota Linux (segundo plano y reinicios):** si quieres mantener `clawo serve` tras cerrar la terminal (no sobrevive a reinicios del equipo), crea primero la carpeta de log y lánzalo con `nohup`:
  ```bash
  mkdir -p ~/.claw-orchestrator
  nohup clawo serve > ~/.claw-orchestrator/serve.log 2>&1 &
  ```
  Si necesitas arranque automático tras reiniciar, puedes crear un servicio de usuario `systemd` (`~/.config/systemd/user/clawo.service`) *(opcional, comprobar)*.
- **Nota macOS:** puedes usar `launchd` (`~/Library/LaunchAgents/`) o una sesión `tmux` para mantener `clawo serve` activo *(opcional, comprobar)*.

---

## 4. Registrar el servidor MCP `clawo-mcp` en Claude Code

Para que Claude Code (el director) pueda lanzar y controlar sesiones de Codex y Antigravity (`session_start`, `session_send`, `session_stop`, `engine_quota`, etc.) desde cualquier repositorio, registra `clawo-mcp` en **ámbito de usuario** (sin `--scope user`, `claude mcp add` registra solo en ámbito local del directorio actual):

```bash
claude mcp add --scope user clawo -- clawo-mcp
```

*(Si prefieres configurarlo a mano, añade la entrada `clawo` con `"command": "clawo-mcp"` bajo `"mcpServers"` en `~/.claude.json` o en el `.mcp.json` del proyecto.)*

> **Opcional (solo si también quieres usar herramientas de `clawo` desde Codex):**
> ```bash
> codex mcp add clawo -- clawo-mcp
> ```

---

## 5. Configurar los valores por defecto con `clawo config`

Los defaults de motor, modelo, esfuerzo y modo de permisos viven en `~/.claw-orchestrator/config.json` (se aplican automáticamente a cada nueva sesión sin reiniciar `clawo serve`).

Configura el perfil base del equipo:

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

Verifica que la configuración quedó guardada:

```bash
clawo config
```

---

## 6. Copiar las reglas y hooks de este repositorio

Sitúate en la raíz de tu copia local de este repositorio (`orquesta-multiagente`).

### 6.1. Copia de seguridad previa

Antes de copiar nada, guarda una copia de seguridad en un directorio fechado con permisos `700` (así repetir la instalación nunca pisa copias anteriores). Incluye también `~/.claude/hooks` si ya existe:

```bash
BACKUP_DIR="$HOME/.orquesta-backup/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
chmod 700 "$HOME/.orquesta-backup" "$BACKUP_DIR"

[ -f ~/CLAUDE.md ] && cp -a ~/CLAUDE.md "$BACKUP_DIR/CLAUDE.md"
[ -f ~/AGENTS.md ] && cp -a ~/AGENTS.md "$BACKUP_DIR/AGENTS.md"
[ -f ~/.claude/settings.json ] && cp -a ~/.claude/settings.json "$BACKUP_DIR/settings.json"
[ -d ~/.claude/hooks ] && cp -a ~/.claude/hooks "$BACKUP_DIR/hooks"
```

### 6.2. Copiar reglas globales y hooks

```bash
# Reglas del director (Claude Code) y reglas comunes (Codex y Antigravity)
cp CLAUDE.md ~/CLAUDE.md
cp AGENTS.md ~/AGENTS.md

# Hooks y reglas de colaboradores
mkdir -p ~/.claude/hooks
cp hooks/* ~/.claude/hooks/
```

*(No hace falta `chmod +x` en `aviso_autofa.sh` porque el hook lo invoca con `bash`.)*

> **Nota:** si prefieres aplicar `CLAUDE.md` solo a un proyecto concreto en lugar de forma global, cópialo en la raíz de ese repositorio en vez de en `~/CLAUDE.md`. `~/AGENTS.md` conviene mantenerlo global para que Codex y Antigravity lo lean junto al `AGENTS.md` local de cada proyecto.

### 6.3. Fusionar `ejemplos/settings-hooks.json` en `~/.claude/settings.json`

**No copies `ejemplos/settings-hooks.json` encima de `~/.claude/settings.json`**: si ya tienes ajustes en Claude Code, los perderías.

Abre ambos archivos y fusiona la sección `"hooks"` de `ejemplos/settings-hooks.json` dentro de `~/.claude/settings.json`, **conservando las entradas que ya tengas en cada evento** (añade el elemento al array existente en lugar de reemplazar el array entero):

- **`UserPromptSubmit`**: ejecuta `cat "$HOME/.claude/hooks/recordatorio_reparto.txt"` (recuerda al director las reglas de reparto y delegación en cada mensaje).
- **`SessionStart`**: ejecuta `bash "$HOME/.claude/hooks/aviso_autofa.sh"` (avisa al abrir sesión cuando toca revisión periódica con AutoFA).

Inspecciona el fragmento del repositorio antes de fusionar:

```bash
cat ejemplos/settings-hooks.json
```

Si `~/.claude/settings.json` todavía no existía, puedes inicializarlo copiando el ejemplo:

```bash
mkdir -p ~/.claude
[ ! -f ~/.claude/settings.json ] && cp ejemplos/settings-hooks.json ~/.claude/settings.json
```

Tras editar `~/.claude/settings.json`, comprueba que el JSON es válido:

```bash
python3 -m json.tool ~/.claude/settings.json > /dev/null && echo "JSON válido"
```

---

## 7. Instalar AutoFA y registrar la skill `autofa-driver`

AutoFA (`NVIDIA/AutoFA`) se usa bajo demanda para analizar lotes de trazas o evaluaciones y detectar patrones de fallo recurrentes.

### 7.1. Clonar e instalar el entorno

```bash
git clone https://github.com/NVIDIA/AutoFA.git ~/AutoFA
cd ~/AutoFA
uv sync --python 3.12 --inexact
```

> Usa siempre `--inexact` para no eliminar paquetes opcionales que instales más adelante. AutoFA no instala por defecto LibreOffice ni codecs de audio/vídeo; si en el futuro los necesitas, consulta `~/AutoFA/docs/artifact-dependencies.md`.

### 7.2. Registrar la skill `autofa-driver`

Antes de crear el enlace simbólico, comprueba si ya existe una instalación o enlace previo para no sobrescribir nada sin revisarlo:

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

Si tenías Claude Code abierto, ejecuta `/reload-skills` dentro de la sesión para que detecte la nueva skill sin reiniciar.

- **Nota Windows (sin WSL):** si los enlaces simbólicos no están habilitados, copia el directorio completo `agent-skills/autofa-driver` dentro de la carpeta de skills del agente.
- **Aviso de privacidad:** AutoFA envía las trazas seleccionadas al proveedor del modelo configurado. Limpia siempre datos personales, secretos o IPs antes de lanzar un análisis.

---

## 8. Crear la carpeta `~/.autofa/` y sus archivos de seguimiento

El director registra el cierre de cada encargo delegado en `~/.autofa/encargos.jsonl` (fuera de los repositorios) y el hook `aviso_autofa.sh` comprueba `~/.autofa/ultima_revision.txt` para avisar cada 50 encargos nuevos o 30 días.

Crea la carpeta y los archivos con permisos restringidos al usuario (los comandos no pisan `encargos.jsonl` ni `ultima_revision.txt` si ya existían de una instalación anterior):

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

---

## 9. Comprobaciones finales

Ejecuta estas comprobaciones para verificar que todo está listo.

### 9.1. Binarios y versiones

```bash
claude --version
codex --version
agy --version
clawo --version
```

**Salida esperada:** cada comando imprime su versión sin errores de `command not found` (referencia probada: `claude >= 2.1.259`, `codex >= 0.119`, `clawo 8.14.0`).

### 9.2. Servidor `clawo serve`, configuración y cuota

```bash
clawo session-list
clawo config
clawo quota
```

**Salida esperada:**
- `clawo session-list`: responde sin error de conexión (vacío o lista de sesiones activas).
- `clawo config`: muestra la ruta `~/.claw-orchestrator/config.json` junto con `defaults.engine: claude`, `engines.codex` (`gpt-6.3-astra`, `medium`) y `engines.agy` (`gemini-4-neon-medium`, `auto`).
- `clawo quota`: muestra el estado de cuota de los motores autenticados (o indica el motivo si algún motor no expone lectura de cuota).

### 9.3. Registro MCP en Claude Code

Comprueba desde fuera del repositorio (por ejemplo `~`) que el servidor quedó registrado en ámbito de usuario:

```bash
# Comprobar lista de servidores MCP registrados en ámbito de usuario (comprobar)
cd ~ && claude mcp list
```

**Salida esperada:** aparece el servidor `clawo` apuntando a `clawo-mcp` (con ámbito `user`). También puedes abrir `claude` en cualquier proyecto y ejecutar `/mcp` dentro de la sesión para confirmar que el servidor está conectado y expone las herramientas.

### 9.4. Reglas, hooks y carpeta `~/.autofa/`

```bash
ls -la ~/CLAUDE.md ~/AGENTS.md ~/.claude/hooks ~/.autofa
bash -n ~/.claude/hooks/aviso_autofa.sh
bash ~/.claude/hooks/aviso_autofa.sh
```

**Salida esperada:**
- Existen `~/CLAUDE.md`, `~/AGENTS.md` y los tres archivos en `~/.claude/hooks/` (`aviso_autofa.sh`, `recordatorio_reparto.txt`, `reglas_colaboradores.md`).
- `~/.autofa` tiene permisos `drwx------` (`700`) y `encargos.jsonl` / `ultima_revision.txt` tienen `-rw-------` (`600`).
- `bash -n` y `bash ~/.claude/hooks/aviso_autofa.sh` terminan con código `0` y sin salida (al haber 0 encargos nuevos no corresponde aviso).

### 9.5. Entorno de AutoFA y skill

```bash
cd ~/AutoFA
uv run --no-sync autofa --help
uv run --no-sync python -c "import autofa; print(autofa.__file__)"
readlink -f ~/.claude/skills/autofa-driver
ls -la ~/.claude/skills/autofa-driver/SKILL.md
```

**Salida esperada:**
- `autofa --help` imprime los subcomandos de AutoFA.
- `python -c ...` imprime una ruta dentro de `~/AutoFA/...` (confirmando que importa el clon local).
- `readlink -f` resuelve a `~/AutoFA/agent-skills/autofa-driver` y `SKILL.md` es legible.

---

## 10. Problemas frecuentes

### `command not found` para `clawo-mcp`, `claude`, `codex` o `agy`
- **Causa:** el directorio de binarios globales de `npm` o `~/.local/bin` no está en el `PATH` del entorno desde el que arranca el host MCP.
- **Solución:** comprueba las rutas con `which clawo-mcp claude codex agy`. Añade el directorio a tu `PATH` en `~/.bashrc` / `~/.zshrc` o indica el binario explícitamente con las variables `CLAUDE_BIN`, `CODEX_BIN` y `AGY_BIN` en la configuración MCP.

### Error `Port 18796 in use` al ejecutar `clawo serve`
- **Causa:** ya hay otra instancia de `clawo serve` (o un gateway de OpenClaw) escuchando en ese puerto.
- **Solución:** comprueba qué proceso lo usa:
  ```bash
  lsof -i :18796
  ```
  Si es un `clawo serve` antiguo, ciérralo o reutilízalo. También puedes arrancar en otro puerto con `clawo serve -p <puerto>` y exportar `CLAWO_API_URL=http://127.0.0.1:<puerto>`.

### `clawo` devuelve `Failed: ...` al conectar con el servidor
- **Causa:** `clawo serve` no está corriendo, o el token de `~/.openclaw/server-token` no coincide.
- **Solución:** arranca `clawo serve` y verifica que `CLAWO_API_URL` (por defecto `http://127.0.0.1:18796`) y `~/.openclaw/server-token` son accesibles por tu usuario.

### Errores `401` o de autenticación al abrir una sesión
- **Causa:** sesión caducada en uno de los CLIs o falta la variable de API en el entorno del proceso.
- **Solución:** vuelve a iniciar sesión en el CLI correspondiente (`claude /login`, `codex login` o `agy`) y verifica con `clawo quota`.

### El hook `aviso_autofa.sh` no avisa por días en macOS
- **Causa:** el script utiliza `date -d` (sintaxis GNU `coreutils`), que no existe en el `date` BSD que trae macOS por defecto. Cuando `date -d` falla, el hook deja `dias=0` y no avisa por antigüedad (solo avisará al llegar a 50 encargos nuevos).
- **Solución:** en macOS, instala GNU coreutils (`brew install coreutils`) *(comprobar)* y añade su directorio `gnubin` al `PATH` del hook, o sustituye `date -d` por `gdate -d` en `~/.claude/hooks/aviso_autofa.sh`.

### Claude Code ignora los hooks o reporta error en `settings.json`
- **Causa:** JSON mal formado tras fusionar `ejemplos/settings-hooks.json`, o ruta incorrecta hacia los archivos en `~/.claude/hooks/` (el hook se invoca con `bash`, así que no necesita permiso de ejecución).
- **Solución:** valida el JSON con `python3 -m json.tool ~/.claude/settings.json` y comprueba con `ls -la ~/.claude/hooks/` que los tres archivos existen con el nombre exacto.

### AutoFA no encuentra `uv` o hereda una configuración antigua
- **Causa:** `uv` recién instalado no está en el `PATH` de la sesión actual, o ya existía un `~/.autofa/config.toml` previo.
- **Solución:** abre una nueva terminal (o añade `~/.local/bin` al `PATH`) y revisa si existe `~/.autofa/config.toml` antes de crear una campaña nueva.
