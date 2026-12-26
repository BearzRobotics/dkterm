// SPDX-License-Identifier: LGPL-2.1-or-later WITH Simple-Library-Usage-exception
//! Colour schemes, shared by dkde-term and DKConsole.

const std = @import("std");

pub const Scheme = struct {
    background: u24,
    foreground: u24,
    /// The 16 ANSI colours: normal 0-7, bright 8-15.
    ansi: [16]u24,
};

pub const default_scheme = "linux";

/// The Linux kernel console's VGA palette: what a text console shows without
/// a program changing it. Its red is AA0000 and its white AAAAAA, where
/// Campbell's softer colours read as pink and cream on a plain console.
const linux_console: Scheme = .{
    .background = 0x000000,
    .foreground = 0xAAAAAA,
    .ansi = .{
        0x000000, 0xAA0000, 0x00AA00, 0xAA5500, 0x0000AA, 0xAA00AA, 0x00AAAA, 0xAAAAAA,
        0x555555, 0xFF5555, 0x55FF55, 0xFFFF55, 0x5555FF, 0xFF55FF, 0x55FFFF, 0xFFFFFF,
    },
};

const campbell: Scheme = .{
    .background = 0x0C0C0C,
    .foreground = 0xCCCCCC,
    .ansi = .{
        0x0C0C0C, 0xC50F1F, 0x13A10E, 0xC19C00, 0x0037DA, 0x881798, 0x3A96DD, 0xCCCCCC,
        0x767676, 0xE74856, 0x16C60C, 0xF9F1A5, 0x3B78FF, 0xB4009E, 0x61D6D6, 0xF2F2F2,
    },
};

const one_half_dark: Scheme = .{
    .background = 0x282C34,
    .foreground = 0xDCDFE4,
    .ansi = .{
        0x282C34, 0xE06C75, 0x98C379, 0xE5C07B, 0x61AFEF, 0xC678DD, 0x56B6C2, 0xDCDFE4,
        0x5A6374, 0xE06C75, 0x98C379, 0xE5C07B, 0x61AFEF, 0xC678DD, 0x56B6C2, 0xDCDFE4,
    },
};

const solarized_ansi = [16]u24{
    0x073642, 0xDC322F, 0x859900, 0xB58900, 0x268BD2, 0xD33682, 0x2AA198, 0xEEE8D5,
    0x002B36, 0xCB4B16, 0x586E75, 0x657B83, 0x839496, 0x6C71C4, 0x93A1A1, 0xFDF6E3,
};

const solarized_dark: Scheme = .{ .background = 0x002B36, .foreground = 0x839496, .ansi = solarized_ansi };
const solarized_light: Scheme = .{ .background = 0xFDF6E3, .foreground = 0x657B83, .ansi = solarized_ansi };

const tango = [16]u24{
    0x2E3436, 0xCC0000, 0x4E9A06, 0xC4A000, 0x3465A4, 0x75507B, 0x06989A, 0xD3D7CF,
    0x555753, 0xEF2929, 0x8AE234, 0xFCE94F, 0x729FCF, 0xAD7FA8, 0x34E2E2, 0xEEEEEC,
};

const Entry = struct { name: []const u8, scheme: Scheme };

