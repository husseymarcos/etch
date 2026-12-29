#!/usr/bin/env bash
# Reproducible Etch benchmarks.
#
#   ./bench.sh                 in-process benches + CLI timings (median of 7)
#   ETCH_BIN=/path/to/etch ./bench.sh   reuse an existing binary
#   RUNS=15 ./bench.sh         more CLI samples per document
#
# Needs: blood 0.0.22 on PATH. CLI timings write PDFs to a temp dir and
# clean up; nothing in the repo is modified. Numbers vary with machine
# load; compare medians, not single runs.

set -euo pipefail
cd "$(dirname "$0")"

RUNS="${RUNS:-7}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

BIN="${ETCH_BIN:-}"
if [ -z "$BIN" ]; then
  BIN="$TMP/etch"
  echo "building release binary -> $BIN"
  blood build --release -o "$BIN"
fi

echo
echo "== blood bench (in-process: parse, plan, flow, wrap) =="
blood bench

echo
echo "== etch CLI end-to-end (median of $RUNS runs) =="
printf '%-28s %12s %10s %10s\n' "document" "median" "pages" "pdf bytes"
for doc in examples/proposal.json examples/statement.json examples/quote.json examples/stress.json; do
  out="$TMP/$(basename "$doc" .json).pdf"
  times="$TMP/times.txt"
  : > "$times"
  for _ in $(seq 1 "$RUNS"); do
    start="$(date +%s%N)"
    "$BIN" "$doc" -o "$out" 2>/dev/null
    end="$(date +%s%N)"
    echo $(( (end - start) / 1000000 )) >> "$times"
  done
  median="$(sort -n "$times" | sed -n "$(( (RUNS + 1) / 2 ))p")"
  pages="$(grep -a -o '/Count [0-9]*' "$out" | head -1 | awk '{print $2}')"
  size="$(stat -c %s "$out")"
  printf '%-28s %8s ms %10s %10s\n' "$doc" "$median" "$pages" "$size"
done

if [ -x /usr/bin/time ]; then
  echo
  echo "== peak RSS (statement, 60-row table) =="
  /usr/bin/time -v "$BIN" examples/statement.json -o "$TMP/statement.pdf" 2>&1 \
    | grep -E 'Maximum resident|Elapsed' || true
fi
