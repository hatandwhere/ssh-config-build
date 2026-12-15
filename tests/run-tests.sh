#!/usr/bin/env bash
set -uo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
BIN="$ROOT_DIR/bin/ssh-config-build"
pass=0
fail=0

check() {
  local name=$1 expected=$2 actual=$3
  if [ "$expected" = "$actual" ]; then
    pass=$((pass + 1))
    printf 'ok   %s\n' "$name"
  else
    fail=$((fail + 1))
    printf 'FAIL %s\n' "$name"
    printf '     expected: %s\n' "$expected"
    printf '     actual:   %s\n' "$actual"
  fi
}

first_host() {
  printf '%s\n' "$1" | grep -m1 '^Host'
}

host_count() {
  printf '%s\n' "$1" | grep -c '^Host'
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/frags"

cat > "$work/frags/10-core.conf" <<'EOF'
Host core
  HostName 10.0.0.10
  User deploy
EOF

cat > "$work/frags/20-edge.conf" <<'EOF'
Host edge
  HostName edge.internal
  Port 2222
EOF

cat > "$work/order.txt" <<'EOF'
20-edge.conf
10-core.conf
EOF

out=$("$BIN" -f "$work/frags" -i "$work/order.txt")
check 'include order wins' 'Host edge' "$(first_host "$out")"

out=$("$BIN" -f "$work/frags")
check 'filename sort is default' 'Host core' "$(first_host "$out")"

out=$("$BIN" -f "$work/frags" -H 'edge')
check 'host glob keeps match' 'Host edge' "$(first_host "$out")"
check 'host glob drops others' '1' "$(host_count "$out")"

check 'check reports count' 'ok: 2 fragments' "$("$BIN" -f "$work/frags" --check)"

cat > "$work/frags/30-broken.conf" <<'EOF'
HostName nowhere
EOF

"$BIN" -f "$work/frags" --check >/dev/null 2>&1
check 'reject fragment without Host' '1' "$?"

"$BIN" -f "$work/missing" >/dev/null 2>&1
check 'missing directory exits 2' '2' "$?"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
