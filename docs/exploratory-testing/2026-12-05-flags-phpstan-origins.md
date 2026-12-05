# Exploratory testing: CLI flags, PHPStan parity, argument origins (2026-12-05)

This pass tested `main` at `04340a0` with PHP 8.5.9. It found no confirmed bugs. The [previous pass](2026-11-05-clock-mutation-and-selection.md) covered fixed-date detection, mutation of caller data, and file selection; this pass covered different ground: the CLI's option-validation and `--min-explicitness` contract, CLI/PHPStan parity (including `--props`, property hooks and transitive calls), and argument-origin propagation through conditionals, casts, and write targets.

## Setup and evidence

Fixtures were created with `mktemp -d "$TMPDIR/et.XXXXXX"` and kept in that scratch directory (`et.RoX11D` under the fleet scratch `TMPDIR`) for the whole run. PHPStan's cache (`tmpDir`) was also inside the scratch directory. **Deviation:** during the run one scratch-pointer file (`/tmp/et-scratch-path`) was written outside the scratch directory. It was removed (confirmed absent), and every check that ran after the pointer was lost — the trailing-flag/`--exclude` cases, which initially failed with `Path not found` because the scratch path had gone empty — was rerun from a fresh scratch directory (`et.QGtylz`) with identical results. Dependencies were used via the project's lockfile: `COMPOSER_DISABLE_NETWORK=1 composer install` reports `Installing dependencies from lock file … Nothing to install, update or remove` (exit 0); the online variant fails fetching Packagist metadata in this environment (exit 11, no output) — diagnostic preserved in the run log. `vendor/` is a real directory in the workspace, not a symlink. The [journey script](evidence/2026-12-05/journeys.sh) recreates the fixtures and runs the CLI commands; the [transcript](evidence/2026-12-05/journeys.log) records commands, findings and exit codes. Running the script twice produced identical output (transitive case checked by checksum, `8cadfc32…` twice). No server, browser, container or background process was started, so there was no resource teardown beyond the scratch directory, which is removed after the report ships.

## Journey 1: CLI option validation and the `--min-explicitness` gate

A developer adopting the CLI in CI tries typos, missing values and the adoption gate. Every case matched the README:

- `--help`/`-h` print usage and exit 0; an unknown option (`--unknown-flag`, `--stict`) prints `Unknown option: …` plus usage to stderr and exits 2 without analysing.
- `--exclude=` (empty), `--min-explicitness=` (empty), `-5`, `101`, `1e2` and `.5` are each rejected with `Invalid …` plus usage on stderr, exit 2.
- Invalid `--include-pattern`/`--exclude-pattern` regexes report the compilation failure and usage on stderr, exit 2, before analysis.
- A missing path reports `Path not found: …` plus usage on stderr, exit 2. An empty directory reports `No PHP files found …` and exits 0 without findings.
- `--min-explicitness` without a value (trailing flag) is ignored, per the README; with a value (either `=99` or space-separated) it prints the `Explicit function-likes: 2 of 3 (66.6%, minimum 99%)` line, keeps the severity exit code below the minimum (exit 2 here), and a repeated flag's last value wins. A file with no function-likes reports `0 of 0 (100.0%)`.

## Journey 2: PHPStan extension parity with the CLI

A developer runs the checker as a PHPStan rule with default, `strict: true`, and `props: true` settings on the same sources the CLI checked. The extension reported exactly what the CLI reported: default mode flagged the `global $g` read (1 error, identifier `explicitness.globalVariable`); `strict: true` added the `echo` (`explicitness.standardOutput`) and `file_get_contents` (`explicitness.file`) errors (4 total, matching the CLI's `--strict` run on the same directory); `props: true` flagged the constructor write, property read and write with the same `Service::…` names. Property hooks were reported by both surfaces as `Temp::$celsius::get`/`::set` (with an extra PHPStan-owned `property.hooksNotSupported` error from the newer PHP, unrelated to this extension). Transitive-only names (`caller may read/write via function leaf()`) also matched. One bundled-pattern error (`parameters › strict` instead of `parameters › explicitness.strict`) was a misconfiguration on the driver's side; fixing the config reproduced the CLI result, so it is not a product finding.

## Journey 3: argument origins through conditionals and write targets

A developer checks whether writes through locals bound to an argument's object are reported after the recent origin fixes (#208–#210). All ordinary and variation paths behaved as documented:

- Direct, ternary, `??`, `?:`, `match`, `if`/`else`, `switch`, `list()` destructuring and `(object)` cast bindings each reported `wrote to argument $cart`; `??` and `?:` conservatively reported both possible roots, matching "conditional rebinding conservatively retains possible roots".
- Shallow-clone top-level writes were clean; nested clone writes (`$copy->parent->items = []`) were reported; reassignment to a different argument re-rooted the finding to the newer argument; `foo($x)->items = []` (return-value alias, documented as not inferred) was clean.
- `$cart[] = …`, `$cart[0] = …`, `$cart["k"] = …` on a by-value parameter were clean (copy-on-write, consistent with the `argument-mutation.php` fixture, which uses `array &$cart`), while by-reference and `$cart[$key]->x` forms were reported. This candidate was rejected, not filed.
- Closures, conditionally declared functions, anonymous-class methods (default-clean because `echo` is strict-only), enum methods, property hooks, `--props`/`--transitive` (including a call cycle, which terminated) and a parse error (reported, exit 2, other files still checked) all matched the README.

## Disposition and limits

No issue was filed. The full open/closed issue list and labels were searched before the pass; the one rejected candidate overlaps no open issue. Unresolved observation: this environment's PHPStan cannot parse a backing enum (`enum Suit: string`), while the CLI can, so CLI/PHPStan parity for enums was blocked by the PHPStan version here — a tool limitation to note, not a bug filed against this repo (no close match in the tracker). Not explored: Laravel/facade integrations, other PHP versions, `--exclude` of symlinked trees, mutation testing (Infection), and the strict catalogue beyond the samples above. Blocked areas: none beyond the enum-parity note.

## Verification

`composer phpstan`, `composer phpmd`, `composer standards`, `composer explicitness` and `composer test` all pass on this tree (PHPUnit: 1209 tests, 3981 assertions, exit 0). Infection was not run locally, consistent with prior passes; the docs-only change ships no PHP source, so the PR workflow skips it.
