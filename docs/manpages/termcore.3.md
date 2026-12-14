# NAME

termcore - DKTermCore, the terminal-engine library shared by dkde-term and DKConsole

# SYNOPSIS

    // build.zig.zon
    .dkterm = .{ .url = "...", .hash = "..." },

    // build.zig
    const dkterm = b.dependency("dkterm", .{ .target = target, .optimize = optimize });
    mod.addImport("termcore", dkterm.module("termcore"));
    mod.addImport("ghostty-vt", dkterm.module("ghostty-vt"));

    const termcore = @import("termcore");
    // termcore.pty  termcore.keymap  termcore.schemes  termcore.glue  termcore.options

# DESCRIPTION

dkterm is a Zig library, not a program. It holds what a terminal program needs that does not depend on a window or a display: running a child on a pseudo-terminal, turning key codes into the key names libghostty-vt wants, colour schemes, and an optional reader for the settings both frontends share. Terminal state and escape-sequence parsing come from libghostty-vt (Ghostty), which dkterm builds once and re-exports as the module `ghostty-vt`, so every consumer uses the same instance.

It is Linux only (it uses `close_range`, `posix_openpt` and `fork`) and works with glibc and musl. No API or ABI stability is promised yet; `CHANGELOG.md` lists what changed in each release.

```text
 frontend (dkde-term, DKConsole)
   |  owns the window or display, the event loop, fonts, drawing
   |
   +-- termcore.pty -------- fork/exec the child on a pty, resize, read, write
   +-- termcore.keymap ----- evdev / GTK keycode -> ghostty-vt Key
   +-- termcore.schemes ---- name -> Scheme (background, foreground, 16 ANSI colours)
   +-- termcore.glue ------- Scheme -> ghostty-vt palette and Terminal.Colors
   +-- termcore.options ---- TOML -> Options (optional)
   |
   +-- ghostty-vt ---------- terminal state and escape sequences (upstream)
```

# MODULES

## termcore.pty

`Pty.spawn(allocator, SpawnOptions) Error!Pty` starts a program on a new pseudo-terminal. The caller owns the event loop: `pty.fd()` is the master descriptor, already non-blocking, to put in `poll(2)`.

`SpawnOptions`:

- `path` - absolute path of the program. There is no PATH search.
- `argv` - the arguments, `argv[0]` included.
- `env` - the whole environment, each entry `NAME=value`. Nothing is added or removed (so `NO_COLOR` is neither set nor cleared), and nothing is inherited from the parent.
- `size` - a `Size`: `cols` and `rows` in characters, and `cell_w` and `cell_h` in pixels (default 0). The window size the child sees has `cols * cell_w` by `rows * cell_h` pixels, saturating at 65535.
- `cwd` - where the program starts; null leaves it where the parent is. `spawn` fails if it cannot go there.
- `failure_errno` - if not null, receives the system's error number when `spawn` fails in the child.

The child gets the terminal as descriptors 0, 1 and 2 and its controlling terminal, in a session of its own. Every other descriptor the parent has open is closed on exec. All signals are reset to their default action and the signal mask is emptied, because `execve` would otherwise keep ignored signals and blocked ones, and a program that inherits them may not answer Ctrl-C.

`spawn` errors: `OpenPtyFailed`, `ForkFailed`, `OutOfMemory`, `ChildSetupFailed` (the child could not take the terminal as its own), `BadWorkingDirectory` (`cwd` could not be entered), `ExecFailed` (the program could not be run). For the last three, nothing is left running and `failure_errno` says why (ENOENT, EACCES, ...).

Other functions:

