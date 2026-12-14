#!/usr/bin/env bash
set -euo pipefail

TLA_VERSION=1.7.4
TLA_SHA256=PENDING_FIRST_DOWNLOAD

root="$(cd "$(dirname "$0")/.." && pwd)"
here="$root/verification"
model="$here/pile_sync"
skill="$root/.claude/skills/verify-pile-sync/SKILL.md"
jar="$here/.tools/tla2tools-$TLA_VERSION.jar"

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  else
    shasum -a 256 "$1" | cut -d' ' -f1
  fi
}

ensure_tools() {
  command -v java >/dev/null 2>&1 || { echo "java not found: install a JDK 11 or newer" >&2; exit 3; }
  if [[ ! -f "$jar" ]]; then
    mkdir -p "$here/.tools"
    curl -fsSL -o "$jar.part" "https://github.com/tlaplus/tlaplus/releases/download/v$TLA_VERSION/tla2tools.jar"
    mv "$jar.part" "$jar"
  fi
  local actual
  actual="$(sha256_of "$jar")"
  if [[ "$actual" != "$TLA_SHA256" ]]; then
    echo "tla2tools.jar checksum mismatch: expected $TLA_SHA256, got $actual" >&2
    exit 3
  fi
}

coverage() {
  sed -n '/^```coverage$/,/^```$/p' "$skill" | sed '1d;$d'
}

report_drift() {
  local sync files changed
  sync="$(coverage | sed -n 's/^sync-commit: //p')"
  files="$(coverage | sed -n 's/^covers: //p')"
  changed="$(cd "$root" && git diff --name-only "$sync" -- $files)"
  echo "sync commit: $sync"
  if [[ -n "$changed" ]]; then
    echo "covered code changed since the sync commit (mirror it in the model before trusting a pass):"
    sed 's/^/  /' <<<"$changed"
  else
    echo "covered code unchanged since the sync commit"
  fi
}

run_tlc() {
  local cfg="$1" out="$model/$1.out"
  (cd "$model" && java -XX:+UseParallelGC -cp "../.tools/tla2tools-$TLA_VERSION.jar" tlc2.TLC \
    -workers auto -cleanup -config "$cfg.cfg" PileSync.tla >"$out" 2>&1) || true
  if grep -q "Model checking completed. No error has been found." "$out"; then
    echo pass
  elif grep -qE "^Error: (Invariant|Action property) [A-Za-z]+ is violated" "$out"; then
    echo fail
  else
    echo broken
  fi
}

summary() {
  grep -E "states generated|distinct states found|Finished in" "$model/$1.out" | sed 's/^/    /' || true
}

ensure_tools
report_drift
echo

status=0
result="$(run_tlc PileSync)"
echo "PileSync (DeskLimit, KindMatchesPile, ScatterOnlyStacked, LegalTransitions, TypeOK): $result"
summary PileSync
case "$result" in
  pass) ;;
  fail) echo "  NEW VIOLATION: read verification/pile_sync/PileSync.out"; status=1 ;;
  *) echo "  TLC did not finish: read verification/pile_sync/PileSync.out"; status=1 ;;
esac

for finding in ReorderFinding SaveScatterFinding; do
  result="$(run_tlc "$finding")"
  case "$result" in
    fail) echo "$finding: still reproduces (known finding)" ;;
    pass) echo "$finding: no longer reproduces: the finding is fixed, so move its invariant into PileSync.cfg"; status=2 ;;
    *) echo "$finding: TLC did not finish: read verification/pile_sync/$finding.out"; status=1 ;;
  esac
  summary "$finding"
done

exit "$status"
