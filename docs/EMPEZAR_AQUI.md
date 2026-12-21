# Empezar aquí (guía para principiantes)

Esta guía está pensada para cualquiera, incluso si **nunca has usado una terminal ni un agente de IA**. Te explica qué es esta orquesta, qué cuentas necesitas, cómo instalarla en orden y cómo se usa cada día.

> Si ya manejas la terminal y prefieres ir directo a los comandos, pasa a [docs/INSTALACION.md](INSTALACION.md). Si quieres ver el detalle técnico del flujo de trabajo, consulta [docs/COMO_FUNCIONA.md](COMO_FUNCIONA.md).

---

## 1. Qué es cada pieza (glosario rápido)

Antes de tocar nada, conviene saber qué significa cada nombre que verás en las guías:

| Pieza | Qué es, en palabras sencillas |
|---|---|
| **Terminal** | La ventana donde escribes órdenes de texto para tu ordenador (en Windows: PowerShell o Git Bash; en Linux/macOS: la app Terminal). |
| **Claude Code** | El asistente de IA de Anthropic en la terminal; aquí actúa como **director** y es el único con el que hablas. |
| **Codex** | El asistente de IA de OpenAI en la terminal; aquí trabaja como **implementador** y revisa cambios de otros. |
| **Antigravity (`agy`)** | El asistente de IA de Google en la terminal; trabaja como **segundo implementador**, revisa a Codex y puede relevar al director si a Claude le queda poca cuota. |
| **`clawo` (`claw-orchestrator`)** | El programa puente que permite a Claude abrir sesiones de Codex y Antigravity y repartirles encargos. |
| **MCP** | El «enchufe» estándar que usa Claude Code para hablar con programas externos como `clawo`. |
| **Hook** | Un pequeño aviso automático que Claude Code ejecuta solo en momentos concretos (por ejemplo, al abrir sesión o al enviar un mensaje). |
| **`CLAUDE.md` y `AGENTS.md`** | Archivos de texto con las reglas del equipo: `CLAUDE.md` las lee Claude; `AGENTS.md` las leen Codex y Antigravity. |
| **AutoFA** | Una herramienta opcional que analiza historiales de tareas pasadas para detectar fallos que se repiten en el equipo. |

---

## 2. Qué cuentas necesitas (y cuánto cuestan)

Este repositorio solo trae **reglas y avisos** (archivos de texto). Los tres asistentes se instalan aparte y cada persona usa sus **propias cuentas**:

- **Cuenta de Claude (Anthropic):** es de pago (suscripción con acceso a Claude Code, o clave API de pago por uso).
- **Cuenta de ChatGPT Plus o superior (OpenAI):** es de pago (necesaria para Codex CLI, o clave API de pago por uso).
- **Cuenta de Google:** necesaria para iniciar sesión en Antigravity CLI (`agy`).

> **Importante:** usar la orquesta consume cuota de las tres cuentas. En cualquier momento puedes pedir a Claude que revise cuánta cuota queda.

---

## 3. El setup que tenemos (resumen)

Así funciona nuestra configuración real en este equipo:

- **Quién hace qué:** tú hablas solo con **Claude**. Claude planifica, reparte archivos distintos a **Codex** y **Antigravity**, y hace que el que no escribió un bloque lo revise antes de darlo por bueno. Solo Claude guarda cambios en Git (`commit`/`push`) y toca hardware.
- **Modelos de referencia:** Codex usa `gpt-6.3-astra` con esfuerzo medio (`medium`); Antigravity usa `gemini-4-neon-medium` con permiso automático (`auto`).
- **Servidor automático:** no tienes que arrancar ningún servidor a mano; Claude comprueba si `clawo serve` está encendido y lo arranca solo cuando hace falta.
- **Reglas sincronizadas:** `~/CLAUDE.md` guía a Claude; `~/AGENTS.md` es el archivo maestro que leen Codex (`~/.codex/AGENTS.md`) y Antigravity (`~/.gemini/config/AGENTS.md`) mediante enlaces.
- **Avisos y registro:** un hook recuerda a Claude las reglas en cada mensaje, otro avisa al abrir sesión si toca revisión con AutoFA, y el director apunta cada encargo cerrado en `~/.autofa/encargos.jsonl`.

