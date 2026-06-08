#!/usr/bin/env bash
# Fragment discovery, ordering, and validation helpers.

fragment_dir_guard() {
  local dir=$1
  if [ ! -d "$dir" ]; then
    printf 'error: fragment directory not found: %s\n' "$dir" >&2
    return 2
  fi
}

list_fragments() {
  local dir=$1
  find "$dir" -maxdepth 1 -type f -name '*.conf' -print | LC_ALL=C sort
}

read_order() {
  local file=$1 line name
  [ -f "$file" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      ''|'#'*) continue ;;
    esac
    name=${line%%[[:space:]]*}
    if [ -n "$name" ]; then
      printf '%s\n' "$name"
    fi
  done < "$file"
}

ordered_fragments() {
  local dir=$1 order=$2 name path
  if [ -n "$order" ] && [ -f "$order" ]; then
    while IFS= read -r name; do
      path="$dir/$name"
      if [ -f "$path" ]; then
        printf '%s\n' "$path"
      else
        printf 'warn: ordered fragment missing: %s\n' "$name" >&2
      fi
    done < <(read_order "$order")
    return 0
  fi
  list_fragments "$dir"
}

validate_fragment() {
  local file=$1
  if [ ! -r "$file" ]; then
    printf 'error: cannot read fragment: %s\n' "$file" >&2
    return 1
  fi
  if grep -q $'\r' "$file"; then
    printf 'error: CRLF line endings in %s\n' "$file" >&2
    return 1
  fi
  if ! grep -Eq '^[[:space:]]*Host[[:space:]]+' "$file"; then
    printf 'error: no Host directive in %s\n' "$file" >&2
    return 1
  fi
  return 0
}
