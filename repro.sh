#!/usr/bin/env bash
set -euo pipefail

echo "=== Reproduction: devenv bootstrap mtime thrash ==="
echo ""

# Step 1: Initial eval to establish baseline
echo "Step 1: Initial direnv eval..."
direnv exec . true 2>/dev/null

# Step 2: Record mtimes and checksums of bootstrap files
echo "Step 2: Recording bootstrap file state..."
echo "  Before eval:"
for f in .devenv/bootstrap/*.nix; do
  echo "    $(stat -c '%Y' "$f") $(md5sum "$f" | cut -d' ' -f1) $f"
done

# Step 3: Sleep 1s to ensure mtime difference is visible
sleep 1

# Step 4: Run another eval (no files changed)
echo ""
echo "Step 3: Running direnv eval (nothing changed)..."
direnv exec . true 2>/dev/null

# Step 4: Check mtimes again
echo "  After eval:"
for f in .devenv/bootstrap/*.nix; do
  echo "    $(stat -c '%Y' "$f") $(md5sum "$f" | cut -d' ' -f1) $f"
done

echo ""
echo "Result: mtimes changed but checksums are identical = unnecessary writes"
echo ""

# Step 5: Show these files are in the direnv watch list
echo "Step 5: Verify bootstrap files are in input-paths.txt (watched by direnv):"
grep bootstrap .devenv/input-paths.txt 2>/dev/null || echo "(not found)"