/// Every scheme there is, in the order `names` lists them. The first is the default. The kernel console's
/// own colours come first; the others are the defaults of common terminals (Windows Terminal's Campbell,
/// GNOME Terminal's Tango, Konsole's Breeze, xterm) and some widely used palettes.
const table = [_]Entry{
    .{ .name = "linux", .scheme = linux_console },
    .{ .name = "campbell", .scheme = campbell },
    .{ .name = "one-half-dark", .scheme = one_half_dark },
    .{ .name = "solarized-dark", .scheme = solarized_dark },
    .{ .name = "solarized-light", .scheme = solarized_light },
    .{ .name = "tango-dark", .scheme = .{ .background = 0x2E3436, .foreground = 0xD3D7CF, .ansi = tango } },
    .{ .name = "tango-light", .scheme = .{ .background = 0xFFFFFF, .foreground = 0x2E3436, .ansi = tango } },
    .{ .name = "breeze", .scheme = .{ .background = 0x232627, .foreground = 0xFCFCFC, .ansi = .{
        0x232627, 0xED1515, 0x11D116, 0xF67400, 0x1D99F3, 0x9B59B6, 0x1ABC9C, 0xFCFCFC,
        0x7F8C8D, 0xC0392B, 0x1CDC9A, 0xFDBC4B, 0x3DAEE9, 0x8E44AD, 0x16A085, 0xFFFFFF,
    } } },
    .{ .name = "xterm", .scheme = .{ .background = 0x000000, .foreground = 0xE5E5E5, .ansi = .{
        0x000000, 0xCD0000, 0x00CD00, 0xCDCD00, 0x0000EE, 0xCD00CD, 0x00CDCD, 0xE5E5E5,
        0x7F7F7F, 0xFF0000, 0x00FF00, 0xFFFF00, 0x5C5CFF, 0xFF00FF, 0x00FFFF, 0xFFFFFF,
    } } },
    .{ .name = "one-half-light", .scheme = .{ .background = 0xFAFAFA, .foreground = 0x383A42, .ansi = .{
        0x383A42, 0xE45649, 0x50A14F, 0xC18401, 0x0184BC, 0xA626A4, 0x0997B3, 0xFAFAFA,
        0x4F525E, 0xE06C75, 0x98C379, 0xE5C07B, 0x61AFEF, 0xC678DD, 0x56B6C2, 0xFFFFFF,
    } } },
    .{ .name = "dracula", .scheme = .{ .background = 0x282A36, .foreground = 0xF8F8F2, .ansi = .{
        0x21222C, 0xFF5555, 0x50FA7B, 0xF1FA8C, 0xBD93F9, 0xFF79C6, 0x8BE9FD, 0xF8F8F2,
        0x6272A4, 0xFF6E6E, 0x69FF94, 0xFFFFA5, 0xD6ACFF, 0xFF92DF, 0xA4FFFF, 0xFFFFFF,
    } } },
    .{ .name = "gruvbox-dark", .scheme = .{ .background = 0x282828, .foreground = 0xEBDBB2, .ansi = .{
        0x282828, 0xCC241D, 0x98971A, 0xD79921, 0x458588, 0xB16286, 0x689D6A, 0xA89984,
        0x928374, 0xFB4934, 0xB8BB26, 0xFABD2F, 0x83A598, 0xD3869B, 0x8EC07C, 0xEBDBB2,
    } } },
    .{ .name = "nord", .scheme = .{ .background = 0x2E3440, .foreground = 0xD8DEE9, .ansi = .{
        0x3B4252, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x88C0D0, 0xE5E9F0,
        0x4C566A, 0xBF616A, 0xA3BE8C, 0xEBCB8B, 0x81A1C1, 0xB48EAD, 0x8FBCBB, 0xECEFF4,
    } } },
    .{ .name = "monokai", .scheme = .{ .background = 0x272822, .foreground = 0xF8F8F2, .ansi = .{
        0x272822, 0xF92672, 0xA6E22E, 0xF4BF75, 0x66D9EF, 0xAE81FF, 0xA1EFE4, 0xF8F8F2,
        0x75715E, 0xF92672, 0xA6E22E, 0xF4BF75, 0x66D9EF, 0xAE81FF, 0xA1EFE4, 0xF9F8F5,
    } } },
    .{ .name = "tomorrow-night", .scheme = .{ .background = 0x1D1F21, .foreground = 0xC5C8C6, .ansi = .{
        0x1D1F21, 0xCC6666, 0xB5BD68, 0xF0C674, 0x81A2BE, 0xB294BB, 0x8ABEB7, 0xC5C8C6,
        0x969896, 0xCC6666, 0xB5BD68, 0xF0C674, 0x81A2BE, 0xB294BB, 0x8ABEB7, 0xFFFFFF,
    } } },
    .{ .name = "catppuccin-mocha", .scheme = .{ .background = 0x1E1E2E, .foreground = 0xCDD6F4, .ansi = .{
        0x45475A, 0xF38BA8, 0xA6E3A1, 0xF9E2AF, 0x89B4FA, 0xF5C2E7, 0x94E2D5, 0xBAC2DE,
        0x585B70, 0xF38BA8, 0xA6E3A1, 0xF9E2AF, 0x89B4FA, 0xF5C2E7, 0x94E2D5, 0xA6ADC8,
    } } },
};

