#!/usr/bin/env bash
#
# work-queue.sh — work outputs/reverify-queue.md with headless Claude Code, one page per run.
#
# Why: the weekly job only listed the pages whose sources changed; nobody worked the list, so the
# maintenance branches piled up unmerged. Each page gets one `claude -p` run that sees the diff of
# its changed sources and edits only that page. A page is ticked only when its run exits 0, so a
# failed or offline run is retried next week.
#
# Usage: ./scripts/work-queue.sh <base-ref>     (base-ref: the commit the sources are diffed against)
# Env:   QUEUE_MODEL (default sonnet), QUEUE_JOBS (pages in parallel, default 4),
#        QUEUE_LIMIT (max pages this run, default all)
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1
BASE="${1:?usage: work-queue.sh <base-ref>}"
Q=outputs/reverify-queue.md
MODEL="${QUEUE_MODEL:-sonnet}"
TODAY=$(date +%F)
command -v claude >/dev/null || { echo "work-queue: claude is not on PATH; queue left as is"; exit 0; }

run_agent() {  # prompt on stdin
  CLAUDE_CODE_DISABLE_ADVISOR_TOOL=1 claude -p --model "$MODEL" --permission-mode acceptEdits --allowedTools Read Edit Grep Glob \
    --no-session-persistence >/dev/null
}
tick() {  # mark every open item that mentions $1 as done
  python3 - "$Q" "$1" <<'PY'
import sys
q, key = sys.argv[1], sys.argv[2]
lines = open(q, encoding="utf-8").read().split("\n")
open(q, "w", encoding="utf-8").write("\n".join(
    l.replace("- [ ]", "- [x]", 1) if l.startswith("- [ ]") and f"`{key}`" in l else l for l in lines))
PY
}

verify_page() {
  local page=$1 SRCS DIFF
  mapfile -t SRCS < <(grep -F -- "- [ ] \`$page\`" "$Q" | grep -oE 'cites `[^`]+`' | sed -E 's/cites `(.*)`/\1/' | sort -u)
  DIFF=$(git diff "$BASE" -- "${SRCS[@]}" | grep -vE '^[-+]<!-- SOURCE:' | head -c 150000)
  {
    echo "Re-verify ONE wiki page against its changed sources. Edit only $page; do not touch any other file."
    echo "Sources that changed: ${SRCS[*]}"
    echo
    echo "For every change in the diff below, check whether $page states the affected fact. Fix what is now"
    echo "wrong, add a new fact only if this page owns the topic, and remove what the source no longer says."
    echo "Follow the rules in CLAUDE.md: current facts only (no 'changed' or 'previously' notes), and every"
    echo "env var, slash command and CLI flag must appear in raw/. Read the full source file when the diff is"
    echo "not enough context. Then set updated and last_verified in the frontmatter to $TODAY. If nothing on"
    echo "the page is affected, change only last_verified. The log entry is already written; reply with one line."
    echo
    if [ -n "$DIFF" ]; then echo "Diff of the sources since the last verified snapshot:"; echo "$DIFF"
    else echo "No diff is available (the sources are not tracked in git, or the item was carried over): compare the page with the full source files."; fi
  } | run_agent
}

# Pages are independent (each run edits one page), so several run at once. Ticks are written
# afterwards from one process, also when the run is interrupted.
mapfile -t PAGES < <(grep '^- \[ \] `wiki/' "$Q" | sed -E 's/^- \[ \] `([^`]+)`.*/\1/' | sort -u | head -n "${QUEUE_LIMIT:-100000}")
done_n=0; fail_n=0; OK=$(mktemp)
tick_done() { while IFS= read -r page; do tick "$page"; done < "$OK"; : > "$OK"; }
trap 'tick_done; rm -f "$OK"' EXIT
for page in "${PAGES[@]}"; do
  [ -f "$page" ] || { echo "$page" >> "$OK"; continue; }
  while [ "$(jobs -rp | wc -l)" -ge "${QUEUE_JOBS:-4}" ]; do wait -n; done
  { verify_page "$page" && { echo "$page" >> "$OK"; echo "  ok   $page"; } || echo "  FAIL $page"; } &
done
wait
done_n=$(wc -l < "$OK"); fail_n=$(( ${#PAGES[@]} - done_n )); tick_done

# New changelog files: one run each, across the pages that own the changed features.
while IFS= read -r f; do
  [ -n "$f" ] || continue
  {
    echo "Ingest the new Claude Code changelog file $f into the wiki. Follow the Ingest workflow and rules in"
    echo "CLAUDE.md: put each new fact on the one page that owns the feature, update wiki/reference/whats-new.md,"
    echo "state current facts only, and set updated and last_verified to $TODAY on each page you change. Add the"
    echo "file to that page's sources. Do not create pages and do not edit raw/. The log entry is already written;"
    echo "reply with one line."
  } | run_agent && { tick "$f"; done_n=$((done_n+1)); echo "  ok   $f"; } || { fail_n=$((fail_n+1)); echo "  FAIL $f"; }
done < <(grep '^- \[ \] ingest `' "$Q" | sed -E 's/^- \[ \] ingest `([^`]+)`.*/\1/' | sort -u)

echo "work-queue: $done_n done, $fail_n failed, $(grep -c '^- \[ \]' "$Q") left"
