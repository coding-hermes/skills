#!/bin/bash
# Fast-build loop — drive a project foreman tick after tick until its board is clear.
# Usage: DRIVER=<driver.md> BOARD=<tasks.jsonl> MATCH='ABC-' LOG=<loop.log> \
#          [MAX_ITERS=14] [MODEL=<lane>] [PROVIDER=<provider>] bash build-loop.sh
# The loop re-reads DRIVER every iteration (live edits apply next tick). The BOARD is
# the state: exits when zero matching rows remain open. Run detached with
# persist_on_release + heartbeat; every report names landings verified in the tree,
# never board claims. MODEL/PROVIDER defaults were the owner-granted unlimited lane
# used on the proven build (morph Kimi); override with your own owner-approved lane.
set -u
: "${DRIVER:?DRIVER required}"; : "${BOARD:?BOARD required}"; : "${MATCH:?MATCH required}"
LOG=${LOG:-./build-loop.log}
MAX_ITERS=${MAX_ITERS:-14}
MODEL=${MODEL:-morph-kimik31}
PROVIDER=${PROVIDER:-morph}
[ -f "$DRIVER" ] || { echo "DRIVER not found: $DRIVER" | tee -a "$LOG"; exit 2; }
[ -f "$BOARD" ] || { echo "BOARD not found: $BOARD" | tee -a "$LOG"; exit 2; }
echo "=== fast-build loop start $(date -Is) driver=$DRIVER board=$BOARD match=$MATCH model=$MODEL provider=$PROVIDER ===" >> "$LOG"
for i in $(seq 1 "$MAX_ITERS"); do
  LINE=$(python3 -c "
import json
rows=[json.loads(l) for l in open('$BOARD')]
open_rows=[r for r in rows if r['id'].startswith('$MATCH') and r.get('status') not in ('complete','done','failed')]
print(len(open_rows), ','.join(r['id'] for r in open_rows))")
  N=${LINE%% *}
  echo "[$(date -Is)] iter=$i open=$N (${LINE#* })" >> "$LOG"
  if [ "$N" = "0" ]; then echo "[$(date -Is)] BOARD CLEAR - loop ends" >> "$LOG"; break; fi
  hermes chat -q "$(cat "$DRIVER")" -m "$MODEL" --provider "$PROVIDER" -s coding-hermes-foreman --ignore-rules -Q >> "$LOG" 2>&1
  echo "[$(date -Is)] iter=$i tick exit=$?" >> "$LOG"
  sleep 60
done
echo "=== fast-build loop end $(date -Is) ===" >> "$LOG"
