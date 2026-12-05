#!/bin/sh
# Replay fixtures for 2026-12-05-flags-phpstan-origins.md. Requires the repo's
# vendor/ to be installed (composer install from the lockfile).
set -u
REPO=$(CDPATH= cd -- "$(dirname -- "$0")/../../../.." && pwd)
S=$(mktemp -d "${TMPDIR:-/tmp}/et.XXXXXX")
mkdir -p "$S/fixtures" "$S/j3" "$S/phpstan-proj/src"
cat > "$S/phpstan-proj/src/Dirty.php" <<'PHP'
<?php
namespace App;
function dirty(): void { global $g; echo $g; }
PHP
cat > "$S/phpstan-proj/src/Clean.php" <<'PHP'
<?php
namespace App;
function clean(int $a, int $b): int { return $a + $b; }
PHP
echo "== help"; "$REPO/bin/explicitness-checker" --help; echo "exit=$?"
echo "== typo"; "$REPO/bin/explicitness-checker" --stict "$S/phpstan-proj/src" 2>&1; echo "exit=$?"
echo "== gate"; "$REPO/bin/explicitness-checker" --min-explicitness=99 "$S/phpstan-proj/src" 2>&1; echo "exit=$?"
printf '<?php\nfunction idxProbe(&$cart, $key) { $cart[$key] = 1; }\n' > "$S/j3/IndexProbe.php"
echo "== index write (by-ref)"; "$REPO/bin/explicitness-checker" "$S/j3/IndexProbe.php" 2>&1; echo "exit=$?"
printf '<?php\nfunction idxProbe($cart, $key) { $cart[$key] = 1; }\n' > "$S/j3/IndexProbe.php"
echo "== index write (by-value, copy-on-write)"; "$REPO/bin/explicitness-checker" "$S/j3/IndexProbe.php" 2>&1; echo "exit=$?"
