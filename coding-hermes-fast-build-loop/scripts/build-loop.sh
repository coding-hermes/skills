#!/bin/bash
# Fast-build loop — drive a project foreman tick after tick until its board is clear.
# Usage: DRIVER=<driver.md> BOARD=<tasks.jsonl> MATCH='ABC-' LOG=<loop.log> \
#          [MAX_ITERS=14] [LANES='model@provider,...'] [TICK_COOLDOWN=60] \
#          bash build-loop.sh
# The loop re-reads DRIVER every iteration (live edits apply next tick). The BOARD is
# the state: exits when zero matching rows remain open. Run detached with
# persist_on_release + heartbeat; every report names landings verified in the tree,
# never board claims.
#
# Lane selection is provider-agnostic (any provider an owner grant covers):
#   LANES='model@provider,model2@provider2'  rotation list; after FAILS_BEFORE_SWAP
#                                            (default 2) consecutive failed ticks the
#                                            loop advances to the next lane, circular
#   MODEL=<model> [PROVIDER=<provider>]      single pinned lane (compat form)
#   none of the above                        Hermes default chain — no -m/--provider
# An entry without '@' pins the model on its default provider. Single tick failures
# do NOT swap (first-tick session.create races are not lane deaths); only a
# consecutive-failure streak does.
set -u
: "${DRIVER:?DRIVER required}"; : "${BOARD:?BOARD required}"; : "${MATCH:?MATCH required}"
LOG=${LOG:-./build-loop.log}
MAX_ITERS=${MAX_ITERS:-14}
TICK_COOLDOWN=${TICK_COOLDOWN:-60}
FAILS_BEFORE_SWAP=${FAILS_BEFORE_SWAP:-2}
LANES=${LANES:-}; MODEL=${MODEL:-}; PROVIDER=${PROVIDER:-}
# Pause/restore contract (owner directive 2026-11-30): any scheduler lane this rip
# paused is re-enabled when the loop ends — BOARD CLEAR, MAX_ITERS guard, abort, or
# an early error exit. The Arm step records the pause in PAUSE_MARKER (default: next
# to the DRIVER, so it survives scratch pruning); this EXIT trap restores exactly the
# lanes the rip paused. On kill -9 the trap cannot fire: the marker survives and any
# later session finishes the close with `scheduler-lane.py restore <marker>`.
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
PAUSE_MARKER=${PAUSE_MARKER:-$(cd "$(dirname "$DRIVER")" && pwd)/build-loop-paused-lanes.json}
restore_paused_lanes() {
  [ -f "$PAUSE_MARKER" ] || return 0
  echo "[$(date -Is)] rip ending - restoring paused lanes from $PAUSE_MARKER" >> "$LOG"
  if python3 "$SCRIPT_DIR/scheduler-lane.py" restore "$PAUSE_MARKER" >> "$LOG" 2>&1; then
    echo "[$(date -Is)] lane restore complete" >> "$LOG"
  else
    echo "[$(date -Is)] WARNING: lane restore FAILED - a lane is still paused; finish with: python3 $SCRIPT_DIR/scheduler-lane.py restore $PAUSE_MARKER" >> "$LOG"
  fi
}
trap restore_paused_lanes EXIT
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
echo "=== fast-build loop start $(date -Is) driver=$DRIVER board=$BOARD match=$MATCH lanes=$LANES_DESC swap_after=$FAILS_BEFORE_SWAP pause_marker=$PAUSE_MARKER ===" >> "$LOG"
for i in $(seq 1 "$MAX_ITERS"); do
  LINE=$(python3 -c "
import json
rows=[json.loads(l) for l in open('$BOARD')]
open_rows=[r for r in rows if r['id'].startswith('$MATCH') and r.get('status') not in ('complete','done','failed')]
print(len(open_rows), ','.join(r['id'] for r in open_rows))")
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