| Function | Behaviour |
|---|---|
| `fd()` | The master descriptor. |
| `resize(size)` | Sets the window size (`TIOCSWINSZ`); the child gets SIGWINCH from the kernel. Errors are ignored. |
| `readSome(buf)` | Reads what the child wrote. Returns 0 when nothing is waiting or `buf` is empty. Errors: `HungUp` (no descriptor for the terminal is open on the child's side now; a running child can open `/dev/tty` again, so this is not necessarily the end), `ReadFailed`. |
| `write(data)` | Writes as much as the terminal takes without waiting and returns how much (0 when the child is not reading). Error: `WriteFailed`. |
| `poll()` | Null while the child runs; else an `Exit`: `.exited` (status), `.signaled` (signal number) or `.unknown` (something else reaped it, or this process ignores SIGCHLD). Reaps the child; later calls give the same answer. |
| `terminate()` | Sends SIGHUP, SIGTERM and SIGCONT to the child. Does not wait. |
| `deinit()` | Closes the master (hanging up the terminal), calls `terminate`, waits `Pty.grace_ms` (500 ms), then kills the child and its process group with SIGKILL and waits up to a second more. Returns in bounded time. A process stuck in the kernel is left for the parent's exit. |

`Outbox` holds input for a child that is not reading yet, so a paste is never cut short:

- `queue(gpa, parts)` appends the parts, in order, as one message. It takes all of it or none: `error.OutboxFull` when the queue would pass `limit` (`Outbox.default_limit`, 8 MiB), `error.OutOfMemory` otherwise.
- `flush(gpa, pty)` writes what the terminal takes now. On `WriteFailed` the queue is as it was.
- `pending()` is true while something waits. While it is, ask `poll(2)` for POLLOUT on `pty.fd()` and call `flush` again when it is ready, and keep reading the child's output: a child blocked on output reads no input.
- `clear(gpa)` discards the queue; use it when the session is over. `deinit(gpa)` frees it.
- Typed input can hold passwords, so the queue's memory is overwritten when it is cleared, emptied or moved.

```text
 key / paste --> Outbox.queue --> Outbox.flush --> Pty.write --> child stdin
                    |                 ^
                    | OutboxFull      | POLLOUT on pty.fd()
                    v                 |
              tell the user      pending() == true
```

A complete session:

```zig
const Pty = termcore.pty.Pty;
var pty = try Pty.spawn(gpa, .{
    .path = "/bin/sh", .argv = &.{"sh"}, .env = &.{"TERM=xterm-256color"},
    .size = .{ .cols = 80, .rows = 24 },
});
defer pty.deinit();
var outbox: termcore.pty.Outbox = .{};
defer outbox.deinit(gpa);

try outbox.queue(gpa, &.{ "ls", "\r" });
try outbox.flush(gpa, &pty);

var buf: [4096]u8 = undefined;
const n = pty.readSome(&buf) catch |err| switch (err) {
    error.HungUp => 0,   // look at pty.poll() before deciding it is over
    error.ReadFailed => return err,
};
if (pty.poll()) |exit| { _ = exit; } // .exited, .signaled or .unknown
```

## termcore.keymap

`fromEvdev(code)` maps a Linux evdev key code (`KEY_*`) to a `ghostty-vt` `input.Key`, the physical key the kitty keyboard protocol names. `fromHardwareKeycode(keycode)` does the same for a GTK or Wayland hardware keycode, which is the evdev code plus 8; a value below 8 gives `.unidentified`. A code with no mapping, or beyond the table, gives `.unidentified`. libghostty-vt does the encoding.

## termcore.schemes

`Scheme` is `background` and `foreground` as `u24` 0xRRGGBB and `ansi`, the 16 ANSI colours (normal 0-7, bright 8-15). `scheme(name)` looks a scheme up by name, ignoring case; **a name that is not listed gives the default, `linux`**. `names` lists them, `default_scheme` is `"linux"`. See termcore-schemes(7) for the colours.

## termcore.glue

libghostty-vt setup. `rgb(u24)` converts a colour. `palette(scheme)` is the default 256-colour palette with the scheme's 16 ANSI colours in front. `terminalColors(allocator, scheme)` gives the `vt.Terminal.Colors` for a scheme (foreground, background, palette; the cursor colour is left unset).

Ownership: `colors.palette` holds an allocation. A `vt.Terminal.init` that succeeds takes it over and `Terminal.deinit` frees it, so do not free it again. If the colours never reach `init`, free them with `colors.palette.deinit(gpa)`; an `errdefer` around `Terminal.init` does that.

## termcore.options

An optional reader for the settings both frontends share. See termcore-options(5).

# BUILD OPTIONS

`-Dsimd=false` builds libghostty-vt without its C++ SIMD helpers, which is what a rescue console wants. libghostty-vt is built in the mode you build in, so a ReleaseSafe build has safety checks in the parser of untrusted output too (on one x86_64 machine they cost 6-13% of parsing speed). A Debug build compiles it in ReleaseSafe, because in Debug it checks itself on every linefeed.

# SECURITY CONSIDERATIONS

Terminal output is untrusted: libghostty-vt parses it, and a ReleaseSafe build keeps its safety checks. dkterm does not act on escape sequences; a frontend decides whether to honour OSC 52 (clipboard) or OSC 8 (links), which `Options.osc52` records. `Pty.spawn` hands the child only the terminal and the environment it is given. `Outbox` wipes input it has finished with.

# CONCURRENCY

Nothing here locks. Keep a `Pty` and its `Outbox` on one thread, or serialise access yourself. `spawn` forks: the child only calls async-signal-safe functions between `fork` and `execve`.

# LIMITATIONS

- Linux only; glibc and musl.
- `Pty.spawn` does not search PATH, and does not set `TERM` or any other variable: the caller supplies the environment.
- No API or ABI stability yet, and no C interface.
- An ignored SIGCHLD in the parent makes every exit `.unknown`.

# SEE ALSO

termcore-options(5), termcore-schemes(7), `README.md`, `ai/SPECS.md`, `CHANGELOG.md`

# LICENSE

`LGPL-2.1-or-later WITH Simple-Library-Usage-exception`: it may be linked, also statically, into a program under terms of your choice if the program gives prominent notice that it uses dkterm and includes its copyright notice among any it displays. libghostty-vt keeps its MIT License. Releases up to 0.1.1 were MIT, and 0.2.0 to 0.2.1 LGPL-2.0-or-later.
