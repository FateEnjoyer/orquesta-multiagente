# Cómo está montado

> ¿Es tu primera vez con una terminal o con agentes de IA? Empieza por [docs/EMPEZAR_AQUI.md](EMPEZAR_AQUI.md) para ver un glosario sencillo y la ruta guiada paso a paso.

## La idea en una frase

Hablas **solo con Claude Code**. Claude decide qué hace él, qué manda a Codex y qué a Antigravity, les da a cada uno archivos distintos, hace que se revisen entre ellos y solo integra lo que ha pasado la revisión y las pruebas.

## El setup que tenemos

Esta es la configuración real que usamos en el equipo (puedes adaptar modelos, idioma o estilo en tus copias):

- **Reparto de papeles:** **Claude Code** dirige, integra y es el único que hace `git commit`/`git push` o toca hardware; **Codex** y **Antigravity** implementan en paralelo sobre archivos distintos y se revisan entre sí.
- **Modelos y permisos de referencia (en `clawo config`):**
  - Motor por defecto: `claude`.
  - **Codex:** modelo `gpt-6.3-astra`, esfuerzo medio (`medium`).
  - **Antigravity (`agy`):** modelo `gemini-4-neon-medium`, permiso automático (`auto`).
- **Servidor bajo demanda:** No requiere autoarranque del sistema (si el servidor ya corre como servicio, se reutiliza); el director comprueba `clawo session-list` y arranca `clawo serve` en segundo plano solo cuando hace falta.
- **Reglas y avisos:** `~/CLAUDE.md` guía al director; `~/AGENTS.md` es el archivo maestro que leen Codex y Antigravity mediante enlaces; dos hooks automáticos recuerdan las reglas en cada mensaje (`UserPromptSubmit`) y avisan al abrir sesión si toca revisión con AutoFA (`SessionStart`).
- **Registro de encargos:** al cerrar cada encargo delegado, el director activo añade una línea a `~/.autofa/encargos.jsonl`.

### Qué archivo vive dónde y quién lo lee

| Ubicación | Qué contiene | Quién lo lee o escribe |
|---|---|---|
| `~/CLAUDE.md` | Reglas del director (reparto, delegación, pruebas, estilo) | Lo lee **Claude Code** |
| `~/AGENTS.md` | Archivo maestro de reglas comunes para los implementadores | Enlazado por **Codex** y **Antigravity** |
| `~/.codex/AGENTS.md` | Enlace (symlink en Linux/macOS, hardlink en Windows) a `~/AGENTS.md` | Lo lee **Codex CLI** |
| `~/.gemini/config/AGENTS.md` | Enlace (symlink en Linux/macOS, hardlink en Windows) a `~/AGENTS.md` | Lo lee **Antigravity CLI (`agy`)** |
| `~/.claude/hooks/recordatorio_reparto.txt` | Resumen de reglas del director | Lo lee **Claude Code** en cada mensaje (`UserPromptSubmit`) |
| `~/.claude/hooks/reglas_colaboradores.md` | Reglas de colaborador para encargos delegados | El director lo pasa a **Codex** y **Antigravity** en cada encargo |
| `~/.claude/hooks/aviso_autofa.sh` | Comprueba si toca revisión periódica con AutoFA | Lo ejecuta **Claude Code** al abrir sesión (`SessionStart`) |
| `~/.claude/settings.json` | Configuración de Claude Code con los dos hooks activados | Lo lee **Claude Code** |
| `~/.claw-orchestrator/config.json` | Modelos, esfuerzo y permisos por motor (`clawo config`) | Lo lee **`clawo`** al abrir cada sesión |
| `~/.openclaw/server-token` | Clave privada local de `clawo serve` | Lo crea y lee **`clawo`** automáticamente |
| `~/.autofa/encargos.jsonl` | Historial de encargos cerrados (una línea JSON por encargo) | Lo escribe solo el **director activo**; lo leen `aviso_autofa.sh` y **AutoFA** |
| `~/.autofa/ultima_revision.txt` | Fecha y número de líneas de la última revisión con AutoFA | Lo lee `aviso_autofa.sh`; se actualiza al terminar una revisión |
| `~/AutoFA/` y skills (`~/.claude/skills/autofa-driver`, `~/.agents/skills/autofa-driver`, `~/.gemini/config/skills.json`) | Herramienta AutoFA y su skill `/autofa-driver` | Los agentes cuando el usuario aprueba un análisis con **AutoFA** |

