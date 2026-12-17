# Cómo está montado

## La idea en una frase

Hablas **solo con Claude Code**. Claude decide qué hace él, qué manda a Codex y qué a Antigravity, les da a cada uno archivos distintos, hace que se revisen entre ellos y solo integra lo que ha pasado la revisión y las pruebas.

## Las piezas

| Pieza | Qué hace | Cómo se entera de las reglas |
|---|---|---|
| **Claude Code** | Director: conversación, plan, reparto, integración, `commit`/`push`, hardware | `~/CLAUDE.md` + hook en cada mensaje |
| **Codex CLI** | Implementador: bugs difíciles, refactors, tests | `~/AGENTS.md` + `reglas_colaboradores.md` en cada encargo |
| **Antigravity CLI (`agy`)** | Implementador: módulos nuevos, scripts, UI, docs, multimodal; relevo del director | Igual que Codex |
| **claw-orchestrator (`clawo`)** | Abre y controla sesiones de los tres motores; Claude lo usa como servidor MCP | `clawo config` (modelo, esfuerzo y permisos por motor) |
| **AutoFA** | Analiza lotes de trazas y encuentra fallos que se repiten | Registro `~/.autofa/encargos.jsonl` |

**Por qué hay dos archivos de reglas:** Claude lee `CLAUDE.md`; Codex y Antigravity leen `AGENTS.md`. Las reglas comunes están en los dos, y la regla de sincronización obliga a cambiarlos juntos.

**Por qué hay hooks:** las reglas en un archivo se olvidan en conversaciones largas. El hook `UserPromptSubmit` le vuelve a poner a Claude el resumen de director en cada mensaje. El hook `SessionStart` comprueba si toca revisar con AutoFA, y solo dice algo cuando toca.

## El flujo de una tarea

```text
1. Pides algo
2. Claude dice en UNA línea el reparto y el modelo/esfuerzo de cada uno
      ├─ si es corto o depende de la conversación → lo hace él y dice por qué
      └─ si compensa delegar ↓
3. Encargo por clawo (session_start) con la plantilla:
      Objetivo · Repo/cwd · Archivos exclusivos · Archivos de otros ·
      Interfaces · Criterios · Pruebas · Restricciones · Revisor
4. Codex y agy trabajan en paralelo, cada uno en SUS archivos
5. Entregan: qué cambiaron, qué verificaron (salida real), qué quedó sin probar
6. Revisión cruzada: Codex revisa lo de agy y al revés (lo del director también se revisa)
      el revisor reporta → el dueño del archivo corrige
7. Claude ejecuta una vez la comprobación completa de integración
8. Commit/push (solo Claude) → apunta el encargo en ~/.autofa/encargos.jsonl
9. Cierra las sesiones de clawo
```

## Reglas que evitan el caos

- **Un archivo, un dueño.** Dos agentes nunca editan el mismo archivo a la vez. Los compartidos (lockfiles, configs, docs comunes) tienen un dueño explícito.
- **Interfaces antes de paralelizar.** Si dos bloques se tocan, primero se acuerdan las firmas, tipos y formatos.
- **Quien implementa no revisa.** El revisor no corrige: reporta, y corrige el dueño.
- **Nada de «pasa» sin salida.** Si falta una herramienta de pruebas, se dice «no ejecutado», nunca «superado».
- **Hardware solo con el director y con el sí del usuario.** Cualquiera puede escribir el código; solo Claude lo ejecuta.
- **Un solo director.** Si Claude se queda sin cuota, Antigravity toma la dirección con `session_handoff` y la devuelve después; nunca hay dos a la vez.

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
- **Registro:** al cerrar cada encargo, el director añade una línea a `~/.autofa/encargos.jsonl` con `fecha`, `repo`, `agente`, `revisor`, `resumen`, `veredicto` (aceptado/cambios/rechazado), `motivo` y `aceptado_a_la_primera`. Guardar el **primer** veredicto evita que los errores corregidos después desaparezcan del análisis.
- **Revisión periódica:** cada **50 encargos nuevos o 30 días**, lo que llegue antes. El hook lo avisa y Claude lo propone; **nunca se lanza solo**. Al acabar se actualiza `~/.autofa/ultima_revision.txt`.
- **Antes de analizar:** mirar `clawo quota`, limpiar las trazas de datos personales y revisar cada detector Python antes de ejecutarlo (no corren aislados).
- **Después:** los hallazgos los valida una persona antes de cambiar las reglas.

## Ejemplo real

Para decidir el rumbo de un proyecto de robótica, Claude lanzó un `fanout` en solo lectura: Codex y Antigravity leyeron la hoja de ruta y el código y, por separado, dieron su valoración, qué recortar y los siguientes pasos. Los dos coincidieron en reducir el alcance, y Claude comprobó en el código uno de los fallos que señalaron antes de presentarlo. Coste: unos 0,20 USD y un par de minutos.

Al montar este mismo repositorio: Antigravity escribió la guía de instalación, Codex el test del hook y el director el resto. El test de Codex encontró dos fallos en el hook del director (finales de línea CRLF y fecha ausente), que el dueño corrigió antes de subir.