/// Looks a scheme up by name (any case); unknown names give the default.
pub fn scheme(name: []const u8) Scheme {
    for (table) |e| if (std.ascii.eqlIgnoreCase(e.name, name)) return e.scheme;
    return table[0].scheme;
}

/// Every scheme's name, for menus and settings pages.
pub const names = blk: {
    var list: [table.len][]const u8 = undefined;
    for (table, 0..) |e, i| list[i] = e.name;
    break :blk list;
};

test "each name gives its own scheme, in any case, and others give the default" {
    // Background, foreground, and ANSI 1 (red), 8 and 15.
    const want = [names.len]struct { []const u8, [5]u24 }{
        .{ "linux", .{ 0x000000, 0xAAAAAA, 0xAA0000, 0x555555, 0xFFFFFF } },
        .{ "campbell", .{ 0x0C0C0C, 0xCCCCCC, 0xC50F1F, 0x767676, 0xF2F2F2 } },
        .{ "one-half-dark", .{ 0x282C34, 0xDCDFE4, 0xE06C75, 0x5A6374, 0xDCDFE4 } },
        .{ "solarized-dark", .{ 0x002B36, 0x839496, 0xDC322F, 0x002B36, 0xFDF6E3 } },
        .{ "solarized-light", .{ 0xFDF6E3, 0x657B83, 0xDC322F, 0x002B36, 0xFDF6E3 } },
        .{ "tango-dark", .{ 0x2E3436, 0xD3D7CF, 0xCC0000, 0x555753, 0xEEEEEC } },
        .{ "tango-light", .{ 0xFFFFFF, 0x2E3436, 0xCC0000, 0x555753, 0xEEEEEC } },
        .{ "breeze", .{ 0x232627, 0xFCFCFC, 0xED1515, 0x7F8C8D, 0xFFFFFF } },
        .{ "xterm", .{ 0x000000, 0xE5E5E5, 0xCD0000, 0x7F7F7F, 0xFFFFFF } },
        .{ "one-half-light", .{ 0xFAFAFA, 0x383A42, 0xE45649, 0x4F525E, 0xFFFFFF } },
        .{ "dracula", .{ 0x282A36, 0xF8F8F2, 0xFF5555, 0x6272A4, 0xFFFFFF } },
        .{ "gruvbox-dark", .{ 0x282828, 0xEBDBB2, 0xCC241D, 0x928374, 0xEBDBB2 } },
        .{ "nord", .{ 0x2E3440, 0xD8DEE9, 0xBF616A, 0x4C566A, 0xECEFF4 } },
        .{ "monokai", .{ 0x272822, 0xF8F8F2, 0xF92672, 0x75715E, 0xF9F8F5 } },
        .{ "tomorrow-night", .{ 0x1D1F21, 0xC5C8C6, 0xCC6666, 0x969896, 0xFFFFFF } },
        .{ "catppuccin-mocha", .{ 0x1E1E2E, 0xCDD6F4, 0xF38BA8, 0x585B70, 0xA6ADC8 } },
    };
    for (names, want) |name, entry| {
        try std.testing.expectEqualStrings(entry[0], name);
        var upper: [32]u8 = undefined;
        for ([_][]const u8{ name, std.ascii.upperString(&upper, name) }) |spelling| {
            const s = scheme(spelling);
            try std.testing.expectEqual(entry[1], [5]u24{ s.background, s.foreground, s.ansi[1], s.ansi[8], s.ansi[15] });
        }
    }
    try std.testing.expectEqualStrings("linux", default_scheme);
    try std.testing.expectEqual(scheme(default_scheme), scheme("nope"));
    try std.testing.expectEqual(scheme(default_scheme), scheme(""));
}

test "names are unique" {
    for (names, 0..) |a, i| for (names[i + 1 ..]) |b| try std.testing.expect(!std.ascii.eqlIgnoreCase(a, b));
}
