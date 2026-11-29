# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.4.4] - 2026-11-29

### Fixed

- A local bound through an `(object)` or `(array)` cast keeps the origin of the cast value, so a property write through that result reports the argument. Other casts still carry no origin. This can add Serious rows and raise a run's exit code (#210).
- Array literals merge the origins of their item values (excluding keys), so a local bound by indexing, destructuring, or iterating an array literal keeps the origin of its items and reports property writes through them (#209).
- `match` expressions merge the origins of their arm bodies (excluding the subject and arm conditions), so a local bound to a `match` expression keeps the origin of its arms and reports property writes through them (#208).
- Call arguments inside a write target are walked as reads, so `make($r)->p = 1` no longer reports `$r` as written to when it is only passed to `make()` (#207). This also covers method, static, nullsafe, and constructor calls. Genuine by-reference built-in argument writes and genuine argument writes are still reported. This removes spurious Serious rows, which can lower a run's exit code from 2 to 0, and a read-only global argument now reports as read from the global variable rather than written to it.

## [1.4.3] - 2026-11-22

### Fixed

- Preserve useful invalid include and exclude regex diagnostics when the checker runs under a caller's error handler (#205).

### Changed

- Avoid copying cached reflected parameter snapshots during repeated lookups (#202). Findings remain unchanged.

## [1.4.2] - 2026-11-05

### Changed

- Build CLI violation summaries without repeatedly copying earlier results (#199). Finding order, counts, and exit codes remain unchanged.

## [1.4.1] - 2026-10-31

### Fixed

- Join `$GLOBALS` reference alternatives across branches and loops, retaining possible targets and ordinary argument mutations (#191). This can add findings and change the exit code.
- Avoid null-offset deprecation messages on PHP 8.5 when analysing closures and arrow functions outside classes (#189).

### Changed

- Consolidate AST child enumeration, query the built-in catalogue without synthetic AST nodes, and reuse detector pipelines across each function walk (#192, #193, #195). Findings and CLI behavior are intended to remain unchanged. The internal `Project\NodeChildren`, `Scope\ChildNodes`, and `Walk\SubNodes` classes were removed in favor of `ChildNodes`; internal detector interfaces also changed.

## [1.4.0] - 2026-10-12

### Added

- Default mode reports writes through `$this->property` outside constructor bodies (#157). Reads and constructor initialization remain opt-in through props. This can add Serious rows, lower explicitness percentages and raise a clean run to exit 2. Internal state now flows through immutable snapshots while directory discovery streams its unchecked outcomes, preserving the stronger default self-check
- CLI-only `--transitive` propagates direct input/output findings through a bounded selected-file function and lexical-class call graph, with Serious immediate-callee `callsAction` findings (#158). Default analysis and PHPStan behavior remain unchanged
- Default mode reports namespace-resolved Laravel facade calls with arguments as possible static reads and writes (#156). This can add Serious rows, lower explicitness percentages, and raise a clean run to exit 2
- Strict clock findings cover relative and partial date literals, implicit-base `strtotime`, and date format parsing with fields left to the clock (#161)
- A no-argument call to a function that is not a built-in is reported as both a possible read and a possible write (`may read via function auth()` and `may write via function auth()`), category `functionCall`, Serious, in default mode as well as with `--strict` and `--props` (#155). The name is the resolved spelling, so `namespace\time()` inside `namespace App` is `App\time` and `use function Other\time` is `Other\time`. `time()` and `strlen()` stay out. Strict catalogue findings are unchanged and are not repeated under `functionCall`. A pure helper such as `collect()` is reported. Helpers with arguments stay unreported. This changes default-mode results: upgrading can add rows and raise a clean run's exit code to 2. An internal that is neither in the catalogue nor loaded in the checker process can be reported as `functionCall`
- CLI supports `-h` and `--help` flags, displaying usage synopsis and option descriptions to standard output and exiting 0 (#153)

### Fixed

- Strict mode reports secure Random engine constructions and seedable engines with omitted or literal-null seeds, including engines nested in Randomizer (#162)
- Strict mode reports direct access to process-global error registers, libxml and mbstring settings, working directory and file mask as runtime configuration reads or writes (#163)

- Property writes through locals bound from arguments by assignment, foreach values, destructuring and alias chains now report the original root argument (#160). Nested shared objects reached through a shallow clone are included; copied-array writes and the clone's own top-level writes stay clean. Conditional joins retain all possible roots. This adds default-mode findings and can raise a previously clean run's exit code to 2. Rebinding a parameter from another argument now names the source argument rather than the receiving parameter
- A by-value parameter rebound with `clone` or `new` denotes a fresh shallow copy of that parameter, so a later write to the copy's own property is no longer reported as argument mutation. A nested object reached from the copy, a write after a branch or other rebind, and a by-reference parameter stay caller-visible (#159)

### Changed

- RunSummary aggregates discovered and per-file results, including empty runs; CLI output and exit-code policy remain unchanged (#133)

- A no-argument static call is reported as both a possible read and a possible write (`may read via static method Class::method()` and `may write via static method Class::method()`), because the checker cannot tell the direction (#154). An existing row gains an output. The functions reported, the severity, the explicit counts, and the exit code stay the same. Calls with arguments, calls on `self`, `parent`, or `static`, and first-class callables stay unreported

## [1.3.2] - 2026-10-11

### Fixed

- Directly invoking a reference-forwarding built-in through a literal string callee (`('sort')($items)`) or an immediate first-class callable invocation (`(sort(...))($items)`) reports argument mutation in default mode, as a direct call does (#149). Callable creation alone and `call_user_func` remain unmarked
- Mutating a parameter rebound by reference to a `$GLOBALS` entry reports only the `$GLOBALS` mutation instead of also reporting a write to the original parameter or object argument (#148). Both detectors now resolve effective targets through shared alias state
- `--strict` reports a catalogued built-in invoked through a literal callable as the call it names, with the invocation's arguments (#140). `(unlink(...))($path)`, `('unlink')($path)` and `call_user_func('unlink', $path)` report `writes to file system (unlink)`, as `unlink($path)` does, and argument-dependent rules apply: `call_user_func('fopen', $path, 'w')` is a file write and `(exit(...))('bye')` writes to standard output. A callable held in a variable, a callable that is only created, and a callback passed to another function are still not reported
- `--strict` reports missing HTTP header and session siblings (#139): `header_remove` and `header_register_callback` write HTTP headers; `headers_list`, `headers_sent` and `apache_response_headers` read HTTP headers; `session_abort` and `session_reset` write session state; `session_status` and `session_create_id` read session state; `session_save_path`, `session_module_name`, `session_cache_limiter` and `session_cache_expire` read session state when called with no argument or literal `null`, and write session state otherwise
- `--strict` classifies `session_id`, `session_name` and `http_response_code` as reads or writes from their arguments (#138). `session_id()` and `session_name()` with no argument or literal `null` are reads, and any other argument is a write to session state. `http_response_code()` with no argument, literal `null` or literal `0` is a read, and any other argument writes HTTP headers
- No-argument static calls whose class name or method name is an expression are now reported as implicit inputs, with `...` as the placeholder for dynamic parts, matching static property placeholders (#137). Calls that pass arguments, calls on `self`, `parent` or `static`, and first-class callables stay unreported
- `unset()` of a bare by-reference parameter, `global` import, static variable, by-reference closure capture, or local alias of a `$GLOBALS` entry is no longer reported as a write. PHP only destroys that local symbol (#136). `unset()` of an element, a property, a bare superglobal, or a `$GLOBALS['key']` entry is still a write, including when one `unset` mixes both kinds
- `--strict` reports a PHP 8.5 pipe into a first-class callable as the call it makes, with the piped value as the only argument (#135). `$path |> unlink(...)` reports `writes to file system (unlink)`, `$path |> file_get_contents(...) |> strlen(...)` reports `reads from file (file_get_contents)`, and `$code |> exit(...)` reports `terminates the program (exit)`, as the direct calls do. A first-class callable that is only created is still not reported

### Changed

- Internal refactoring moves the CLI's option validation into `Cli\Options::problem()`, which reports the first problem in the same order as before: a missing path, then an empty `--exclude`, then a bad pattern, then an invalid `--min-explicitness` (#104). `Cli\FileFilter::directoryError()` and `patternError()` are replaced by one `error()`. No change to CLI output or exit codes is intended

## [1.3.1] - 2026-10-06

### Added

- Install mattpocock/skills v1.3.1 released skills to `.agents/skills` (#131)

## [1.3.0] - 2026-10-05

### Added

- `--strict` and `explicitness.strict: true` report more network, database, request-input and runtime-config built-ins (#84): the `socket_*` and `ftp_*` families and `get_headers` as network reads and writes; `gethostbyaddr`, `checkdnsrr` and `dns_check_record` as network reads; the `odbc_*`, `sqlsrv_*` and `oci_*` families as database reads and writes; `getallheaders` and `apache_request_headers` as HTTP header reads; `readline` as a file read; `getopt` as a superglobal read; `set_time_limit` as a runtime-config write; and `ignore_user_abort` as a runtime-config write when given a value other than `null`, otherwise a read

### Changed

- Within a function or method, the PHPStan extension reports findings in the order they are discovered instead of all inputs before all outputs (#102). `Finding` gains `isInput()` and `isOutput()`, and `FunctionAnalysis`, `FunctionResult` and `Cli\Violation` gain `getFindings()`, which returns inputs and outputs in one list; the existing input and output getters return the same values as before
- Internal refactoring consolidates strict mode's built-in detection into one `BuiltinCatalogueDetector` (#78). No change to findings or CLI output is intended
- Internal refactoring puts the lookup of which arguments a built-in takes by reference behind `ByReferenceParameters`, and reflects on each built-in once per run instead of once per call (#80). No change to findings or CLI output is intended
- Internal refactoring gives the CLI one representation of the inputs it could not check, `UncheckedInput` (unreadable files, unreadable directories and unparseable files), and routes all of them to `RunSummary`, the one place that decides what they do to the exit code (#114). File discovery now returns the directories it could not open alongside the files it found. No change to CLI output or exit codes is intended

## [1.2.3] - 2026-10-05

### Changed

- Internal refactoring moves the run's outcome (severity counts, explicitness percentage, the `--min-explicitness` gate and the exit code) out of the CLI report into `RunSummary`, leaving the report to render it (#77). No change to findings, CLI output or exit codes is intended

## [1.2.2] - 2026-10-05

### Changed

- Internal refactoring makes the walk's access rules order-independent, with a test that fails if two rules claim the same node (#57), and moves the default `vendor` exclusion into `FileFilter` (#59). No change to findings or CLI output is intended

## [1.2.1] - 2026-10-05

### Changed

- Internal refactoring separates CLI file checking from output narration (#56) and centralises `$GLOBALS` handling (#55). No change to findings or CLI output is intended

## [1.2.0] - 2026-10-05

### Added

- `Finding::getVariable()` returns the name of the global, superglobal, static variable, captured reference or mutated argument a finding is about (e.g. `_ENV`), or null for other findings, so consumers can classify findings without parsing their descriptions. The CLI now recognises `$_ENV` as Critical from this name rather than from the description text; exit codes are unchanged (#36)

### Fixed

- The key of a keyed destructuring item (`[$key => $val] = $data`, `list($key => $val) = $data`, `foreach ($data as [$key => $val])`) is walked as a read instead of a write, so `[$param->key => $val] = $data` no longer reports `wrote to argument $param` and keys that read globals, `$GLOBALS` entries, static properties or (under `--props`) `$this` properties are reported as inputs rather than outputs (#105). This can move rows from outputs to inputs
- Writing to a static property through a dynamic class expression (`$class::$prop = 1`, `$param::$prop = 1`, `$this->class::$prop = 1`, `$GLOBALS['class']::$prop = 1`) walks the class expression as a read instead of a write, so a by-reference parameter used as the class is no longer reported as `wrote to argument`, and globals, `$GLOBALS` entries and (under `--props`) `$this` properties used as the class are reported as inputs rather than outputs (#106). This can move rows from outputs to inputs
- Strict mode matches the call forms of `exit` and `die` case-insensitively, as PHP does, so `\Die(1)` is reported as `terminates the program (die)` and `\DIE('bye')` as `writes to standard output (die)` instead of being ignored (#108). This can add rows under `--strict`
- Strict mode ignores first-class callable creation for impure built-ins and `exit`/`die`, which creates a `Closure` without executing the function or terminating the process (#107). This removes false findings and can lower the strict-mode exit code

## [1.1.2] - 2026-10-01

### Fixed

- Assigning an entry of `$GLOBALS` by reference into an object property, static property or array element (`$this->ref = &$GLOBALS['key']`, `self::$ref = &$GLOBALS['key']`, `$param->ref = &$GLOBALS['key']`, `&$arr['key'] = &$GLOBALS['key']`) is walked as a write to that target and a read+write of the globals entry, rather than erroneously reporting a read of the target and missing argument mutations (#92)
- Reading instance properties on `$this` using the nullsafe operator (`$this?->prop`, `$this?->$prop`) is reported under `--props` and in the PHPStan extension under `props: true` instead of being ignored (#93). This can add rows under `--props`
- `--props` and the PHPStan `props` parameter report `$this` properties with dynamic names (`$this->$prop`, `$this->{$prop}`) as `object property $this->...` instead of ignoring them (#94). This can add rows under `--props`
- Strict mode reads `fopen`'s mode by name as well as position, so `fopen(mode: 'w', filename: $path)` is reported as `writes to file (fopen)` instead of `reads from file (fopen)` (#95). This can move a file row from inputs to outputs

## [1.1.1] - 2026-09-28

### Fixed

- Writing through a property chain (`$this->next->next = null`, `$this->next->items[] = 1`, `self::$head->count = 0`, `global $config; $config->debug = true;`) reports the chain's base as read as well as written, since PHP fetches it before assigning through it (#82). This can add input rows to existing results
- Strict mode reports `ini_alter`, `restore_error_handler` and `restore_exception_handler` as runtime-configuration writes (#83)
- Dynamic `global` declarations are recognized; variable-variable reads and writes after a declaration are reported as global accesses, while declarations remain non-accesses and function and closure boundaries are respected (#85)
- A `global` or `static` declaration of a parameter's name rebinds it for the whole body, as in PHP (#88). `function f($config) { global $config; $config = 1; }` now reports `wrote to global variable $config` instead of nothing, `static $n` over a parameter `$n` is reported as a static variable, and a by-reference parameter or object argument redeclared `global` is reported as the global instead of `wrote to argument`. A name declared both `global` and `static` is reported as the global. This can add rows or change an argument-mutation row to a global-variable row

## [1.1.0] - 2026-09-24

### Added

- `--min-explicitness=<percent>` sets a minimum percentage of explicit function-likes for a run to pass, allowing gradual adoption. Meeting the minimum waives violation-based exit codes, but a parse failure still forces an exit code of at least 2 (#64)
- Static method calls with no arguments (`SomeClass::method()`) are reported as implicit inputs in default mode, with the PHPStan identifier `explicitness.staticCall`. Calls on `self::`, `parent::` and `static::` are not reported. This changes default-mode results: upgrading can add rows and raise a clean run's exit code to 2
- Writes through arguments, `static` variables and by-reference closure captures are reported in default mode as serious (#72). A write through an argument is a write to a by-reference parameter (`$cart[] = $item` with `array &$cart`) or to a property of an object argument (`$product->price = 1`), under `explicitness.argumentMutation`. `static $x` is read and written under `explicitness.staticVariable`, and `use (&$x)` under `explicitness.capturedReference`. This changes default-mode results: upgrading can add rows and raise a clean run's exit code to 2
- Built-ins that take an argument by reference (`sort($items)`, `preg_match($p, $s, $matches)`) are reported as writing to it, under whichever category owns the variable: a by-reference parameter, a global, a superglobal, a `static` variable or a by-reference capture (#72). By-reference positions come from reflection, so results depend on the PHP extensions loaded where the checker runs. Iterating by reference (`foreach ($cart as &$line)`) and binding a reference (`$r = &$cart`, `[&$first] = $cart`) are reported the same way. `global $list; sort($list);` used to be reported only as a read of `$list`
- Strict mode reports more built-ins (#72): network (`curl_exec`, `fsockopen`, ...), databases (`mysqli_*`, `pg_*`), external processes (`exec`, backticks, ...), email (`mail`), `include`/`require` and runtime configuration (`ini_set`, `set_error_handler`, `define`, ...), under the new critical categories `explicitness.network`, `explicitness.database`, `explicitness.process`, `explicitness.mail`, `explicitness.include` and `explicitness.runtimeConfig`. Existing categories gain more functions: file reads and writes (`fgets`, `fputcsv`, ...), file-system writes (`unlink`, `mkdir`, ...), `ob_*` output buffering, `hrtime`, `shuffle`, `uniqid`, `syslog`, and `filter_input` as a superglobal read. `new DateTime()` and `new DateTimeImmutable()`, with no date or `null`, are reported as reading the clock, and `new Random\Randomizer()` with no engine or `null` as reading randomness. Function names match in any case and fully qualified. This changes strict-mode results: upgrading can add rows and raise a strict run's exit code to 3

### Changed

- Static properties (`Foo::$bar`, `self::$bar`) are reported in default mode instead of only under `--props`, since they are shared state like globals (#72). `--props` and the PHPStan `props` parameter now cover only `$this->x`. This changes default-mode results: upgrading can add rows and raise a clean run's exit code to 2

### Fixed

- A dynamic property name (`$o->{$name}`, `Foo::${$name}`) is reported as read, not written, when the property it names is written (#72)
- `print_r` and `var_export` called with `return: true` are no longer reported as standard output, and `date`, `gmdate`, `idate`, `getdate`, `localtime`, `mktime`, `gmmktime` and `date_create` are no longer reported as reading the clock when they're given a timestamp or date (#72)

- Unreadable files emit a controlled diagnostic to standard error without raw PHP warnings, and are skipped while continuing analysis (#48)
- Unknown `-`-prefixed CLI options fail the run with exit code 2 instead of being ignored, so a mistyped `--strict` cannot turn the check off (#23)
- A PHP file that fails to parse now makes the run exit with at least 2 instead of potentially exiting 0. The checker reports the parse error and continues checking other files; a critical violation still raises the exit code to 3 (#41)

## [1.0.0] - 2026-09-21

First tagged release of the CLI and the PHPStan extension.

### Added

- CLI (`bin/explicitness-checker`) that reports implicit inputs and outputs in PHP functions and methods
- PHPStan extension with `explicitness.<category>` identifiers, sharing the CLI's analyser
- `--verbose`, `--strict`, `--props`, `--exclude`, `--include-pattern`, and `--exclude-pattern`
- Severity-based exit codes (0–3) for CI
- Detection of globals, superglobals, and `$GLOBALS`; with flags, stdout, file I/O, environment, time, random, HTTP headers, sessions, error logging, and property access
- Function-like names: fully qualified functions and methods, `class@anonymous::method`, `{closure}`, and PHP 8.4 property hooks as `Class::$property::get` / `Class::$property::set`

### Fixed

- Invalid `--include-pattern` / `--exclude-pattern` regexes fail the run instead of being ignored (#22)
- CLI File column prints the walked path (#24)
- README headline example is PHP the CLI actually reports (#25)
- Repeated `--exclude-pattern` / `--include-pattern` flags accumulate (#26)
- PHP 8.4 property hooks are named after their property and hook instead of `{closure}` (#27)

[Unreleased]: https://github.com/jonbaldie/explicitness-checker/compare/v1.4.4...HEAD
[1.4.4]: https://github.com/jonbaldie/explicitness-checker/compare/v1.4.3...v1.4.4
[1.4.3]: https://github.com/jonbaldie/explicitness-checker/compare/v1.4.2...v1.4.3
[1.4.2]: https://github.com/jonbaldie/explicitness-checker/compare/v1.4.1...v1.4.2
[1.4.1]: https://github.com/jonbaldie/explicitness-checker/compare/v1.4.0...v1.4.1
[1.4.0]: https://github.com/jonbaldie/explicitness-checker/compare/v1.3.2...v1.4.0
[1.3.2]: https://github.com/jonbaldie/explicitness-checker/compare/v1.3.1...v1.3.2
[1.3.1]: https://github.com/jonbaldie/explicitness-checker/compare/v1.3.0...v1.3.1
[1.3.0]: https://github.com/jonbaldie/explicitness-checker/compare/v1.2.3...v1.3.0
[1.2.3]: https://github.com/jonbaldie/explicitness-checker/compare/v1.2.2...v1.2.3
[1.2.2]: https://github.com/jonbaldie/explicitness-checker/compare/v1.2.1...v1.2.2
[1.2.1]: https://github.com/jonbaldie/explicitness-checker/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/jonbaldie/explicitness-checker/compare/v1.1.2...v1.2.0
[1.1.2]: https://github.com/jonbaldie/explicitness-checker/compare/v1.1.1...v1.1.2
[1.1.1]: https://github.com/jonbaldie/explicitness-checker/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/jonbaldie/explicitness-checker/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/jonbaldie/explicitness-checker/releases/tag/v1.0.0
