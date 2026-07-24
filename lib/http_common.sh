#!/usr/bin/env bash
# shared helpers for the httpget wrapper
# shellcheck shell=bash

http_die() {
  printf 'httpget: %s\n' "$1" >&2
  exit "${2:-2}"
}

http_log() {
  if [ "${HTTP_QUIET:-0}" = "1" ]; then
    return 0
  fi
  printf '%s\n' "$1" >&2
}

http_validate_url() {
  case "$1" in
    http://?*|https://?*) return 0 ;;
    *) return 1 ;;
  esac
}

http_require_tool() {
  if ! command -v "$1" >/dev/null 2>&1; then
    http_die "missing required tool: $1" 3
  fi
}

http_short_url() {
  local url=$1
  url=${url#http://}
  url=${url#https://}
  printf '%s' "$url"
}

http_body_name() {
  local url path name
  url=$(http_short_url "$1")
  path=${url%%\?*}
  name=${path##*/}
  if [ -z "$name" ]; then
    name=index
  fi
  printf '%s' "$name"
}

http_load_config() {
  local file=$1 key value
  if [ ! -f "$file" ]; then
    http_die "config not found: $file" 2
  fi
  http_require_tool python3
  while IFS=$'\t' read -r key value; do
    case "$key" in
      timeout) HTTP_TIMEOUT=$value ;;
      retries) HTTP_RETRIES=$value ;;
      method) HTTP_METHOD=$value ;;
      output_dir) HTTP_OUTPUT_DIR=$value ;;
      header) HTTP_HEADERS+=("$value") ;;
    esac
  done < <(python3 - "$file" <<'PY'
import json
import sys

path = sys.argv[1]
allowed = {"timeout", "retries", "method", "output_dir", "headers"}
with open(path, encoding="utf-8") as handle:
    data = json.load(handle)
if not isinstance(data, dict):
    sys.exit("httpget: config must be a JSON object")
for key, value in data.items():
    if key not in allowed:
        sys.exit("httpget: unknown config key: " + key)
    if key == "headers":
        for item in value:
            print("header\t" + str(item))
    else:
        print(key + "\t" + str(value))
PY
  )
}
