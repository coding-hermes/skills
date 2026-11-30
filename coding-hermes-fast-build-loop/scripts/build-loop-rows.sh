#!/bin/bash
# Fast-build loop — explicit-row-list variant of scripts/build-loop.sh.
# Same loop, one change: ROWS='<ID1,ID2,...>' replaces the MATCH prefix when set.
# Use it when a rip's rows share no id prefix (e.g. a CI row + a rolling release row
# + a newly filed evidence row). Everything else is verbatim: DRIVER re-read every
# tick, BOARD is the state, exits when zero listed rows remain open, and lane
# selection is provider-agnostic (see the lane block in build-loop.sh):
#   LANES='model@provider,...' rotation | MODEL/PROVIDER single pin | none = default chain
# Usage: DRIVER=<driver.md> BOARD=<tasks.jsonl> ROWS='ID1,ID2' LOG=<loop.log> \
#          [MAX_ITERS=14] [LANES='model@provider,...'] [TICK_COOLDOWN=60] \
#          bash build-loop-rows.sh
set -u
: "${DRIVER:?DRIVER required}"; : "${BOARD:?BOARD required}"
ROWS=${ROWS:-}; MATCH=${MATCH:-}
if [ -z "$ROWS" ] && [ -z "$MATCH" ]; then echo "ROWS or MATCH required" | tee -a "${LOG:-./build-loop.log}"; exit 2; fi
LOG=${LOG:-./build-loop.log}
MAX_ITERS=${MAX_ITERS:-14}
TICK_COOLDOWN=${TICK_COOLDOWN:-60}
FAILS_BEFORE_SWAP=${FAILS_BEFORE_SWAP:-2}
LANES=${LANES:-}; MODEL=${MODEL:-}; PROVIDER=${PROVIDER:-}
if [ -n "$LANES" ]; then
  IFS=',' read -ra LANE_LIST <<< "$LANES"
elif [ -n "$MODEL" ]; then
  LANE_LIST=("${MODEL}${PROVIDER:+@$PROVIDER}")
else
  LANE_LIST=("")
fi
LANE_IDX=0; FAIL_STREAK=0
lane_entry()    { printf '%s' "${LANE_LIST[$LANE_IDX]}"; }
lane_model()    { local e; e=$(lane_entry); printf '%s' "${e%%@*}"; }
lane_provider() { local e p; e=$(lane_entry); p=${e#*@}; [ "$p" = "$e" ] && p=""; printf '%s' "$p"; }
LANES_DESC=$(printf '%s,' "${LANE_LIST[@]}"); LANES_DESC=${LANES_DESC%,}
[ -z "$LANES_DESC" ] && LANES_DESC='<default-chain>'
[ -f "$DRIVER" ] || { echo "DRIVER not found: $DRIVER" | tee -a "$LOG"; exit 2; }
[ -f "$BOARD" ] || { echo "BOARD not found: $BOARD" | tee -a "$LOG"; exit 2; }
echo "=== fast-build loop start $(date -Is) driver=$DRIVER board=$BOARD rows=${ROWS:-prefix:$MATCH} lanes=$LANES_DESC swap_after=$FAILS_BEFORE_SWAP ===" >> "$LOG"
for i in $(seq 1 "$MAX_ITERS"); do
  LINE=$(python3 -c "
import json, os
want = [x for x in os.environ.get('ROWS','').split(',') if x] if os.environ.get('ROWS') else None
rows=[json.loads(l) for l in open('$BOARD')]
def openr(r):
    if r.get('status') in ('complete','done','failed'): return False
    if want is None: return r['id'].startswith('$MATCH')
    return r['id'] in want
open_rows=[r for r in rows if openr(r)]
print(len(open_rows), ','.join(r['id'] for r in open_rows))" )
  N=${LINE%% *}
  echo "[$(date -Is)] iter=$i open=$N (${LINE#* })" >> "$LOG"
  if [ "$N" = "0" ]; then echo "[$(date -Is)] BOARD CLEAR - loop ends" >> "$LOG"; break; fi
  CUR_LANE=$(lane_entry); [ -z "$CUR_LANE" ] && CUR_LANE='<default-chain>'
  TICK_ARGS=(-q "$(cat "$DRIVER")" -s coding-hermes-foreman --ignore-rules -Q)
  LM=$(lane_model); [ -n "$LM" ] && TICK_ARGS+=(-m "$LM")
  LP=$(lane_provider); [ -n "$LP" ] && TICK_ARGS+=(--provider "$LP")
  hermes chat "${TICK_ARGS[@]}" >> "$LOG" 2>&1
  rc=$?
  echo "[$(date -Is)] iter=$i lane=$CUR_LANE tick exit=$rc" >> "$LOG"
  if [ "$rc" -ne 0 ]; then
    FAIL_STREAK=$((FAIL_STREAK+1))
    if [ "${#LANE_LIST[@]}" -gt 1 ] && [ "$FAIL_STREAK" -ge "$FAILS_BEFORE_SWAP" ]; then
      LANE_IDX=$(( (LANE_IDX+1) % ${#LANE_LIST[@]} )); FAIL_STREAK=0
      echo "[$(date -Is)] lane swap after $FAILS_BEFORE_SWAP consecutive failures -> $(lane_entry)" >> "$LOG"
    fi
  else
    FAIL_STREAK=0
  fi
  sleep "$TICK_COOLDOWN"
done
echo "=== fast-build loop end $(date -Is) ===" >> "$LOG"
