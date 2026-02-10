# devenv bootstrap files rewritten on every eval (mtime thrash)

Minimal reproduction for a devenv bug where `.devenv/bootstrap/*.nix` files are unconditionally rewritten on every evaluation, even when their content hasn't changed.

## Bug

devenv 2.0.0 unconditionally rewrites these three files on every eval (`devenv print-paths`, `devenv assemble`, `devenv print-dev-env`, or any `direnv exec`):

- `.devenv/bootstrap/bootstrapLib.nix`
- `.devenv/bootstrap/default.nix`
- `.devenv/bootstrap/resolve-lock.nix`

These files are listed in `.devenv/input-paths.txt`, which devenv registers with direnv's `watch_file`. Since the mtime changes on every eval (even though content is identical), direnv sees stale watches and triggers unnecessary re-evaluations.

## Reproduction

```bash
git clone https://github.com/schickling-repros/2026-02-devenv-bootstrap-mtime-thrash
cd 2026-02-devenv-bootstrap-mtime-thrash
direnv allow
./repro.sh
```

### Actual output

```
=== Reproduction: devenv bootstrap mtime thrash ===

Step 1: Initial direnv eval...
Step 2: Recording bootstrap file state...
  Before eval:
    1770742062 5ab4daea4f6f004ff80c0e624d990b9c .devenv/bootstrap/bootstrapLib.nix
    1770742062 cd3771755e55a197b8029e9bce1e9b78 .devenv/bootstrap/default.nix
    1770742062 198a4f4f9526a7d9aa12b9397451f687 .devenv/bootstrap/resolve-lock.nix

Step 3: Running direnv eval (nothing changed)...
  After eval:
    1770742063 5ab4daea4f6f004ff80c0e624d990b9c .devenv/bootstrap/bootstrapLib.nix
    1770742063 cd3771755e55a197b8029e9bce1e9b78 .devenv/bootstrap/default.nix
    1770742063 198a4f4f9526a7d9aa12b9397451f687 .devenv/bootstrap/resolve-lock.nix

Result: mtimes changed but checksums are identical = unnecessary writes

Step 5: Verify bootstrap files are in input-paths.txt (watched by direnv):
/tmp/2026-02-devenv-bootstrap-mtime-thrash/.devenv/bootstrap/bootstrapLib.nix
/tmp/2026-02-devenv-bootstrap-mtime-thrash/.devenv/bootstrap/default.nix
/tmp/2026-02-devenv-bootstrap-mtime-thrash/.devenv/bootstrap/resolve-lock.nix
```

The mtimes changed (1770742062 -> 1770742063) while the md5 checksums stayed identical -- proving the files were rewritten with the same content.

## Expected behavior

Bootstrap files should only be written when their content actually changes (compare-before-write / atomic replace pattern).

## Impact

In interactive shells, every prompt check sees stale bootstrap mtimes, which triggers a full re-eval, which again rewrites the bootstrap files. This creates a reload loop that adds significant overhead per shell prompt.

## Environment

- devenv: 2.0.0+3113123 (x86_64-linux)
- direnv: 2.37.1
- OS: NixOS, Linux 6.12.68

## Upstream issue

https://github.com/cachix/devenv/issues/2486