Para ver la tabla completa de qué archivo vive dónde y quién lo lee, consulta [El setup que tenemos](COMO_FUNCIONA.md#el-setup-que-tenemos).

---

## 4. Ruta de instalación paso a paso

### Antes de empezar, abre una terminal

- **En Windows:** pulsa el botón **Inicio**, escribe `PowerShell` y ábrelo.
- **En Ubuntu / Linux:** pulsa `Ctrl+Alt+T`.
- **Cómo ejecutar cada paso:** copia la orden de la guía, pégala en la terminal (en Ubuntu se pega con `Ctrl+Mayús+V`), pulsa `Intro` y espera a que termine. Si aparece un error, para y mira [Si algo falla](#6-si-algo-falla-soluciones-rápidas) o [Problemas frecuentes](INSTALACION.md#10-problemas-frecuentes).

Los comandos exactos viven en [docs/INSTALACION.md](INSTALACION.md) para que estén siempre en un solo sitio y no se desincronicen. Elige tu sistema operativo (**Linux / Ubuntu** o **Windows 11 nativo**) y sigue las casillas en orden:

- [ ] **Paso 1 — Instalar programas base** (`Node.js`, `Git` y `curl`). Instala también `uv` únicamente si quieres utilizar AutoFA.
  - *Por qué:* sin ellos no se pueden instalar los asistentes ni ejecutar los avisos.
  - *Cómo saber que salió bien:* cada comando de versión imprime un número sin decir que no existe.
  - Ir a: [Requisitos previos en Linux / Ubuntu](INSTALACION.md#en-linux--ubuntu) · [Requisitos previos en Windows 11 nativo](INSTALACION.md#en-windows-11-nativo).
- [ ] **Paso 2 — Instalar los 3 asistentes e iniciar sesión** (`claude`, `codex`, `agy`).
  - *Por qué:* cada asistente necesita estar instalado y conectado a tu cuenta antes de que `clawo` pueda coordinarlos.
  - *Cómo saber que salió bien:* cada programa completa el inicio de sesión sin errores.
  - Ir a: [Instalar los 3 CLIs y autenticar cada cuenta](INSTALACION.md#2-instalar-los-3-clis-y-autenticar-cada-cuenta).
- [ ] **Paso 3 — Instalar el coordinador (`clawo`)**.
  - *Por qué:* es el puente que abre y controla las sesiones de Codex y Antigravity.
  - *Cómo saber que salió bien:* `clawo --version` muestra el número de versión.
  - Ir a: [Instalar `claw-orchestrator` (`clawo`)](INSTALACION.md#3-instalar-claw-orchestrator-clawo-y-probar-clawo-serve).
- [ ] **Paso 4 — Conectar `clawo` con Claude Code (MCP)**.
  - *Por qué:* da a Claude la herramienta para lanzar encargos desde cualquier carpeta de tu ordenador.
  - *Cómo saber que salió bien:* `claude mcp list` muestra `clawo` en la lista.
  - Ir a: [Registrar el servidor MCP `clawo-mcp`](INSTALACION.md#4-registrar-el-servidor-mcp-clawo-mcp-en-claude-code).
- [ ] **Paso 5 — Guardar los modelos y ajustes por defecto**.
  - *Por qué:* así no hay que elegir modelo ni esfuerzo en cada encargo.
  - *Cómo saber que salió bien:* `clawo config` enseña los valores guardados.
  - Ir a: [Configurar los valores por defecto](INSTALACION.md#5-configurar-los-valores-por-defecto-con-clawo-config).
- [ ] **Paso 6 — Descargar el repositorio, hacer copia de seguridad, copiar las reglas y activar los hooks**.
  - *Por qué:* instala `CLAUDE.md`, `AGENTS.md`, sus enlaces y los dos avisos automáticos. Tras hacer copia de seguridad, **sustituye** `~/CLAUDE.md`, `~/AGENTS.md` y los hooks; si ya tenías reglas propias, fusiónalas a mano desde la copia.
  - *Cómo saber que salió bien:* la validación JSON responde `JSON válido` y los archivos existen en su sitio.
  - Ir a: [Descargar el repositorio](INSTALACION.md#6-copiar-las-reglas-y-hooks-de-este-repositorio) → [Copia de seguridad](INSTALACION.md#61-copia-de-seguridad-previa) → [Copiar reglas y enlaces](INSTALACION.md#62-copiar-reglas-globales-enlazar-agentsmd-y-copiar-hooks) → [Activar los hooks en `settings.json`](INSTALACION.md#63-fusionar-ejemplossettings-hooksjson-en-claudesettingsjson).
- [ ] **Paso 7 — Instalar AutoFA y registrar su skill** *(opcional si solo quieres empezar con los 3 asistentes; recomendado para tener el setup completo)*.
  - *Por qué:* permite revisar lotes de encargos cuando haya fallos repetidos.
  - *Cómo saber que salió bien:* `uv run --no-sync autofa --help` (desde `~/AutoFA`) muestra los comandos y `skills.json` valida como JSON correcto.
  - Ir a: [Instalar AutoFA y registrar la skill](INSTALACION.md#7-instalar-autofa-y-registrar-la-skill-autofa-driver).
- [ ] **Paso 8 — Crear la carpeta de registro `~/.autofa/`** *(haz este paso aunque hayas omitido el paso 7)*.
  - *Por qué:* ahí apunta el director los encargos cerrados para saber cuándo toca revisión.
  - *Cómo saber que salió bien:* existen `~/.autofa/encargos.jsonl` y `~/.autofa/ultima_revision.txt`.
  - Ir a: [Crear la carpeta `~/.autofa/`](INSTALACION.md#8-crear-la-carpeta-autofa-y-sus-archivos-de-seguimiento).
- [ ] **Paso 9 — Pasar las comprobaciones finales** *(si omitiste el paso 7, salta la comprobación 9.5 y pasa a la 9.6)*.
  - *Por qué:* confirma que los binarios, el servidor, los hooks y las reglas funcionan antes de empezar a trabajar.
  - *Cómo saber que salió bien:* el test del hook devuelve todos en PASS y exit 0, y Codex y Antigravity conocen las reglas del equipo sin pedirles que lean ningún archivo.
  - Ir a: [Comprobaciones finales](INSTALACION.md#9-comprobaciones-finales).

---

## 5. Cómo se usa en el día a día

En tu trabajo diario **solo abres Claude Code y hablas con él** como en un chat normal.

### Cómo iniciar tu primera conversación

1. Abre en tu ordenador la carpeta del proyecto en el que quieras trabajar.
2. Abre una terminal ahí (**Windows:** clic derecho dentro de la carpeta → **Abrir en Terminal**; **Ubuntu:** clic derecho → **Abrir en una terminal**).
3. Escribe `claude` y pulsa `Intro`.
4. Prueba con una primera petición segura que no cambie archivos, por ejemplo:

> `Explícame qué hace este proyecto y cómo está organizado. De momento no modifiques ningún archivo.`

### Ejemplo de conversación

```text
Tú:
  Añade una página de ayuda al proyecto y escribe pruebas para el formulario.

Claude:
  Reparto: Opus medio (yo dirijo e integro); Antigravity (gemini-4-neon-medium) hace la página de ayuda; Codex (gpt-6.3-astra, medio) escribe las pruebas del formulario.

  [Claude comprueba clawo, envía cada encargo en archivos separados y pide revisión cruzada]

Claude:
  Listo. Antigravity creó la página y Codex la revisó (aceptada). Codex añadió 8 pruebas y Antigravity las revisó (aceptadas). He ejecutado todas las pruebas en conjunto y pasan. ¿Quieres que haga commit?
```

### Qué verás en pantalla

- **La línea de reparto:** al empezar cada tarea, Claude te dice en una sola línea qué modelo y esfuerzo convienen, y si lo hace él solo o lo reparte.
- **Avisos de AutoFA (solo cuando toca):** al abrir sesión, si han pasado 50 encargos nuevos o 30 días con al menos uno nuevo, verás un aviso proponiendo revisar fallos repetidos. Nunca se lanza sin tu permiso.

### Qué NO tienes que hacer

- **No tienes que arrancar servidores:** Claude comprueba y arranca `clawo serve` solo cuando hace falta.
- **No tienes que copiar ni pegar reglas:** `CLAUDE.md`, `AGENTS.md` y los hooks las cargan automáticamente.
- **No tienes que abrir tres terminales ni vigilar que no se pisen:** el director asigna archivos exclusivos a cada uno y cierra sus sesiones al acabar.

---

## 6. Si algo falla (soluciones rápidas)

| Síntoma | Solución en una línea |
|---|---|
| **`clawo` dice `Failed: ...` o el servidor parece caído** | Pídele a Claude que compruebe cuota o delegue (él arranca `clawo serve` si hace falta); si otro programa ocupa el puerto `18796`, revísalo antes de abrir otra instancia. |
| **Un agente da error `401` o dice que no tiene sesión iniciada** | Abre una terminal normal y vuelve a iniciar sesión en ese programa (`claude` y `/login`, `codex login` o `agy login`). |
| **Codex o Antigravity no siguen las reglas del equipo** | Comprueba que `~/.codex/AGENTS.md` y `~/.gemini/config/AGENTS.md` apuntan a `~/AGENTS.md` (en Windows, que el hardlink no se rompió al guardar). |
| **El login de Google (`agy`) o Codex pide pegar un código y no responde** | Ejecuta `agy login` o `codex login` en una ventana de terminal normal (interactiva), no desde dentro de otro agente. |
| **Claude Code ignora los hooks o avisa de error en `settings.json`** | Valida el formato JSON de `~/.claude/settings.json` y confirma que los tres archivos están dentro de `~/.claude/hooks/`. |

Para ver los comandos de diagnóstico y más casos (incluido macOS), consulta [Problemas frecuentes](INSTALACION.md#10-problemas-frecuentes).