## Las piezas

| Pieza | Qué hace | Cómo se entera de las reglas |
|---|---|---|
| **Claude Code** | Director habitual e integrador único: conversación, plan, reparto, integración, `commit`/`push`, hardware | `~/CLAUDE.md` + hook en cada mensaje |
| **Codex CLI** | Implementador: bugs difíciles, refactors, tests | `~/AGENTS.md` (vía `~/.codex/AGENTS.md`) + `reglas_colaboradores.md` en cada encargo |
| **Antigravity CLI (`agy`)** | Implementador: módulos nuevos, scripts, UI, docs, multimodal; relevo del director | `~/AGENTS.md` (vía `~/.gemini/config/AGENTS.md`) + `reglas_colaboradores.md` en cada encargo |
| **claw-orchestrator (`clawo`)** | Abre y controla sesiones de los tres motores; el director activo lo gestiona bajo demanda (ver *Servidor bajo demanda*) | `clawo config` (modelo, esfuerzo y permisos por motor) |
| **AutoFA** | Analiza lotes de trazas y encuentra fallos que se repiten | Registro `~/.autofa/encargos.jsonl` |

**Por qué hay dos archivos de reglas:** Claude lee `~/CLAUDE.md`; Codex y Antigravity leen el canónico `~/AGENTS.md` mediante sus enlaces (`~/.codex/AGENTS.md` y `~/.gemini/config/AGENTS.md`). Las reglas comunes están en los dos. Al modificar una regla común, se actualizan en el mismo cambio `CLAUDE.md`, `AGENTS.md`, los hooks que repitan esa regla y las copias instaladas de los archivos afectados.

**Por qué hay hooks:** las reglas en un archivo se olvidan en conversaciones largas. El hook `UserPromptSubmit` le vuelve a poner a Claude el resumen de director en cada mensaje. El hook `SessionStart` comprueba si toca revisar con AutoFA, y solo dice algo cuando toca.

## El flujo de una tarea

```text
1. Pides algo
2. El director activo (normalmente Claude) dice en UNA línea el reparto y el modelo/esfuerzo
      ├─ si es corto o depende de la conversación → lo hace él y dice por qué
      └─ si compensa delegar ↓
3. Comprueba el servidor (ver *Servidor bajo demanda*) y lanza el encargo por clawo
   (session_start) con la plantilla:
      Objetivo · Repo/cwd · Archivos exclusivos · Archivos de otros ·
      Interfaces · Criterios · Pruebas · Restricciones · Revisor
4. Codex y agy trabajan en paralelo, cada uno en SUS archivos
5. Entregan: qué cambiaron, qué verificaron (salida real), qué quedó sin probar
6. Revisión cruzada: todo cambio de archivos pasa revisión independiente antes de integrar
   (incluido el del director activo; consultas sin cambios quedan exentas)
      el revisor reporta → el dueño del archivo corrige
7. Claude ejecuta una vez la comprobación completa de integración
8. `git commit`/`git push` cuando corresponda (solo Claude)
9. El director activo apunta el encargo en ~/.autofa/encargos.jsonl (haya commit o no)
10. El director activo cierra las sesiones de clawo
```

## Reglas que evitan el caos

