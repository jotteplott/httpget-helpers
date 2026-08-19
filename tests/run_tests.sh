#!/usr/bin/env bash
# offline test suite for the httpget wrapper; curl is stubbed
set -u

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/http_common.sh
. "$ROOT/lib/http_common.sh"
# shellcheck source=../lib/timing.sh
. "$ROOT/lib/timing.sh"

PASS=0
FAIL=0

check() {
  local label=$1 expected=$2 actual=$3
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$label"
  else
    FAIL=$((FAIL + 1))
    printf 'fail %s: expected [%s] got [%s]\n' "$label" "$expected" "$actual"
  fi
}

rc() {
  ( "$@" ) >/dev/null 2>&1
  printf '%d' $?
}

test_urls() {
  check "https url accepted" 0 "$(rc http_validate_url https://api.internal/health)"
  check "http url accepted" 0 "$(rc http_validate_url http://api.internal/health)"
  check "bare host rejected" 1 "$(rc http_validate_url api.internal/health)"
  check "short url" "api.internal/health?x=1" "$(http_short_url https://api.internal/health?x=1)"
  check "body name" "health" "$(http_body_name https://api.internal/health)"
  check "query stripped" "report" "$(http_body_name https://api.internal/report?page=2)"
  check "empty path" "index" "$(http_body_name https://api.internal/)"
}

test_timing() {
  check "millis passthrough" "0.184s" "$(format_ms 184)"
  check "single digit" "0.005s" "$(format_ms 5)"
  check "seconds rollover" "1.234s" "$(format_ms 1234)"
  check "bad millis" "n/a" "$(format_ms abc)"
  check "seconds to ms" "123" "$(seconds_to_ms 0.123456)"
  check "whole seconds" "2000" "$(seconds_to_ms 2.0)"
  check "summary mean" "1 requests, mean 0.150s" "$(summary_line 1 150)"
}

test_config() {
  local tmp
  tmp=$(mktemp -d)
  printf '{"timeout": 3, "retries": 1, "headers": ["Accept: text/plain"]}\n' > "$tmp/conf.json"
  HTTP_TIMEOUT=10
  HTTP_RETRIES=0
  HTTP_HEADERS=()
  http_load_config "$tmp/conf.json"
  check "config timeout" 3 "$HTTP_TIMEOUT"
  check "config retries" 1 "$HTTP_RETRIES"
  check "config header" "Accept: text/plain" "${HTTP_HEADERS[0]:-}"
  printf '{"timeout": 3, "bogus": 1}\n' > "$tmp/bad.json"
  check "unknown key rejected" 2 "$(rc http_load_config "$tmp/bad.json")"
  rm -rf "$tmp"
}

test_wrapper() {
  local tmp out
  tmp=$(mktemp -d)
  mkdir -p "$tmp/bin" "$tmp/out"
  cat > "$tmp/bin/curl" <<'STUB'
#!/usr/bin/env bash
out=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    *) shift ;;
  esac
done
if [ -n "$out" ]; then
  printf 'stub body\n' > "$out"
fi
printf '200 0.184000 0.041000 512'
STUB
  chmod +x "$tmp/bin/curl"
  out=$(PATH="$tmp/bin:$PATH" "$ROOT/bin/httpget" -u https://api.internal/health -o "$tmp/out" 2>/dev/null)
  check "status code" "200" "$(printf '%s\n' "$out" | tr -s ' ' | cut -d' ' -f2)"
  check "total time" "0.184s" "$(printf '%s\n' "$out" | tr -s ' ' | cut -d' ' -f3)"
  check "body written" "stub body" "$(cat "$tmp/out/health")"
  check "missing url" 2 "$(rc "$ROOT/bin/httpget" -q)"
  check "bad url" 2 "$(rc "$ROOT/bin/httpget" -u ftp://api.internal/health)"
  rm -rf "$tmp"
}

test_urls
test_timing
test_config
test_wrapper

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
