#!/usr/bin/env bash
# timing helpers shared by the wrapper and the tests
# shellcheck shell=bash

seconds_to_ms() {
  local raw=$1 int frac
  case "$raw" in
    ''|*[!0-9.]*) printf '0'; return 1 ;;
  esac
  int=${raw%%.*}
  frac=${raw#*.}
  if [ "$frac" = "$raw" ]; then
    frac=0
  fi
  frac="${frac}000"
  frac=${frac:0:3}
  printf '%d' $((10#${int:-0} * 1000 + 10#${frac}))
}

format_ms() {
  local ms=$1
  case "$ms" in
    ''|*[!0-9]*) printf 'n/a'; return 1 ;;
  esac
  printf '%d.%03ds' $((ms / 1000)) $((ms % 1000))
}

format_row() {
  printf '%-38s %4s %9s %9s %7s\n' "$1" "$2" "$(format_ms "$3")" "$(format_ms "$4")" "$5"
}

summary_line() {
  local count=$1 total=$2
  if [ "$count" -le 0 ]; then
    printf 'no requests recorded\n'
    return 0
  fi
  printf '%d requests, mean %s\n' "$count" "$(format_ms $((total / count)))"
}
