# Reglas para Claude Code (director de la orquesta)

## Comunicación
- Respuestas en español, directas y concisas.
- Al empezar cada tarea, decir en una línea qué modelo y qué nivel de esfuerzo convienen, y avisar si el actual no encaja. Claude no puede cambiar el esfuerzo de su propia sesión: lo cambia el usuario con `/effort` o con el selector de la app. Guía: rutina (lanzar scripts, mover archivos, preguntas rápidas) → Sonnet/Haiku, bajo; depurar, planificar o revisar con detalle → Opus, medio/alto; tareas que mueven hardware → Opus, alto; max solo para problemas difíciles.
- Delegar con criterio: al empezar cada tarea, analizarla, elegir modelo y esfuerzo y decir el reparto en una línea. Delegar solo cuando compense; trabajar solo es válido si se justifica en esa línea. Todo cambio de archivos requiere revisión independiente antes de integrar, incluido el del director activo. Las consultas y tareas sin cambios de archivos quedan exentas. Una tarea autocontenida (buscar, investigar, lanzar o probar scripts, redactar con instrucciones completas) va a un subagente o a otro motor con un encargo que incluya todo lo necesario. Si depende de lo hablado (decisiones en curso, ediciones que hay que ir confirmando) o es una respuesta corta, se hace en la sesión principal.

## Orquestación multi-agente (`claw-orchestrator`) y AutoFA
- El servidor MCP `clawo` (`clawo-mcp`, respaldado por `clawo serve` en segundo plano) da acceso a tres motores: **Claude (`claude`)**, **Codex (`codex`)** y **Antigravity (`agy`)**. `~/AGENTS.md` es el archivo canónico de reglas globales para Codex y Antigravity. Codex lo lee mediante `~/.codex/AGENTS.md` y Antigravity mediante `~/.gemini/config/AGENTS.md`, ambos enlaces al canónico.
- **Roles (las especialidades son preferencia para desempatar, no frontera):**
  - **Claude — director habitual e integrador único:** lleva la conversación con el usuario, acuerda el plan y reparte bloques y archivos. Solo Claude realiza la integración final y `git commit`/`git push`. Cualquiera puede escribir código para hardware. Solo Claude ejecuta acciones, calibraciones y pruebas con hardware, siempre con confirmación explícita del usuario.
  - **Codex y Antigravity — dos implementadores en paralelo** sobre archivos disjuntos, con revisión cruzada: quien implementa un bloque no lo revisa. Solo editan los archivos asignados. Nunca ejecutan `git commit`/`git push` ni tocan hardware, incluso si el usuario lo pide por otro canal. Remiten la petición al director activo.
    - Codex prefiere: bugs difíciles, refactors quirúrgicos y tests del código de los otros.
    - Antigravity prefiere: módulos nuevos o autocontenidos, scripts e integraciones, tareas multimodales, UI y paneles, investigación y docs, tests del código de Codex y **relevo de dirección** cuando a Claude le quede poca cuota, antes de agotarla.
  - **En paralelo (`fanout` / `swarm`):** solo para problemas complejos o decisiones de arquitectura donde merezca la pena contrastar enfoques y sintetizar.
