#!/bin/sh
# pre-commit `language: script` entry (see .pre-commit-hooks.yaml).
#
# pre-commit runs this script in the consumer repository and appends the files of
# the stage; for `commit-msg` that is the message file. The script lives in the
# checked-out hook repository, so `$0` locates ../checks next to it.
set -eu

if [ "$#" -ne 1 ]; then
  printf 'loxia-ci: expected the commit message file, got %s argument(s)\n' "$#" >&2
  exit 2
fi

if ! command -v uvx >/dev/null 2>&1; then
  printf 'loxia-ci: uvx not found; install uv (https://docs.astral.sh/uv/)\n' >&2
  exit 2
fi

here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec uvx --from "loxia==${LOXIA_VERSION:-1.3.0}" loxia run "$here/../checks/commit_msg.lx" "$1"
