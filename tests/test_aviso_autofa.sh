#!/usr/bin/env bash
set -euo pipefail

# --- Constantes ---
export TZ=UTC0
DIRECTORIO_TEST=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly HOOK="$DIRECTORIO_TEST/../hooks/aviso_autofa.sh"
HOME=$(mktemp -d)
export HOME
trap 'rm -rf -- "$HOME"' EXIT
readonly CARPETA="$HOME/.autofa"
readonly REGISTRO="$CARPETA/encargos.jsonl"
readonly REVISION="$CARPETA/ultima_revision.txt"
readonly SALIDA="$HOME/salida"
readonly ERRORES="$HOME/errores"
readonly REVISADAS=50
readonly UMBRAL=50
readonly TOTAL_CON_CERO_INICIAL=55
readonly REVISADAS_CON_CERO_INICIAL=08
HOY=$(date +%F)
DENTRO_DE_DOS_DIAS=$(date -d '2 days' +%F)
HACE_VEINTINUEVE_DIAS=$(date -d '29 days ago' +%F)
HACE_TREINTA_DIAS=$(date -d '30 days ago' +%F)
HACE_CUARENTA_Y_SEIS_DIAS=$(date -d '46 days ago' +%F)

# --- Internas ---
escribir_registro() {
    local cantidad=$1 indice
    for ((indice = 0; indice < cantidad; indice++)); do
        printf '{}\n'
    done > "$REGISTRO"
}

preparar_revision() {
    local nuevos=$1 fecha=$2 final=${3:-$'\n'}
    escribir_registro "$((REVISADAS + nuevos))"
    printf 'fecha=%s%slineas=%s%s' "$fecha" "$final" "$REVISADAS" "$final" > "$REVISION"
}

comprobar() {
    local caso=$1 esperado=$2 estado=0 resultado=inesperado
    bash "$HOOK" > "$SALIDA" 2> "$ERRORES" || estado=$?
    if [[ ! -s "$SALIDA" ]]; then
        resultado=silencio
    elif grep -q "^AVISO AUTOFA.*${3:-}" "$SALIDA"; then
        resultado=aviso
    fi
    if [[ $estado == 0 && $resultado == "$esperado" && ! -s "$ERRORES" ]]; then
        printf 'PASS %s\n' "$caso"
        return
    fi
    printf 'FAIL %s (esperado=%s, obtenido=%s, exit=%s)\n' "$caso" "$esperado" "$resultado" "$estado"
    cat "$ERRORES" >&2
    fallos=1
}

# --- Entrada ---
fallos=0
comprobar 'sin carpeta' silencio
mkdir "$CARPETA"
escribir_registro 0
comprobar 'registro vacío' silencio

preparar_revision 0 "$HACE_CUARENTA_Y_SEIS_DIAS"
comprobar 'sin nuevos tras 46 días' silencio
printf '\r\n' >> "$REGISTRO"
comprobar 'línea vacía CRLF tras 46 días' silencio
preparar_revision 5 "$HOY"
comprobar '5 nuevos recientes' silencio
preparar_revision "$((UMBRAL - 1))" "$HOY"
comprobar '49 nuevos recientes' silencio
preparar_revision "$UMBRAL" "$HOY"
comprobar '50 nuevos' aviso
preparar_revision "$UMBRAL" "$DENTRO_DE_DOS_DIAS"
comprobar '50 nuevos con fecha futura' aviso ', 0 días desde la última'
preparar_revision 1 "$HACE_VEINTINUEVE_DIAS"
comprobar '1 nuevo tras 29 días' silencio
preparar_revision 1 "$HACE_TREINTA_DIAS"
comprobar '1 nuevo tras 30 días' aviso
preparar_revision 2 "$HACE_TREINTA_DIAS"
comprobar '2 nuevos tras 30 días' aviso
preparar_revision 2 "$HACE_CUARENTA_Y_SEIS_DIAS"
comprobar '2 nuevos tras 46 días' aviso
escribir_registro "$TOTAL_CON_CERO_INICIAL"
printf 'fecha=%s\nlineas=%s\n' "$HOY" "$REVISADAS_CON_CERO_INICIAL" > "$REVISION"
comprobar 'lineas=08 con 55 registros hoy' silencio

rm -- "$REVISION"
escribir_registro 5
comprobar 'revisión ausente con 5 encargos' silencio
escribir_registro "$UMBRAL"
comprobar 'revisión ausente con 50 encargos' aviso
preparar_revision 2 "$HACE_CUARENTA_Y_SEIS_DIAS" $'\r\n'
comprobar 'revisión CRLF con 2 nuevos tras 46 días' aviso
preparar_revision 5 '2025-02-30'
comprobar 'fecha inválida con 5 nuevos' silencio
exit "$fallos"
