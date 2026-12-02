#!/bin/sh
set -eu
LC_ALL=C
export LC_ALL
SCRIPT_DIR=$(CDPATH= cd -P -- "$(dirname -- "$0")" && pwd)
if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "Usage: $0 INPUT.csv [RUN_DIRECTORY]" >&2
    exit 2
fi
for tool in awk sort uniq cut sed iconv shasum mktemp cmp; do
    command -v "$tool" >/dev/null 2>&1 || { echo "ERROR - required Unix command missing: $tool" >&2; exit 1; }
done
if [ ! -f "$1" ] || [ ! -r "$1" ]; then
    echo "ERROR - readable input file required: $1" >&2
    exit 1
fi
INPUT=$(CDPATH= cd -P -- "$(dirname -- "$1")" && pwd)/$(basename -- "$1")
if [ -L "$INPUT" ]; then
    echo "ERROR - supply the CSV file directly so its location can be protected" >&2
    exit 1
fi
OUTPUT_ARG=${2:-"$SCRIPT_DIR/run"}
mkdir -p -- "$(dirname -- "$OUTPUT_ARG")"
OUTPUT=$(CDPATH= cd -P -- "$(dirname -- "$OUTPUT_ARG")" && pwd)/$(basename -- "$OUTPUT_ARG")
case "$OUTPUT" in */.|*/..|/) echo "ERROR - choose a dedicated run directory" >&2; exit 1;; esac
case "$INPUT" in "$OUTPUT"|"$OUTPUT"/*) echo "ERROR - input must be outside the output directory" >&2; exit 1;; esac
if [ -L "$OUTPUT" ] || { [ -e "$OUTPUT" ] && { [ ! -d "$OUTPUT" ] || [ ! -f "$OUTPUT/.box-office-run" ]; }; }; then
    echo "ERROR - existing output must be a directory created by this workflow" >&2
    exit 1
fi
WORK=$(mktemp -d "$(dirname -- "$OUTPUT")/.box-office-work.XXXXXX")
RUN=$WORK/run
mkdir -p "$RUN/logs" "$RUN/tables" "$RUN/diagnostics"
finish() {
    status=$?
    trap - EXIT HUP INT TERM
    if [ -d "$WORK/previous" ] && [ ! -e "$OUTPUT" ]; then mv "$WORK/previous" "$OUTPUT"; fi
    if [ "$status" -ne 0 ]; then echo "ERROR - workflow failed; diagnostics retained in $WORK" >&2; fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' HUP TERM
{
    date -u '+run_started=%Y-%m-%dT%H:%M:%SZ'
    printf 'input=%s\n' "$INPUT"
    shasum -a 256 "$INPUT"
    wc -l < "$INPUT"
} > "$RUN/logs/run.log"
iconv -f UTF-8 -t UTF-8 "$INPUT" > "$WORK/input.csv" 2> "$RUN/logs/runtime.log"
awk -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/neighbors.awk" "$WORK/input.csv" > "$WORK/neighbors.tsv"
awk -v run="$RUN" -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/clean.awk" "$WORK/neighbors.tsv" "$WORK/input.csv" 2>> "$RUN/logs/runtime.log"
cut -f8 "$RUN/records.tsv" > "$WORK/years.txt"
sort "$WORK/years.txt" > "$WORK/years.sorted"
uniq -c "$WORK/years.sorted" > "$WORK/year-counts.txt"
awk 'BEGIN { print "Year,Titles" } { print $2 "," $1 }' "$WORK/year-counts.txt" > "$RUN/diagnostics/year_counts.csv"
awk -v run="$RUN" -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/expand.awk" "$RUN/records.tsv" > "$WORK/groups.tsv"
TAB=$(printf '\t')
sort -t "$TAB" -k1,1 -k2,2 -k3,3n "$WORK/groups.tsv" > "$WORK/groups.sorted.tsv"
awk -v run="$RUN" -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/aggregate.awk" "$WORK/groups.sorted.tsv"
for table in genre language; do
    sed '1d' "$RUN/tables/${table}_summary.csv" > "$WORK/body.csv"
    sort -t, -k3,3nr -k1,1 "$WORK/body.csv" > "$WORK/body.sorted.csv"
    sed -n '1p' "$RUN/tables/${table}_summary.csv" > "$WORK/table.csv"
    cat "$WORK/body.sorted.csv" >> "$WORK/table.csv"
    mv "$WORK/table.csv" "$RUN/tables/${table}_summary.csv"
done
sort -t "$TAB" -k3,3nr -k14,14n "$RUN/records.tsv" > "$WORK/gross.sorted.tsv"
awk -F "$TAB" -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/top.awk" "$WORK/gross.sorted.tsv" > "$RUN/tables/top_10_worldwide.csv"
if [ -f "$SCRIPT_DIR/report-template.md" ]; then
    awk -v run="$RUN" -f "$SCRIPT_DIR/scripts/csv.awk" -f "$SCRIPT_DIR/scripts/report.awk" "$RUN/run_summary.txt" "$SCRIPT_DIR/report-template.md" > "$RUN/report.md"
    awk -f "$SCRIPT_DIR/scripts/text.awk" "$RUN/report.md" > "$RUN/report.txt"
fi
{
    printf 'BOX OFFICE ANALYSIS\n\nQuality summary\n'
    cat "$RUN/run_summary.txt"
    for table in yearly genre language rating_band top_10_worldwide; do
        case "$table" in top_10_worldwide) filename=$table;; *) filename=${table}_summary;; esac
        printf '\n%s\n' "$table"
        cat "$RUN/tables/$filename.csv"
    done
    if [ -f "$RUN/report.txt" ]; then
        printf '\nMethods, interpretation, and limitations appear in report.txt and report.md.\n'
    fi
} > "$RUN/analysis.txt"
iconv -f UTF-8 -t UTF-8 "$INPUT" > "$WORK/input-check.csv" 2>> "$RUN/logs/runtime.log"
cmp -s "$WORK/input.csv" "$WORK/input-check.csv" || { echo 'ERROR - input changed during the run' >&2; exit 1; }
date -u '+run_completed=%Y-%m-%dT%H:%M:%SZ' >> "$RUN/logs/run.log"
printf 'Study Sprint box office Unix workflow\n' > "$RUN/.box-office-run"
if [ -d "$OUTPUT" ]; then mv "$OUTPUT" "$WORK/previous"; fi
mv "$RUN" "$OUTPUT"
find "$WORK" -type f -delete
find "$WORK" -depth -type d -empty -delete
printf 'Completed. Outputs are in %s\n' "$OUTPUT"
