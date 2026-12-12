# loxia/ci

Shared CI for the repositories of the [`loxia-lang`](https://github.com/loxia-lang)
organization: Conventional Commits validation, Developer Certificate of Origin and
commit-message hooks, written in **Loxia** and run by the published `loxia` interpreter.

No Python, no `regex`, no Rust toolchain: the checks are plain `.lx` files executed with
`loxia run` (tree-walk), so any repository can run them with `uvx` and nothing else.

## Checks

| Script | What it validates | Exit codes |
| --- | --- | --- |
| `checks/pr_title.lx` | PR title as `type(scope)!: subject` | `0` valid, `1` invalid, `2` usage |
| `checks/commit_msg.lx` | commit message file from a `commit-msg` hook | `0`, `1`, `2` (unreadable/usage) |
| `checks/dco.lx` | `Signed-off-by` on every non-merge, non-bot commit of a range | `0`, `1` missing, `2` git error |
| `checks/conventional.lx` | shared parser used by the three above | — |

Messages are stable and mirrored from the previous Python helpers
(`tools/conventional.py`, `tools/check_dco.py`) so existing tests and docs keep working.

`checks/loxia.toml` makes `checks/` a self-contained package: manifest discovery stops there,
so `import conventional` resolves even when this repository is checked out inside a caller
that has its own `loxia.toml` at the root (the CI layout does exactly that).

## GitHub Actions

```yaml
jobs:
  checks:
    uses: loxia-lang/ci/.github/workflows/checks.yml@v1
    with:
      # Optional; defaults shown.
      ref: v1                 # tag/SHA of loxia-lang/ci (keep it equal to `uses`)
      loxia_version: "1.3.0"  # published loxia that runs the checks
      dco: true
      pr_title: true
```

The workflow checks out the caller with full history (DCO needs it), checks out this
repository under `.loxia-ci`, and runs the two checks on `pull_request` events. It needs no
secrets and only `contents: read`.

For an immutable setup, pin both the `uses` ref and `ref` to the same commit SHA:

```yaml
uses: loxia-lang/ci/.github/workflows/checks.yml@<sha>
with:
  ref: <sha>
```

## pre-commit

```yaml
repos:
  - repo: https://github.com/loxia-lang/ci
    rev: v1
    hooks:
      - id: loxia-conventional-commit
```

`rev` is the tag/SHA of this repository. The hook runs `uvx --from loxia==1.3.0`, so `uv`
must be installed; override the interpreter with `LOXIA_VERSION=<version>`.

## Raw CLI

```console
$ uvx --from loxia==1.3.0 loxia run checks/pr_title.lx "feat(ci): add checks"
$ PR_TITLE="docs: update" uvx --from loxia==1.3.0 loxia run checks/pr_title.lx
$ uvx --from loxia==1.3.0 loxia run checks/commit_msg.lx .git/COMMIT_EDITMSG
$ BASE_SHA=<base> HEAD_SHA=<head> uvx --from loxia==1.3.0 loxia run checks/dco.lx
```

`pr_title.lx` and `dco.lx` also accept positional arguments (`dco.lx <base> <head>`) and fall
back to `PR_TITLE`, `BASE_SHA` and `HEAD_SHA`.

## Versioning

- `v1` is a moving tag for the current contract; pin a commit SHA for immutability.
- `loxia_version` (workflow input) and `LOXIA_VERSION` (hook) select the interpreter. Bump
  them together with a change that needs newer syntax.
- The checks are written in the **1.3 dialect** (`if (cond)` / `while (cond)`, parenthesized),
  which is also accepted by 1.4+ where the parentheses became optional. That keeps the
  tooling runnable on the interpreter published today.
- `loxia run` is the tree-walk up to 1.3.x; from 1.4 it compiles by default. Bumping
  `loxia_version` past 1.3 therefore also needs `--interpret` in the workflow and in the
  pre-commit hook — that is a `v2` of this contract, not a silent default change.
- Adding a check is additive; changing an exit code or a message is a `v1` → `v2` change.

## Publishing

```console
$ git remote add origin git@github.com:loxia-lang/ci.git
$ git push -u origin main
$ git push origin v1          # callers need the tag to resolve `@v1`
```

Callers only work after the tag is on the remote. Treat `v1` as a moving tag
(`git tag -f v1 && git push -f origin v1`) or point callers at a commit SHA.

## Development

```console
$ sh tests/run.sh                 # end-to-end, uses loxia 1.3.0 via uvx
$ LOXIA_CMD="uv run main.py --interpret" sh tests/run.sh   # against a loxia checkout
$ uvx --from loxia==1.3.0 loxia fmt --check checks
```

Every new check needs a case in `tests/run.sh` (valid, invalid and usage/error paths) and
must keep the message contract used by downstream docs.

<!-- teste do painel de change requests do DSH -->