- **Un archivo, un dueño.** Dos agentes nunca editan el mismo archivo a la vez. Los compartidos (lockfiles, configs, docs comunes) tienen un dueño explícito.
- **Interfaces antes de paralelizar.** Si dos bloques se tocan, primero se acuerdan las firmas, tipos y formatos.
- **Quien implementa no revisa.** Todo cambio de archivos requiere revisión independiente antes de integrar, incluido el del director activo (las consultas y tareas sin cambios de archivos quedan exentas). El revisor no corrige: reporta, y corrige el dueño.
- **Nada de «pasa» sin salida.** Si falta una herramienta de pruebas, se dice «no ejecutado», nunca «superado».
- **Hardware y Git solo con Claude.** Cualquiera puede escribir código para hardware; solo Claude ejecuta acciones, calibraciones y pruebas con hardware (siempre con confirmación explícita del usuario) y solo Claude hace `git commit`/`git push`. Los implementadores nunca.
- **Un solo director activo.** Normalmente es Claude. Cuando a Claude le quede poca cuota, prepara el checkpoint y ejecuta `session_handoff` antes de agotarla: Antigravity actúa entonces como director activo (planifica, reparte, revisa, registra `encargos.jsonl` y abre/cierra sesiones) hasta devolver el relevo; integración final, `commit`/`push` y hardware siguen reservados a Claude. En relevo, Antigravity usa el CLI `clawo` desde su terminal (no tiene el MCP registrado), y en Windows su sandbox puede pedir aprobación para `127.0.0.1:18796` y `~/.autofa/encargos.jsonl`.
- **Servidor bajo demanda.** No requiere autoarranque del sistema (si el servidor ya corre como servicio, se reutiliza). El usuario no tiene que arrancar `clawo serve`: antes de consultar cuota o delegar, el director activo comprueba `clawo session-list`; si responde, reutiliza el servidor; si el puerto lo ocupa otro servicio o falla la autenticación, informa sin lanzar otra instancia; si no responde y no hay esos errores, arranca `clawo serve` en segundo plano y espera a que `clawo session-list` responda.

## Cuándo se delega y cuándo no

| Situación | Quién |
|---|---|
| Pregunta corta, decisión en curso, ediciones que se van confirmando | Claude solo |
| Tarea autocontenida (investigar, script nuevo, docs, tests) | Codex o agy con encargo |
| Dos bloques independientes | Codex y agy en paralelo, archivos disjuntos |
| Decisión de arquitectura o dirección del proyecto | `fanout`: los dos opinan en solo lectura y Claude sintetiza |
| Movimientos o calibraciones de hardware | Claude, con confirmación |

## AutoFA: herramienta disponible y revisión periódica

- **Bajo demanda:** cualquiera puede proponerla cuando haya un **lote** de trazas o evaluaciones (no para una tarea suelta).
- **Registro:** al cerrar cada encargo delegado, solo el director activo añade una línea a `~/.autofa/encargos.jsonl`, haya commit o no (incluidos encargos rechazados, de investigación y de revisión), con `fecha`, `repo`, `agente`, `revisor`, `resumen`, `veredicto` (aceptado/cambios/rechazado), `motivo` y `aceptado_a_la_primera`. `veredicto` y `motivo` corresponden a la **primera** revisión, y `aceptado_a_la_primera` es `true` solo si esa revisión fue `aceptado`; las correcciones posteriores no reescriben la línea ni añaden otra.
- **Revisión periódica:** **50 encargos nuevos, o 30 días desde la última revisión si hay al menos un encargo nuevo; siempre con el sí del usuario**. El hook lo avisa y el director activo lo propone; **nunca se lanza solo**. Al acabar se actualiza `~/.autofa/ultima_revision.txt`.
- **Antes de cualquier análisis:** obtener el sí explícito del usuario, comprobar `clawo quota`, limpiar las trazas de datos personales y secretos y revisar cada detector antes de ejecutarlo. AutoFA se propone por separado y no es una vía de delegación.
- **Después:** el usuario valida los hallazgos antes de cambiar las reglas.

## Ejemplo real

Para decidir el rumbo de un proyecto de robótica, Claude lanzó un `fanout` en solo lectura: Codex y Antigravity leyeron la hoja de ruta y el código y, por separado, dieron su valoración, qué recortar y los siguientes pasos. Los dos coincidieron en reducir el alcance, y Claude comprobó en el código uno de los fallos que señalaron antes de presentarlo. Coste: unos 0,20 USD y un par de minutos.

Al montar este mismo repositorio: Antigravity escribió la guía de instalación, Codex el test del hook y el director el resto. El test de Codex encontró dos fallos en el hook del director (finales de línea CRLF y fecha ausente), que el dueño corrigió antes de subir.
