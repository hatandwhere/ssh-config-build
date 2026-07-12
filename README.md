# ssh-config-build

Compose one ssh config from per-host fragments, with an explicit include order
and a validation pass before anything is written.

## Quick start

```sh
git clone https://github.com/hatandwhere/ssh-config-build.git
cd ssh-config-build
bin/ssh-config-build -f examples/fragments -o build/config
```

```text
wrote build/config

$ head -5 build/config
# composed by ssh-config-build
# fragments: examples/fragments

# --- 10-core.conf
```

## How it works

Fragments are plain ssh config blocks, one file per host group. The builder
walks the directory (or an explicit order file), validates every fragment,
then concatenates them under a generated header. Nothing is rewritten in
place: the result goes to stdout or to the path given with `-o`.

## Fragment order

Without `-i` the fragments are sorted by filename, so numeric prefixes are the
cheap way to control ordering:

```sh
bin/ssh-config-build -f ~/.ssh/fragments.d -i ~/.ssh/fragments.order
```

The order file holds one basename per line. Blank lines and lines starting
with `#` are ignored, and an entry that no longer exists is reported on stderr
while the rest of the build continues.

## Options

| Flag | Meaning |
| --- | --- |
| `-f, --fragments DIR` | directory holding `*.conf` fragments (required) |
| `-i, --include FILE` | explicit fragment order, one basename per line |
| `-o, --output FILE` | write the composed config instead of stdout |
| `-H, --host GLOB` | keep only blocks whose `Host` matches the glob |
| `-c, --check` | validate and report the fragment count |
| `-h, --help` | print usage |

Exit codes: `0` success, `1` validation failure or no fragments, `2` bad
arguments or a missing fragment directory.

## Validation rules

A fragment is rejected when it has no `Host` directive or when it contains
CRLF line endings. Trailing whitespace is stripped during rendering, and
leading blank lines are dropped so blocks stay tight.

## Development

```sh
bash -n bin/ssh-config-build lib/*.sh tests/run-tests.sh
shellcheck -S error bin/ssh-config-build lib/*.sh tests/run-tests.sh
tests/run-tests.sh
```

The tests build a scratch fragment directory under `mktemp -d` and exercise
include ordering, the host glob, and both failure paths.

## Limitations

No `Match` evaluation and no include expansion inside fragments: the builder
only orders and concatenates. Licensed under MIT, see `LICENSE`.
