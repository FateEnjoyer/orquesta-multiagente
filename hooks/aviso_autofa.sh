#!/usr/bin/env bash
# Hook SessionStart: avisa solo cuando toca la revisión periódica con AutoFA.

# --- Constantes ---
CARPETA_AUTOFA="$HOME/.autofa"
REGISTRO="$CARPETA_AUTOFA/encargos.jsonl"
ULTIMA_REVISION="$CARPETA_AUTOFA/ultima_revision.txt"
UMBRAL_ENCARGOS=50
UMBRAL_DIAS=30
SEGUNDOS_POR_DIA=86400

# --- Internas ---
_leer_campo() {
    sed -n "s/^$1=//p" "$ULTIMA_REVISION" 2>/dev/null | head -1 | tr -d '\r[:space:]'
}

# --- Entrada ---
[ -f "$REGISTRO" ] || exit 0

total=$(grep -c '[^[:space:]]' "$REGISTRO")
revisadas=$(_leer_campo lineas)
fecha=$(_leer_campo fecha)
[[ "$revisadas" =~ ^[0-9]+$ ]] || revisadas=0
nuevos=$(( total - 10#$revisadas ))
dias=0
if [ -n "$fecha" ] && segundos_fecha=$(date -d "$fecha" +%s 2>/dev/null); then
    dias=$(( ($(date +%s) - segundos_fecha) / SEGUNDOS_POR_DIA ))
    (( dias >= 0 )) || dias=0
fi

[ "$nuevos" -gt 0 ] || exit 0
if [ "$nuevos" -ge "$UMBRAL_ENCARGOS" ] || [ "$dias" -ge "$UMBRAL_DIAS" ]; then
    echo "AVISO AUTOFA: toca revisión periódica ($nuevos encargos nuevos, $dias días desde la última, el ${fecha:-nunca})."
    echo "Proponla al usuario en una línea al empezar (no la lances sin su sí). Al acabarla, actualiza $ULTIMA_REVISION con fecha=AAAA-MM-DD y lineas=$total."
fi
exit 0