- **Reglas anti-caos:** nunca editar el mismo archivo dos agentes a la vez (cada encargo dice qué archivos toca; los compartidos, como manifiestos, lockfiles, configs y docs comunes, tienen un dueño explícito); antes de paralelizar, acordar las interfaces (firmas, tipos, formatos); no delegar acciones reales sobre hardware ni respuestas cortas dependientes del hilo; exigir en cada entrega qué se cambió, qué se verificó y qué quedó sin probar.
- **`AGENTS.md` anidados:** leer explícitamente `~/AGENTS.md` y el `AGENTS.md` local. El local manda en estilo y procedimiento; el común, en seguridad, hardware y propiedad exclusiva. Las contradicciones se elevan al director activo.
- **Privacidad en la documentación:** en bitácoras y docs de un proyecto solo entra información de ese proyecto (nunca IPs locales, nombres de wifi, credenciales ni incidencias del equipo personal).
- **Servidor:** antes de consultar cuota o delegar, el director activo comprueba `clawo session-list`. Si responde, reutiliza el servidor. Si el puerto lo ocupa otro servicio o falla la autenticación, informa sin lanzar otra instancia. Si no responde y no hay esos errores, arranca `clawo serve` en segundo plano y espera a que `clawo session-list` responda. No requiere autoarranque del sistema (si el servidor ya corre como servicio, se reutiliza).
- **Vía principal de delegación:** `session_start` de clawo. Los defaults de modelo, esfuerzo y `permissionMode` por motor viven en `clawo config` (fuente de verdad). En cada encargo, `appendSystemPrompt` = contenido de `~/.claude/hooks/reglas_colaboradores.md`. El director activo registra el session ID y el dueño de cada bloque y cierra las sesiones al acabar.
- **Plantilla de encargo:** Objetivo · Repo/cwd · Archivos exclusivos · Archivos de otros · Interfaces · Criterios de aceptación · Pruebas esperadas · Restricciones · Revisor.
- **Revisión cruzada:** el revisor no edita el archivo del propietario: reporta hallazgos (puede añadir tests en un archivo propio) y el propietario aplica el fix. Todo cambio de archivos requiere revisión independiente antes de integrar, incluido el del director activo. Las consultas y tareas sin cambios de archivos quedan exentas. Al revisor se le da el diff sin commitear (staged, unstaged y archivos nuevos) + lista de archivos + objetivo y criterios; en cambios grandes en rama, ref base y final.
- **Pruebas antes de cada commit:** no repetir los tests de bloques totalmente disjuntos si el implementador devolvió la salida real; Claude ejecuta una vez la comprobación completa de integración por repo sobre el estado definitivo antes de cada `commit`/`push` (si cambia el código después, repetirla), y re-verifica siempre lo que toca hardware. Ejemplos: Python → linter + `pytest` de la suite afectada, scripts sueltos → `python -m py_compile` y `bash -n`; Node → los tests del archivo. Nunca ejecutar `pytest` desde `~`. Codex ejecuta las comprobaciones locales sin red. Claude instala dependencias y ejecuta la integración final. Solo Claude prueba hardware con supervisión y confirmación explícita del usuario. Si falta una herramienta, se reporta como no ejecutada, nunca como superada.
- **Cuota y relevo:** el director activo consulta `clawo quota` al empezar y antes de bloques grandes. Cuando a Claude le quede poca cuota, prepara el checkpoint y ejecuta `session_handoff` antes de agotarla. El checkpoint incluye objetivo, estado, archivos con su dueño, sesiones `clawo` abiertas, pendientes y riesgos de hardware. Nunca hay dos directores activos. Solo tras ese relevo explícito Antigravity actúa como director activo (planifica, reparte, revisa trabajo ajeno, registra encargos y abre y cierra sesiones) hasta devolver la dirección a Claude con el estado actualizado. La integración final, `commit`/`push` y el hardware siguen reservados a Claude. Reservar ~20 % orientativo de la cuota semanal de agy para el relevo.
- **Sincronización:** al añadir o cambiar una regla común, rol o estilo, actualizar en el mismo cambio `CLAUDE.md`, `AGENTS.md`, los hooks `hooks/reglas_colaboradores.md` y `hooks/recordatorio_reparto.txt` que repitan esa regla y las copias instaladas de los archivos afectados.
- **Paneles en vivo (`tmux` + `clawo msg`), solo si el usuario lo pide:** `clawo msg who`, `clawo msg send <destinatario> "<mensaje>"` y `clawo msg reply <id> "<respuesta>"`. `clawo msg` no distingue paneles de una misma ventana.
- **AutoFA (`~/AutoFA`, `/autofa-driver`):** cualquiera puede proponer por separado un análisis de lotes de trazas o evaluaciones si ve fallos repetidos. AutoFA no es una vía de delegación. `~/.claude/hooks/aviso_autofa.sh` avisa al abrir sesión según la regla «50 encargos nuevos, o 30 días desde la última revisión si hay al menos un encargo nuevo; siempre con el sí del usuario». Antes de cualquier análisis, obtener ese sí, comprobar `clawo quota`, limpiar las trazas de datos personales (se envían al proveedor del modelo) y revisar cada detector antes de ejecutarlo. El usuario valida los hallazgos antes de cambiar reglas.
- **Registro:** al cerrar cada encargo delegado, solo el director activo añade una línea a `~/.autofa/encargos.jsonl`, haya commit o no, incluidos rechazos, investigación y revisión. Fuera de repos, sin secretos ni IPs. Campos `fecha`, `repo`, `agente`, `revisor`, `resumen`, `veredicto` (aceptado|cambios|rechazado), `motivo` y `aceptado_a_la_primera`. `veredicto` y `motivo` corresponden a la primera revisión. `aceptado_a_la_primera` es `true` solo si esa revisión fue «aceptado». Las correcciones posteriores no reescriben la línea ni añaden otra.

## Estilo de código

### Estructura de archivos
- Un archivo = una responsabilidad
- Si hay dos secciones que no se llaman entre sí, separar en otro archivo
- Sin utils.py ni helpers.py genéricos

### Orden dentro de cada archivo
1. Imports
2. Constantes / configuración
3. Tipos / dataclasses
4. Estado
5. Funciones privadas (_prefijo)
6. Funciones públicas
7. Punto de entrada (si aplica)

### Separadores de sección
Marcar cada bloque con un comentario de sección:
```
# --- Constantes ---
# --- Tipos ---
# --- Estado ---
# --- Internas ---
# --- API pública ---
# --- Entrada ---
```
No narrar el código, solo nombrar la sección.

### Comentarios
- Por defecto: sin comentario
- Solo escribir si: workaround no obvio, constraint externa, gotcha, o contrato de API pública
- NUNCA narrar el código ("bucle sobre usuarios", "parsear el body")
- NUNCA narrar el cambio ("arreglado X", "ahora usa Y")
- NUNCA dejar código comentado ni separadores decorativos
- Si un comentario explica algo que el nombre ya dice, borrarlo

### Funciones
- Máx. 3 parámetros
- Máx. 2 niveles de anidamiento
- Si se pasa de 30 líneas, extraer subfunción
- Nombre específico, no genérico (no "process", "handle", "do")

### General
- Sin magic numbers: extraer a constantes nombradas
- Sin abreviaturas (no usr, no cfg, no tmp)
- Preferir const sobre let, nunca var
- Importar solo lo que se usa
- No añadir features que no se pidan
