#!/bin/sh

OPENCLAW_BIN="${OPENCLAW_BIN:-openclaw}"
OPENCLAW_PROFILE="${OPENCLAW_PROFILE:-}"
OPENCLAW_TIMEOUT_MS="${OPENCLAW_TIMEOUT_MS:-120000}"
DATE_BIN="${DATE_BIN:-date}"

die() { printf '%s\n' "$*" >&2; exit 1; }

run_openclaw() {
  if [ -n "$OPENCLAW_PROFILE" ]; then
    "$OPENCLAW_BIN" --profile "$OPENCLAW_PROFILE" status --usage --json --timeout "$OPENCLAW_TIMEOUT_MS"
  else
    "$OPENCLAW_BIN" status --usage --json --timeout "$OPENCLAW_TIMEOUT_MS"
  fi
}

to_human_date() {
  ms="$1"
  if [ -z "$ms" ]; then
    printf '%s' ""
    return
  fi
  sec=$(expr "$ms" / 1000)
  "$DATE_BIN" -d "@$sec" "+%Y-%m-%d %H:%M:%S"
}

JSON="$(run_openclaw 2>/dev/null)" || die "openclaw status failed"

printf '%s\n' "$JSON" | awk '
/"defaultId"/ {
  gsub(/[",]/,"")
  active=$2
}

/"provider"/ {
  gsub(/[",]/,"")
  provider=$2
  printf "\nProvider: %s\n", provider
}

/"label"/ {
  gsub(/[",]/,"")
  window=$2
}

/"usedPercent"/ {
  gsub(/[",]/,"")
  used=$2
}

/"resetAt"/ {
  gsub(/[",]/,"")
  reset=$2
  printf "  Window: %s | Used: %s%% | ResetAtMs: %s\n", window, used, reset
}

END {
  printf "\nActive agent: %s\n", active
}
' | while IFS= read -r line
do
  case "$line" in
    *ResetAtMs:*)
      ms=$(printf '%s\n' "$line" | awk '{print $NF}')
      human=$(to_human_date "$ms")
      printf "%s | ResetAt: %s\n" "$(printf '%s' "$line" | sed 's/ | ResetAtMs:.*//')" "$human"
      ;;
    *)
      printf '%s\n' "$line"
      ;;
  esac
done