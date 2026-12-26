# Changelog

## Unreleased

- `termcore.schemefiles`: colour schemes of your own, read from TOML files (`name`, `background`,
  `foreground`, and `ansi` with 16 colours). `Catalog` looks a name up in them before the built-in
  schemes, so a file can replace a built-in one. `Catalog.loadStandard` reads `/usr/share/dkterm/schemes/`,
  `/etc/dkterm/schemes/` and the user's `~/.config/dkterm/schemes/` (or `$XDG_CONFIG_HOME`), later ones
  winning; `loadDir` reads any directory, and `addSource` takes a file's bytes, for a program that must read
  a user's files with the user's rights. The library never reads `$HOME` itself. Files are limited to 4096
  bytes and a bad one is refused whole.

- Eleven more colour schemes, moved here from dkde-term so that it and DKConsole offer the same list:
  `tango-dark`, `tango-light`, `breeze`, `xterm`, `one-half-light`, `dracula`, `gruvbox-dark`, `nord`,
  `monokai`, `tomorrow-night` and `catppuccin-mocha`. `schemes.names` lists them after the five that
  were there. A frontend that adds its own copies of these should drop them.

## 0.4.0

- New colour scheme `linux`, the Linux kernel console's VGA palette (background 000000, foreground
  AAAAAA, red AA0000, white AAAAAA, bright white FFFFFF), and it is the new **default**:
  `schemes.default_scheme` is `"linux"`, `Options.color_scheme` defaults to it, and an unknown or empty
  scheme name now gives it. Campbell's colours read as grey, pink and cream on a plain console. Campbell
  stays available by name (`color-scheme = "campbell"`); `schemes.names` now lists `linux` first.
- Manual pages added in `docs/manpages/`: `termcore(3)`, `termcore-options(5)` and `termcore-schemes(7)`.
  The README says where `Pty.terminate`, `Pty.resize`, `Outbox.clear` and the keymap and glue functions
  are described; they were not documented before.

## 0.3.0

- License changed to `LGPL-2.1-or-later WITH Simple-Library-Usage-exception`.

## 0.2.1

Depends on toml-zig 0.3.0. `termcore.options` exposes toml-zig types, so a program that passes
its own TOML tables to it must use toml-zig 0.3.0 too. toml-zig 0.3.0 refuses some input it
accepted before, such as a float too large for 64 bits; see its release notes.

## 0.2.0

### License
dkterm is now under **LGPL-2.0-or-later**. Releases up to 0.1.1 were published under the MIT
License. libghostty-vt keeps its MIT License.

### API changes (all in `termcore.pty` unless noted)

| Was | Now |
|---|---|
| `Pty.writeAll(data)` | `Pty.write(data)` returns how much was taken; `Outbox` queues the rest |
| `readSome` returns `?usize` | returns `ReadError!usize`: `error.HungUp` (not necessarily final) or `error.ReadFailed` |
| `poll` returns `?u32`, a raw wait status | returns `?Pty.Exit`: `.exited`, `.signaled` or `.unknown` |
| `spawn` succeeds even when the program cannot run | new errors `ExecFailed`, `ChildSetupFailed`, `BadWorkingDirectory`; new `SpawnOptions.failure_errno` |
| a bad `cwd` runs the program where the caller is | `spawn` fails |

Added: `options.Options.fromTableOver`, for a frontend with its own defaults.

### Fixed
- Large input, such as a paste, was silently cut short when the program was slow to read it.
- `deinit` could block forever on a program that ignored SIGTERM.
- The program could lose stdin, stdout or stderr if the caller had one closed.
- It inherited the caller's open descriptors, ignored signals and blocked signals.
- `poll` reported a successful exit on later calls and when the status was lost.
- Reading into an empty buffer reported the terminal closed.
- F13-F24, the Japanese keys, keypad `=` and comma, and the copy, paste, media, browser and system
  keys had no mapping.
- The documentation of `glue.terminalColors` led to freeing the palette twice.
- Other comments and documentation that did not match the code.

### Build
libghostty-vt is built in your optimize mode instead of always `ReleaseFast`, so safe builds check
the parser of untrusted output. Debug builds compile it in `ReleaseSafe`.

### Tests
Every public function is now compiled by the tests, and they check what the child process receives,
the whole key table, every color scheme and every option. Before, 16 deliberate breakages all passed.
