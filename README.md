# Orquesta multi-agente: Claude Code + Codex + Antigravity

Configuración para trabajar con tres agentes de programación como un equipo: **Claude Code dirige**, **Codex y Antigravity implementan en paralelo** y se revisan entre ellos. Los coordina [claw-orchestrator](https://www.npmjs.com/package/@enderfga/claw-orchestrator) (`clawo`). [AutoFA](https://github.com/NVIDIA/AutoFA) se usa de vez en cuando para encontrar los fallos que se repiten en el equipo.

Este repositorio no tiene código de aplicación: son **reglas (Markdown) + dos hooks + una plantilla de configuración**. Los programas se instalan aparte, cada uno con la cuenta de cada persona.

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
     ~/.autofa/encargos.jsonl ──► AutoFA (revisión cada 50 encargos o 30 días)
```

## Qué hay aquí

| Archivo | Para qué | Dónde se instala |
|---|---|---|
| `CLAUDE.md` | Reglas del director: reparto, delegación, revisión, pruebas, estilo de código | `~/CLAUDE.md` |
| `AGENTS.md` | Las mismas reglas comunes, para Codex y Antigravity | `~/AGENTS.md` |
| `hooks/recordatorio_reparto.txt` | Recordatorio que Claude recibe en cada mensaje | `~/.claude/hooks/` |
| `hooks/reglas_colaboradores.md` | Instrucciones que el director pega a Codex y agy en cada encargo | `~/.claude/hooks/` |
| `hooks/aviso_autofa.sh` | Al abrir sesión, avisa si toca la revisión con AutoFA (si no, calla) | `~/.claude/hooks/` |
| `ejemplos/settings-hooks.json` | Fragmento para **fusionar** en `~/.claude/settings.json` | — |
| `tests/test_aviso_autofa.sh` | Test del aviso (12 casos) | — |
| `docs/INSTALACION.md` | Instalación paso a paso | — |
| `docs/COMO_FUNCIONA.md` | Cómo está montado y cómo es un día de trabajo | — |

## Empezar

1. Lee [docs/COMO_FUNCIONA.md](docs/COMO_FUNCIONA.md) (5 minutos) para entender el flujo.
2. Sigue [docs/INSTALACION.md](docs/INSTALACION.md) paso a paso.
3. Adapta `CLAUDE.md` y `AGENTS.md` a tu equipo: los modelos, el idioma, el estilo de código y la regla de hardware son nuestros valores, no obligatorios.

## Avisos

- **Cada persona usa sus propias cuentas** de Claude, ChatGPT/Codex y Google/Antigravity. La orquesta gasta cuota de las tres; `clawo quota` la enseña.
- **No sobrescribas tu `~/.claude/settings.json`**: fusiona el fragmento de `ejemplos/` y haz antes una copia de seguridad.
- **AutoFA envía las trazas al proveedor del modelo** que configures. Limpia los datos personales y los secretos antes de analizar.
- `aviso_autofa.sh` usa `date -d` (GNU). En macOS hace falta `coreutils` (`gdate`) o adaptar esa línea; consulta *Problemas frecuentes* en la guía.

## Comprobar el hook

```bash
bash tests/test_aviso_autofa.sh   # 12 PASS, exit 0
```
