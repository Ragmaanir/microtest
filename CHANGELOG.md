# Changelog

### 2.0.0 — 2026-12-02

Changes since 1.2.9. The minimum supported Crystal version remains 1.17.0.

#### Compatibility and migration

- Declare at most one `before`, `after`, and `around` hook per test class, and
  one of each globally. Duplicate declarations now fail compilation instead of
  silently replacing an earlier hook. Combine their bodies explicitly.
- Cleanup now runs after failed setup. Local, inherited, and global `after`
  hooks are all attempted, in that order, even if an earlier cleanup fails.
  Cleanup must tolerate resources that setup did not finish initializing.
- Multiple cleanup failures are preserved in `Microtest::CleanupErrors`, with
  their original exceptions and backtraces. A setup error remains the primary
  abortion error, with cleanup failures available separately.
- An `around` hook that never invokes the test now aborts the run. Interrupted
  runs now return an unsuccessful status even if completed tests passed.
- JSON reports correctly identify focus and include cleanup error details.
  Consumers should accept the new `abortion.exceptions` and
  `abortion.cleanup_exception` fields and nested cleanup `exceptions` arrays.
  Use the top-level `success` field: a successful test body can still be followed
  by a cleanup failure that aborts the run.
- `Microtest.find_crystal_root_path` and `Microtest::CRYSTAL_DIR` can now be `nil`
  when debug paths are unavailable. Custom `PowerAssert::Value` subclasses must
  implement `inspected`, `simplified_value`, `boolean?`, `truthy?`, and
  `not_false?`; code holding an abstract `Value` should use these methods rather
  than reading a concrete wrapped value.
- A non-empty `NO_COLOR` disables colored output. Failure diagnostics and
  backtrace formatting have changed, so output snapshots may need updating.

#### Fixes and additions

- Support forwarded procs and keyword splats in power assertions while
  preserving their evaluation order and avoiding duplicate evaluation.
- Show actual named argument values in assertion diagnostics.
- Preserve assertion failures when an object's `inspect` method raises, and
  handle comparison calls with unusual argument lists without crashing.
- Propagate exceptions from `NoReturn` assertion expressions.
- Accept integer line numbers in `assert_raises` and generate valid default
  seeds when constructing an execution context directly.
- Report empty or unrecognized backtraces without crashing, including programs
  built without debug information.
- Correct string-difference highlighting when one string is a prefix.
- Correct the installation example to use `spec_helper.cr`.

#### Performance

- Avoid a formatter-wide union of asserted value types, reducing compiler work
  for suites that assert many different types.
- Preserve lazy value inspection and avoid unused named-argument reflection
  nodes and keyword-splat macro code.
- Append test registrations and construct JSON result hashes without repeatedly
  copying their accumulated contents.
- Avoid temporary character and operator arrays, and inspect array previews
  only as far as needed for the abbreviated output.

#### Development

- Add regression coverage for assertions, cleanup chains, error reporting, and
  compiler-version differences in ANSI color-reset sequences.
- Run CI on Linux, macOS, and Windows with latest Crystal, and on Linux with
  Crystal 1.17.0. Update the checkout action and keep formatting checks on the
  latest Linux toolchain.
- Use LF line endings for all repository text files, including the Bash launcher.
- Replace the archived wkhtmltoimage screenshot renderer with Python/Rich SVG
  generation directly from captured ANSI output. Upgrade the asset image to
  Alpine 3.24 and signed stable HTTPS repositories, removing the edge/testing
  source and `--allow-untrusted`.

### 1.2.9

- Crystal 1.18
- Fix miscellaneous spec failures for Crystal 1.18 (#3, Thanks @HertzDevil)
- Support Windows MSVC / MinGW-w64 (#4, Thanks @HertzDevil)

### 1.2.8

- Minor line number fix for crystal 1.16.0
- Backtrace fix for crystal 1.16.0

### 1.2.7

- Changed dark blue in reporter to light blue
- Highlight errors headline in error list reporter
- Highlight test method in backtraces
- Use Colorize::ColorRGB for better colors
- Fix deprecated `splat/double_splat`

### 1.2.6

- Crystal 1.10.0-dev (no fixes needed)
- Fixed named argument inspection in power asserts

### 1.2.5

- Crystal 1.4
- Reorganize some specs (move hooks spec and hook example files)
- Add test for order of hooks
- Add compilation error specs
- Move management scripts for generating README and releasing to cli.cr and ./cli
- Abort execution in Microtest.bug
- Abort when backtrace printer failes to classify backtrace entries (using BACKTRACE_ERRORS=true)
- Rename context "errors" to "failures"
- Rename spec helper macros, unify them, use "crystal run" instead of "eval" to avoid backtrace printer problems

### 1.2.4

- Power asserts evaluate expressions only once
- New power assert formatting
- Adde more detailed power assert specs
- Crystal 1.0

### 1.2.3

### 1.2.1

- Fix backtrace printing by using Crystal::PATH (crystal 0.26.0)

### 1.1.1

- Added timing info to DescriptionReporter
- Fixed timing-output in terminal

### 1.1.0

- abort tests
- limit power assert output depth
- update crystal to 0.24.0 (pre-release)
- fix around hooks

### 1.0.0

### 0.10.0

- Summary reporter: highlights whether focus is used or not
- JsonReporter: restructure output: list of tests and meta-information
- Examples: Embed tested examples in README automatically by running `build.cr`
- Examples: Generate test output images via aha/wkhtmltoimage using docker
