#!/usr/bin/env bash
# Je Aufstellung ein eigenes Godot-Profil. Argument 4 begrenzt die Parallelität.
# Optional folgt --eigen zur Messung mit dem unveränderten Eigen-Profil.
set -eu
gd=${1:?Godot-Pfad fehlt}
project=${2:?Konvertiertes Projekt fehlt}
mkdir -p "${3:?Ausgabeverzeichnis fehlt}"
out=$(cd "$3" && pwd)
base=$(cd "$(dirname "$0")" && pwd)
variant=${5:-}
if [[ -n "$variant" && "$variant" != --eigen ]]; then
    echo "Unbekannte Variante $variant" >&2
    exit 2
fi
export gd project out base variant

for mode in field solo; do
    for course in 0 1 2 3 4 5 6; do
        for skill in 0 1 2 3; do
            echo "$mode $course $skill"
        done
    done
done | xargs -P "${4:-1}" -n 3 bash -eu -c '
    key=$1$2$3
    export XDG_DATA_HOME="$out/profiles/$key"
    "$gd" --headless --path "$project" --fixed-fps 120 --script "$base/feld.gd" \
        -- "$2" "$3" "$1" "$out/$key.csv" $variant >"$out/$key.log" 2>&1 || {
        echo "Fehler in $out/$key.log" >&2
        exit 1
    }
    echo "$key"
' runde

python3 "$base/auswertung.py" "$out" --csv "$out/Runden.csv"
