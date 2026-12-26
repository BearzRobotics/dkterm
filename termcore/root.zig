// SPDX-License-Identifier: LGPL-2.1-or-later WITH Simple-Library-Usage-exception
//! Terminal code shared by the terminal frontends (DKTerm, DKConsole).
//! Imports `std`, libghostty-vt and, for `options` alone, toml-zig: no GTK,
//! GLib or Pango.

pub const pty = @import("pty.zig");
pub const schemes = @import("schemes.zig");
pub const keymap = @import("keymap.zig");
pub const glue = @import("glue.zig");
/// Optional: reads the frontend-neutral settings from TOML.
pub const options = @import("options.zig");
/// Optional: colour schemes of the user's and the system's own, read from TOML files.
pub const schemefiles = @import("schemefiles.zig");

test {
    // Zig only type-checks what something references. Name every public
    // declaration, so that none can stop compiling unnoticed.
    inline for (.{ pty, pty.Pty, pty.Pty.Exit, pty.Outbox, schemes, keymap, glue, options, options.Options, options.Parsed, schemefiles, schemefiles.Catalog, schemefiles.Custom }) |namespace| {
        std.testing.refAllDecls(namespace);
    }
    // Test files that nothing else imports.
    _ = @import("pty_test.zig");
}

const std = @import("std");
