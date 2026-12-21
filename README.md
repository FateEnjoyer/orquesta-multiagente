# Orquesta multi-agente: Claude Code + Codex + Antigravity

Este proyecto convierte tres asistentes de programación con IA (**Claude Code**, **Codex** y **Antigravity**) en un equipo coordinado: **tú hablas solo con Claude**, que planifica, reparte trabajo en archivos separados y hace que los demás se revisen entre sí antes de integrar nada.

Aquí no hay una aplicación que descargar e instalar como un programa único: son las **reglas de trabajo (archivos Markdown)**, dos avisos automáticos (**hooks**) y las guías para conectar los tres asistentes en tu ordenador mediante [claw-orchestrator](https://www.npmjs.com/package/@enderfga/claw-orchestrator) (`clawo`) y revisar fallos repetidos con [AutoFA](https://github.com/NVIDIA/AutoFA).

## Por dónde empiezo

- **Si es tu primera vez con una terminal o con agentes de IA:** lee [docs/EMPEZAR_AQUI.md](docs/EMPEZAR_AQUI.md) (glosario sencillo, ruta guiada con casillas, ejemplo de uso diario y soluciones rápidas).
- **Si quieres entender el flujo y el setup que tenemos:** lee [docs/COMO_FUNCIONA.md](docs/COMO_FUNCIONA.md) (5 minutos).
- **Si ya manejas la terminal y vas directo a instalar:** sigue [docs/INSTALACION.md](docs/INSTALACION.md) paso a paso.

## Qué cuentas hacen falta (cuestan dinero)

Cada persona instala los programas por separado con sus **propias cuentas** y paga su consumo:

- **Claude (Anthropic):** plan de pago con acceso a Claude Code (o clave API de Anthropic).
- **ChatGPT Plus o superior (OpenAI):** necesario para usar Codex CLI (o clave API de OpenAI).
- **Cuenta de Google:** necesaria para iniciar sesión en Antigravity CLI (`agy`).

La orquesta gasta cuota de las tres cuentas; el comando `clawo quota` enseña cuánto queda.

```text
                 tú
                  │  conversación
                  ▼
        ┌───────────────────┐
        │  Claude Code      │  director: planifica, reparte, integra,
        │  (CLAUDE.md)      │  hace commit/push y toca el hardware
        └─────────┬─────────┘
                  │ clawo (MCP): session_start / fanout
         ┌────────┴────────┐
         ▼                 ▼
   ┌──────────┐      ┌──────────────┐
   │  Codex   │◄────►│ Antigravity  │   implementan sobre archivos
   │(AGENTS.md│revisa│ (AGENTS.md)  │   distintos y se revisan
   └──────────┘ cruz.└──────────────┘   en cruzado
                  │
                  ▼
     ~/.autofa/encargos.jsonl ──► AutoFA (50 encargos nuevos o 30 días con alguno nuevo)
```

## Qué hay aquí

| Archivo | Para qué | Dónde se instala |
|---|---|---|
| `CLAUDE.md` | Reglas del director: reparto, delegación, revisión, pruebas, estilo de código | `~/CLAUDE.md` |
| `AGENTS.md` | Las mismas reglas comunes, para Codex y Antigravity | `~/AGENTS.md` (enlazado desde `~/.codex/AGENTS.md` y `~/.gemini/config/AGENTS.md`) |
| `hooks/recordatorio_reparto.txt` | Recordatorio que Claude recibe en cada mensaje | `~/.claude/hooks/` |
| `hooks/reglas_colaboradores.md` | Instrucciones que el director pega a Codex y agy en cada encargo | `~/.claude/hooks/` |
| `hooks/aviso_autofa.sh` | Al abrir sesión, avisa si toca la revisión con AutoFA (si no, calla) | `~/.claude/hooks/` |
| `ejemplos/settings-hooks.json` | Fragmento para **fusionar** en `~/.claude/settings.json` | — |
| `tests/test_aviso_autofa.sh` | Batería de pruebas del aviso | — |
| `docs/EMPEZAR_AQUI.md` | Guía para principiantes: glosario, ruta con casillas, uso diario y fallos típicos | — |
| `docs/COMO_FUNCIONA.md` | Cómo está montado, el setup que tenemos y cómo es un día de trabajo | — |
| `docs/INSTALACION.md` | Instalación detallada paso a paso (Linux/Ubuntu y Windows 11 nativo) | — |

## Avisos

- **Adapta las reglas a tu equipo:** los modelos, el idioma, el estilo de código y la regla de hardware de `CLAUDE.md` y `AGENTS.md` son nuestra configuración de referencia, no valores obligatorios.
- **No sobrescribas tu `~/.claude/settings.json`**: fusiona el fragmento de `ejemplos/settings-hooks.json` y haz antes una copia de seguridad.
- **AutoFA envía las trazas al proveedor del modelo** que configures. Limpia los datos personales y los secretos antes de analizar.
- `hooks/aviso_autofa.sh` y `tests/test_aviso_autofa.sh` usan `date -d` (GNU). En macOS hace falta `coreutils` (`gdate`) o adaptar esa línea; en Windows 11 nativo funciona con Git for Windows (Git Bash). Consulta [Problemas frecuentes](docs/INSTALACION.md#10-problemas-frecuentes) en la guía de instalación.
- Para comprobar el hook con su batería de pruebas (todos en PASS y exit 0), sigue [la sección de comprobación de reglas y hooks](docs/INSTALACION.md#94-reglas-enlaces-de-agentsmd-hooks-y-carpeta-autofa).
