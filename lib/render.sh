#!/usr/bin/env bash
# Header and block rendering for the composed ssh config.

render_header() {
  local dir=$1
  printf '# composed by ssh-config-build\n'
  printf '# fragments: %s\n' "$dir"
  printf '\n'
}

render_fragment() {
  local file=$1
  printf '# --- %s\n' "${file##*/}"
  sed -e 's/[[:space:]]*$//' -e '/./,$!d' "$file"
  printf '\n'
}

fragment_hosts() {
  awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) print $i }' "$1"
}

fragment_matches() {
  local file=$1 pattern=$2 host
  while IFS= read -r host; do
    case $host in
      $pattern) return 0 ;;
    esac
  done < <(fragment_hosts "$file")
  return 1
}

compose() {
  local dir=$1 glob=$2
  shift 2
  local file
  render_header "$dir"
  for file in "$@"; do
    if [ -n "$glob" ] && ! fragment_matches "$file" "$glob"; then
      continue
    fi
    render_fragment "$file"
  done
}
