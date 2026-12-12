#!/usr/bin/env bash
# checks the exit codes httpget returns for error responses
set -u

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
PASS=0
FAIL=0

expect_exit() {
  local label=$1 expected=$2 actual=$3
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
    printf 'ok   %s\n' "$label"
  else
    FAIL=$((FAIL + 1))
    printf 'fail %s: expected %s got %s\n' "$label" "$expected" "$actual"
  fi
}

stub_dir=$(mktemp -d)
mkdir -p "$stub_dir/bin" "$stub_dir/out"
cat > "$stub_dir/bin/curl" <<'STUB'
#!/usr/bin/env bash
code=${STUB_CODE:-200}
while [ $# -gt 0 ]; do
  case "$1" in
    -o) printf 'stub\n' > "$2"; shift 2 ;;
    *) shift ;;
  esac
done
printf '%s 0.050000 0.010000 5' "$code"
STUB
chmod +x "$stub_dir/bin/curl"

run_case() {
  local code=$1
  PATH="$stub_dir/bin:$PATH" STUB_CODE=$code "$ROOT/bin/httpget" -u https://api.internal/health -o "$stub_dir/out" >/dev/null 2>&1
  printf '%d' $?
}

expect_exit "ok response exits zero" 0 "$(run_case 204)"
expect_exit "client error exits one" 1 "$(run_case 404)"
expect_exit "server error exits one" 1 "$(run_case 503)"

rm -rf "$stub_dir"
printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
